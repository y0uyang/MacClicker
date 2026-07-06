# Mac 连点器实现计划

> **给自动化执行者：** 必须使用 `superpowers:subagent-driven-development`（推荐）或 `superpowers:executing-plans` 按任务执行本计划。步骤使用复选框（`- [ ]`）跟踪。

**目标：** 构建一个原生 macOS 连点器，包含简单窗口、记录当前位置、可配置间隔、开始/停止控制和 `Command + Esc` 停止快捷键。

**架构：** 单个 Swift/AppKit 源文件负责应用生命周期、界面、位置记录、权限检查、定时器、停止快捷键和 CoreGraphics 点击事件。Shell 构建脚本把应用编译成带 `Info.plist` 的 `.app` 包。

**技术栈：** Swift 6.2、AppKit、CoreGraphics、macOS 辅助功能权限、Shell 构建脚本。

---

## 文件结构

- `Sources/MacClicker.swift`：原生 macOS 应用源码。
- `build.sh`：创建 `build/MacClicker.app`，写入 `Info.plist`，编译 Swift，并把可执行文件放入应用包。
- `README.md`：使用说明和辅助功能权限说明。

### 任务 1：创建原生应用源码

**文件：**
- 创建：`Sources/MacClicker.swift`

- [ ] **步骤 1：实现 Swift AppKit 界面和点击引擎**

创建 Swift 文件，包含：

- `ClickerAppDelegate`
- 固定大小窗口
- 坐标标签
- 间隔输入框
- 记录、开始、停止按钮
- `Command + Esc` 停止快捷键
- 辅助功能权限提示
- 由 `Timer` 驱动的 CoreGraphics 左键点击事件

- [ ] **步骤 2：直接编译源码**

运行：`swiftc Sources/MacClicker.swift -o /tmp/MacClickerTest -framework AppKit -framework CoreGraphics`

预期：命令退出状态为 0。

### 任务 2：创建构建脚本

**文件：**
- 创建：`build.sh`

- [ ] **步骤 1：实现应用包构建器**

创建可执行 Shell 脚本，用于：

- 删除并重新创建 `build/MacClicker.app`
- 写入 `Contents/Info.plist`
- 编译 `Sources/MacClicker.swift`
- 把可执行文件放到 `Contents/MacOS/MacClicker`

- [ ] **步骤 2：运行构建脚本**

运行：`./build.sh`

预期：`build/MacClicker.app` 存在，并包含 `Contents/MacOS/MacClicker`。

### 任务 3：添加使用文档

**文件：**
- 创建：`README.md`

- [ ] **步骤 1：记录构建和运行方式**

包含：

- `./build.sh`
- `open build/MacClicker.app`
- 辅助功能权限路径
- 如何记录点击位置以及开始/停止连点

### 任务 4：验证

**文件：**
- 读取：`build/MacClicker.app`

- [ ] **步骤 1：构建应用**

运行：`./build.sh`

预期：构建成功。

- [ ] **步骤 2：启动冒烟测试**

运行：`open build/MacClicker.app`

预期：macOS 启动应用窗口。实际点击行为需要用户授予辅助功能权限。

## 自检

计划覆盖已确认需求：通过记录当前鼠标位置来自定义点击位置、可配置间隔、开始/停止控制和 macOS 权限处理。没有遗留占位内容。范围刻意限制为一个固定左键点击位置。
