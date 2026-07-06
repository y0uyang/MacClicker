import AppKit
import Carbon
import CoreGraphics

final class ClickerAppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow!
    private let positionLabel = NSTextField(labelWithString: "位置：未记录")
    private let statusLabel = NSTextField(labelWithString: "把鼠标移到目标位置，然后记录当前位置。")
    private let intervalField = NSTextField(string: "100")
    private let recordButton = NSButton(title: "记录当前位置", target: nil, action: nil)
    private let startButton = NSButton(title: "开始", target: nil, action: nil)
    private let stopButton = NSButton(title: "停止", target: nil, action: nil)

    private var recordedPoint: CGPoint?
    private var clickTimer: Timer?
    private var localKeyMonitor: Any?
    private var hotKeyRef: EventHotKeyRef?
    private var hotKeyHandlerRef: EventHandlerRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        buildWindow()
        installStopShortcutMonitors()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        promptForAccessibilityIfNeeded()
    }

    func applicationWillTerminate(_ notification: Notification) {
        removeStopShortcutMonitors()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    private func buildWindow() {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 390, height: 230),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Mac 连点器"
        window.center()

        guard let contentView = window.contentView else {
            return
        }

        let titleLabel = NSTextField(labelWithString: "Mac 连点器")
        titleLabel.font = NSFont.boldSystemFont(ofSize: 22)

        let intervalLabel = NSTextField(labelWithString: "间隔（毫秒）：")
        intervalField.alignment = .right
        intervalField.placeholderString = "100"

        recordButton.target = self
        recordButton.action = #selector(recordCurrentPosition)
        startButton.target = self
        startButton.action = #selector(startClicking)
        stopButton.target = self
        stopButton.action = #selector(stopClicking)
        stopButton.isEnabled = false

        statusLabel.lineBreakMode = .byWordWrapping
        statusLabel.maximumNumberOfLines = 2

        let intervalStack = NSStackView(views: [intervalLabel, intervalField])
        intervalStack.orientation = .horizontal
        intervalStack.spacing = 10
        intervalField.widthAnchor.constraint(equalToConstant: 90).isActive = true

        let buttonStack = NSStackView(views: [recordButton, startButton, stopButton])
        buttonStack.orientation = .horizontal
        buttonStack.spacing = 10
        buttonStack.distribution = .fillEqually

        let mainStack = NSStackView(views: [
            titleLabel,
            positionLabel,
            intervalStack,
            buttonStack,
            statusLabel
        ])
        mainStack.orientation = .vertical
        mainStack.alignment = .leading
        mainStack.spacing = 16
        mainStack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(mainStack)

        NSLayoutConstraint.activate([
            mainStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 22),
            mainStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -22),
            mainStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 22),
            buttonStack.widthAnchor.constraint(equalTo: mainStack.widthAnchor),
            statusLabel.widthAnchor.constraint(equalTo: mainStack.widthAnchor)
        ])
    }

    @objc private func recordCurrentPosition() {
        let point = NSEvent.mouseLocation
        recordedPoint = point
        positionLabel.stringValue = "位置：x \(Int(point.x))，y \(Int(point.y))"
        statusLabel.stringValue = "已记录位置。点击“开始”即可连点。"
    }

    @objc private func startClicking() {
        guard clickTimer == nil else {
            return
        }

        guard recordedPoint != nil else {
            statusLabel.stringValue = "请先记录一个点击位置。"
            return
        }

        guard ensureAccessibilityPermission() else {
            statusLabel.stringValue = "需要开启辅助功能权限后才能自动点击。"
            return
        }

        let intervalMilliseconds = max(Double(intervalField.stringValue) ?? 100, 10)
        intervalField.stringValue = String(Int(intervalMilliseconds))

        clickTimer = Timer.scheduledTimer(
            timeInterval: intervalMilliseconds / 1000.0,
            target: self,
            selector: #selector(performClick),
            userInfo: nil,
            repeats: true
        )

        recordButton.isEnabled = false
        startButton.isEnabled = false
        stopButton.isEnabled = true
        statusLabel.stringValue = "正在每 \(Int(intervalMilliseconds)) 毫秒点击一次。点击“停止”或按 Command + Esc 结束。"
    }

    @objc private func stopClicking() {
        clickTimer?.invalidate()
        clickTimer = nil
        recordButton.isEnabled = true
        startButton.isEnabled = true
        stopButton.isEnabled = false
        statusLabel.stringValue = "已停止。"
    }

    @objc private func performClick() {
        guard let point = recordedPoint else {
            stopClicking()
            return
        }

        postMouseEvent(type: .leftMouseDown, at: point)
        postMouseEvent(type: .leftMouseUp, at: point)
    }

    private func postMouseEvent(type: CGEventType, at point: CGPoint) {
        let event = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: point, mouseButton: .left)
        event?.post(tap: .cghidEventTap)
    }

    private func installStopShortcutMonitors() {
        localKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if self?.handleStopShortcut(event) == true {
                return nil
            }
            return event
        }

        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let userData = Unmanaged.passUnretained(self).toOpaque()

        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else {
                    return noErr
                }

                var hotKeyID = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )

                if status == noErr && hotKeyID.signature == ClickerAppDelegate.stopHotKeySignature && hotKeyID.id == 1 {
                    let appDelegate = Unmanaged<ClickerAppDelegate>.fromOpaque(userData).takeUnretainedValue()
                    DispatchQueue.main.async {
                        appDelegate.stopFromShortcut()
                    }
                }

                return noErr
            },
            1,
            &eventType,
            userData,
            &hotKeyHandlerRef
        )

        let hotKeyID = EventHotKeyID(signature: Self.stopHotKeySignature, id: 1)
        let registerStatus = RegisterEventHotKey(
            UInt32(kVK_Escape),
            UInt32(cmdKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        if registerStatus != noErr {
            statusLabel.stringValue = "Command + Esc 全局快捷键注册失败，请使用窗口里的“停止”。"
        }
    }

    private func removeStopShortcutMonitors() {
        if let localKeyMonitor {
            NSEvent.removeMonitor(localKeyMonitor)
            self.localKeyMonitor = nil
        }

        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }

        if let hotKeyHandlerRef {
            RemoveEventHandler(hotKeyHandlerRef)
            self.hotKeyHandlerRef = nil
        }
    }

    @discardableResult
    private func handleStopShortcut(_ event: NSEvent) -> Bool {
        let isEscape = event.keyCode == 53
        let hasCommand = event.modifierFlags.intersection(.deviceIndependentFlagsMask).contains(.command)

        guard isEscape && hasCommand else {
            return false
        }

        stopFromShortcut()

        return true
    }

    private func stopFromShortcut() {
        if clickTimer != nil {
            stopClicking()
            statusLabel.stringValue = "已通过 Command + Esc 停止。"
        }
    }

    private func promptForAccessibilityIfNeeded() {
        if !ensureAccessibilityPermission() {
            statusLabel.stringValue = "如果无法点击或快捷键无效，请在系统设置中开启辅助功能权限。"
        }
    }

    private func ensureAccessibilityPermission() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    private static let stopHotKeySignature: OSType = 0x4D434B52
}

let app = NSApplication.shared
let delegate = ClickerAppDelegate()
app.delegate = delegate
app.run()
