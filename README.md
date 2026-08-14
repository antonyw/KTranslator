# KTranslator - 超轻量级 macOS 大模型翻译器 🚀

[![Language](https://img.shields.io/badge/Language-Swift-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-macOS%2013.0%2B-blue.svg)](https://apple.com/macos)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

KTranslator 是一款专为 macOS 打造的极简、轻量级翻译软件。软件以市面上主流的大模型（LLM）作为核心翻译引擎，采用 Native Swift / SwiftUI 开发，追求极致的响应速度与极低资源占用。

---

## ✨ 核心功能

- 🔤 **划词翻译**：支持全局快捷键选中任何软件中的文本进行翻译，面板默认跟随鼠标光标位置弹出。
- 📸 **截图 OCR 翻译**：支持全局快捷键框选屏幕任意区域，基于 macOS 原生 Vision 框架进行离线文字识别并翻译，速度极快且隐私安全。
- ⌨️ **输入框翻译**：支持全局快捷键呼出极简输入面板，支持自主输入/粘贴文本翻译。
- 📌 **窗口智能控制**：支持置顶（Pin）模式，非置顶状态下失去焦点或按 `ESC` 键自动隐藏。
- 🤖 **主流大模型接入**：支持 OpenAI、DeepSeek、Claude、Gemini、Ollama（本地大模型）及任何 OpenAI 标准兼容接口。
- ⚡ **流式打字机渲染**：支持 SSE（Server-Sent Events）打字机流式实时渲染翻译结果与 Token 实时统计。
- 🌐 **智能语言方向检测**：默认"英翻中 / 中翻英"（检测到中文自动翻译为英文，其他自动翻译为中文），支持手动切换目标语言。
- 🔊 **原生语音朗读 (TTS)**：基于 AVFoundation 实现原文与译文的原生语音朗读。
- 🎨 **现代 macOS 磨砂视觉**：采用 SwiftUI + macOS 原生磨砂玻璃（Material）视觉风格，完美适配浅色与深色模式。
- 🔗 **效率联动**：支持 URL Scheme 外部调用（与 Raycast / Alfred 等效率神器无缝联动）。

---

## 📥 安装与使用

1. 前往本项目 [Releases 页面](../../releases) 下载最新的 `KTranslator.zip`。
2. 解压并将 `KTranslator.app` 拖入 **“应用程序 (Applications)”** 文件夹。
3. 双击 `KTranslator.app` 即可直接运行使用。

---

## 🛠 本地编译与构建

### 系统要求
- macOS 13.0 (Ventura) 或更高版本
- Xcode 15.0+

### 本地编译步骤
1. 克隆本项目：
   ```bash
   git clone https://github.com/antonyw/KTranslator.git
   cd KTranslator
   ```
2. 在 Xcode 中打开 `KTranslator.xcodeproj`。
3. 选择 Target 为 `KTranslator`，按 `Cmd + R` 即可编译并运行应用。

### 本地一键打包 ZIP
直接在终端运行打包命令：
```bash
xcodebuild -project KTranslator.xcodeproj -scheme KTranslator -configuration Release -derivedDataPath ./build CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO
codesign --force --deep --sign - ./build/Build/Products/Release/KTranslator.app
ditto -c -k --sequesterRsrc --keepParent ./build/Build/Products/Release/KTranslator.app KTranslator.zip
```
运行完成后将在当前目录生成 `KTranslator.zip`。

---

## 📄 开源许可

本项目基于 [MIT License](LICENSE) 协议开源。
