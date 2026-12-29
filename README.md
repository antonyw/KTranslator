# KTranslator - 超轻量级 macOS 大模型翻译器 🚀

[简体中文](#ktranslator---超轻量级-macos-大模型翻译器-) | [English](#-ktranslator---ultra-lightweight-macos-ai-translator-)

[![Language](https://img.shields.io/badge/Language-Swift-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-macOS%2013.0%2B-blue.svg)](https://apple.com/macos)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

KTranslator 是一款专为 macOS 打造的极简、轻量、高响应速度的 AI 翻译工具。采用原生 Swift / SwiftUI 开发，以主流大语言模型（LLM）与 Apple 原生 Vision 离线 OCR 为核心，追求极致的交互体验与极低资源占用。

---

## ✨ 核心功能

- 📚 **句中词义与短语语境精析**：翻译英文句子时顺带提取高频短语、动词短语与固定搭配（如 `pick up`、`instant access`、`going on`）。鼠标悬停在原文短语或单词上实时显示圆角高亮框，支持**双击吸合短语**（可一键缩回单个词）或**手动拖选 1~6 词**；采用**内嵌确认条（及 `⌘ + D`）按需触发**，避免划选复制或编辑误触浪费 Token，内置会话级缓存（同句重复查词 0 Token 秒开）。卡片同时展示当前句中词性/义项高亮与全部词性对比（如动词 `v.` vs 名词 `n.`）或短语多义项辨析。
- 🎚 **三档翻译风格切换**：内置「**直译（忠实原文）** / **适中（克制自然）** / **地道（母语润色）**」三档本地化风格，可在主面板、菜单栏与偏好设置中一键切换并即时生效，兼顾精读对照与自然阅读。
- 📸 **截图 OCR 智能翻译**：默认快捷键 `⌥ + S`（追加截图为 `⌥ + A`，均支持自定义录制），基于 macOS 原生 Vision 框架进行离线文字识别，内置智能排版分析（自动处理排版软折行、英文断词连字符修复、中英文混排间距优化与代码列表保护）。
- 📋 **剪贴板一键翻译**：默认快捷键 `⌥ + X`（支持自定义录制），唤出窗口并自动读取剪贴板内容填充后立即翻译，大幅提升日常复制翻译效率。
- ⌨️ **输入翻译与窗口呼出**：默认快捷键 `⌥ + Z`（支持自定义录制），随时呼出主窗口进行输入翻译（Enter 翻译，Shift/Option+Enter 换行）。
- 🌐 **双语界面支持**：UI 界面完美支持**简体中文**与 **English**，默认跟随 macOS 系统语言，亦可在偏好设置中自由切换。
- 🤖 **海量大模型预设与自定义接入**：内置 DeepSeek, OpenAI, Claude, Google Gemini, xAI (Grok), Mistral, OpenRouter, Groq, 硅基流动 (SiliconFlow), 通义千问 (阿里云), Kimi (月之暗面), 智谱 GLM, 字节豆包 (火山引擎), 零一万物 (Yi), 阶跃星辰 (StepFun) 等主流服务商预设，支持一键在线拉取可用模型列表，兼容所有 OpenAI 标准接口，并支持在顶部菜单栏一键切换已配置的多个厂商模型与翻译风格。
- ⚡ **极速流式渲染**：基于 SSE（Server-Sent Events）毫秒级打字机流式输出并实时统计 Token 消耗。
- 🔍 **智能语种识别**：基于 Apple NaturalLanguage 框架智能检测语种，支持中英互译及 20+ 种主流语言自动识别。
- 📝 **自定义 Prompt 提示词**：支持自定义 System Prompt，轻松实现学术润色、代码注释、文本摘要等多样化场景。
- 📌 **现代原生交互**：原生磨砂玻璃（Material）视觉风格，完美适配深浅色模式，支持窗口置顶、ESC 一键隐藏与原活动窗口焦点还原。

---

## 📥 下载与安装

1. 前往本项目 [Releases 页面](../../releases) 下载最新版本的 `KTranslator.zip` 或 `KTranslator.dmg`。
2. 解压并将 `KTranslator.app` 拖入 **“应用程序 (Applications)”** 文件夹。
3. 双击 `KTranslator.app` 即可开始使用。
   > 首次使用截图翻译功能时，请在系统「设置 > 隐私与安全性 > 屏幕录制」中授予权限。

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

### 一键打包 DMG / ZIP
直接运行项目根目录下的打包脚本：
```bash
./build_dmg.sh
```

---

<br/>

---

# 🌐 KTranslator - Ultra-Lightweight macOS AI Translator 🚀

[简体中文](#ktranslator---超轻量级-macos-大模型翻译器-) | [English](#-ktranslator---ultra-lightweight-macos-ai-translator-)

[![Language](https://img.shields.io/badge/Language-Swift-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-macOS%2013.0%2B-blue.svg)](https://apple.com/macos)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

KTranslator is a minimalist, ultra-fast, and native macOS translation tool powered by modern Large Language Models (LLMs) and Apple's native offline Vision OCR engine. Built with pure Swift and SwiftUI for maximum responsiveness and minimal resource footprint.

---

## ✨ Features

- 📚 **Contextual Word & Phrase Lookup**: Automatically extracts notable English phrases, phrasal verbs, and collocations (e.g., `pick up`, `instant access`, `going on`) during translation. Hover over phrases or words to reveal rounded highlight boxes, **double-click to snap-select a phrase** (with 1-click shrink to single word), or **drag 1–6 words**. An **inline confirmation bar (or `⌘ + D`)** triggers lookup only on demand to prevent accidental token usage, backed by a session cache (0 tokens on repeat lookups). Results highlight the active contextual part of speech/sense alongside full POS comparisons (e.g., verb `v.` vs noun `n.`) or common phrase meanings.
- 🎚 **Three-Tier Translation Styles**: Switch effortlessly between **Literal**, **Balanced**, and **Localized** translation styles directly from the main panel, menu bar, or Preferences—balancing close reading fidelity with natural fluency.
- 📸 **OCR Screenshot Translation**: Default shortcut `⌥ + S` (append OCR: `⌥ + A`, fully customizable). High-precision offline recognition via macOS Vision framework with intelligent typography reconstruction (hyphen repair, soft break removal, CJK spacing, and structured list/code protection).
- 📋 **One-Click Clipboard Translation**: Default shortcut `⌥ + X` (fully customizable). Quickly summons the window, automatically populates clipboard text, and triggers translation instantly.
- ⌨️ **Quick Input & Window Toggle**: Default shortcut `⌥ + Z` (fully customizable). Toggle the main window anywhere for manual translation (Enter to translate, Shift/Option+Enter for newline).
- 🌐 **Bilingual UI Support**: Complete native UI support for **English** and **Simplified Chinese**. Follows macOS system language by default with instant in-app manual switching.
- 🤖 **Rich Provider Presets & Custom LLMs**: Built-in presets for DeepSeek, OpenAI, Claude, Google Gemini, xAI (Grok), Mistral, OpenRouter, Groq, SiliconFlow, Qwen (AliCloud), Moonshot (Kimi), Zhipu GLM, Doubao (Volcengine), 01.AI (Yi), StepFun, and any OpenAI-compatible endpoint. Supports one-click online model fetching and quick switching of configured models and translation styles from the menu bar.
- ⚡ **Fast Streaming Output**: SSE (Server-Sent Events) typewriter streaming with real-time token usage display.
- 🔍 **Smart Language Detection**: Powered by Apple NaturalLanguage framework for automatic language recognition and smart bidirectional target language switching across 20+ languages.
- 📝 **Custom System Prompts**: Customize System Prompts for academic polishing, code commenting, summarization, and more.
- 📌 **Native macOS Aesthetics**: Liquid-smooth Material frosted visual styling with Dark/Light mode support, pin-to-top mode, ESC quick dismissal, and smart previous-app focus restoration.

---

## 📥 Installation

1. Go to the [Releases](../../releases) page and download the latest `KTranslator.zip` or `KTranslator.dmg`.
2. Unzip and drag `KTranslator.app` into your **Applications** folder.
3. Open `KTranslator.app` to start translating.
   > When prompted on first launch, grant Screen Recording permission under macOS **System Settings > Privacy & Security**.

---

## 🛠 Local Build & Development

### Requirements
- macOS 13.0 (Ventura) or later
- Xcode 15.0+

### Build Steps
1. Clone the repository:
   ```bash
   git clone https://github.com/antonyw/KTranslator.git
   cd KTranslator
   ```
2. Open `KTranslator.xcodeproj` in Xcode.
3. Select the `KTranslator` target and press `Cmd + R` to build and run.

### Build DMG / ZIP Package
Run the build script directly from terminal:
```bash
./build_dmg.sh
```

---

## 📄 License

This project is open-sourced under the [MIT License](LICENSE).
