# Mac 连点器

一个小型原生 macOS 鼠标连点器，支持记录当前鼠标位置、设置点击间隔、开始/停止连点，并支持 `Command + Esc` 全局快捷键停止。

## 环境要求

- macOS
- 系统自带 Swift 编译器，通常安装 Xcode Command Line Tools 后可用

检查 Swift 是否可用：

```bash
swiftc --version
```

如果命令不存在，先安装 Xcode Command Line Tools：

```bash
xcode-select --install
```

## 获取项目

```bash
git clone https://github.com/y0uyang/MacClicker.git
cd MacClicker
```

如果你已经在本机项目目录中：

```bash
cd /Users/mac288/Desktop/MacClicker
```

## 构建应用

```bash
./build.sh
```

构建成功后会生成：

```bash
build/MacClicker.app
```

## 启动应用

```bash
open build/MacClicker.app
```

也可以在 Finder 中打开项目目录，双击 `build/MacClicker.app` 启动。

## 使用方法

1. 把鼠标移动到想要点击的位置。
2. 点击 `记录当前位置`。
3. 设置 `间隔（毫秒）`，例如 `100`。
4. 点击 `开始`。
5. 点击 `停止`，或在任意应用中按全局快捷键 `Command + Esc` 结束连点。

## 首次使用权限设置

macOS 要求开启辅助功能权限后，应用才能控制鼠标。`Command + Esc` 使用系统级全局热键注册，不需要 Mac 连点器处于前台。

设置步骤：

1. 启动 `Mac 连点器`。
2. 点击一次 `开始`，让 macOS 弹出权限提示。
3. 打开 `系统设置 -> 隐私与安全性 -> 辅助功能`。
4. 给 `Mac 连点器` 开启权限。
5. 退出并重新打开 `Mac 连点器`。

如果 `Command + Esc` 无法停止，也先检查这里的权限。

## 常见问题

### 点击没有生效

确认已经在 `系统设置 -> 隐私与安全性 -> 辅助功能` 中给 `Mac 连点器` 开启权限，然后重启应用。

### `Command + Esc` 不能停止

确认运行的是最新构建的 `build/MacClicker.app`，并检查辅助功能权限是否已开启。

### 修改代码后如何重新运行

重新构建并启动：

```bash
./build.sh
open build/MacClicker.app
```
