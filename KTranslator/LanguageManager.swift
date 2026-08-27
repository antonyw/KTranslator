//
//  LanguageManager.swift
//  KTranslator
//

import SwiftUI
import Combine

/// Supported UI display languages
public enum AppLanguage: String, CaseIterable, Identifiable, Codable {
    case system = "system"
    case zh = "zh-Hans"
    case en = "en"
    
    public var id: String { rawValue }
    
    public var displayName: String {
        switch self {
        case .system:
            return LanguageManager.shared.isChinese ? "跟随系统 (System Default)" : "System Default"
        case .zh:
            return "简体中文"
        case .en:
            return "English"
        }
    }
}

/// Centralized manager for application UI localization and language switching
public class LanguageManager: ObservableObject {
    public static let shared = LanguageManager()
    
    private let appLanguageKey = "app_ui_language"
    
    @Published public var selectedLanguage: AppLanguage {
        didSet {
            UserDefaults.standard.set(selectedLanguage.rawValue, forKey: appLanguageKey)
            updateCurrentLanguage()
        }
    }
    
    @Published public private(set) var currentLanguage: AppLanguage = .zh
    
    private init() {
        if let saved = UserDefaults.standard.string(forKey: appLanguageKey),
           let lang = AppLanguage(rawValue: saved) {
            self.selectedLanguage = lang
        } else {
            self.selectedLanguage = .system
        }
        updateCurrentLanguage()
    }
    
    public var isChinese: Bool {
        return currentLanguage == .zh
    }
    
    private func updateCurrentLanguage() {
        switch selectedLanguage {
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            if preferred.hasPrefix("zh") {
                currentLanguage = .zh
            } else {
                currentLanguage = .en
            }
        case .zh:
            currentLanguage = .zh
        case .en:
            currentLanguage = .en
        }
    }
}

/// Centralized UI String Localization Repository
public enum L10n {
    public static var isChinese: Bool { LanguageManager.shared.isChinese }
    
    // MARK: - Menu Bar Extra
    public static func menuShowWindow(_ shortcut: String) -> String {
        isChinese ? "显示翻译界面 (\(shortcut))" : "Show Translation Window (\(shortcut))"
    }
    public static func menuOCRTranslate(_ shortcut: String) -> String {
        isChinese ? "截图 OCR 翻译 (\(shortcut))" : "OCR Screenshot Translation (\(shortcut))"
    }
    public static func menuAppendOCRTranslate(_ shortcut: String) -> String {
        isChinese ? "追加 OCR 翻译 (\(shortcut))" : "Append OCR Translation (\(shortcut))"
    }
    public static var menuModel: String {
        isChinese ? "模型" : "Model"
    }
    public static func menuModelWithCurrent(_ model: String) -> String {
        isChinese ? "模型: \(model)" : "Model: \(model)"
    }
    public static var menuSwitchModel: String {
        isChinese ? "切换模型" : "Switch Model"
    }
    public static var menuPreferences: String {
        isChinese ? "偏好设置..." : "Preferences..."
    }
    public static var menuQuit: String {
        isChinese ? "退出 KTranslator" : "Quit KTranslator"
    }
    
    // MARK: - Main Window / Translation Panel
    public static var autoDetect: String {
        isChinese ? "自动检测" : "Auto Detect"
    }
    public static func autoDetectWithLang(_ name: String) -> String {
        isChinese ? "自动检测 (\(name))" : "Auto Detect (\(name))"
    }
    public static var swapLanguages: String {
        isChinese ? "切换语言" : "Swap Languages"
    }
    public static func ocrTooltip(_ shortcut: String) -> String {
        isChinese ? "截图 OCR 识别翻译 (\(shortcut))" : "OCR Screenshot Translation (\(shortcut))"
    }
    public static func appendOCRTooltip(_ shortcut: String) -> String {
        isChinese ? "追加截图 OCR 翻译 (\(shortcut))" : "Append OCR Translation (\(shortcut))"
    }
    public static var pinWindow: String {
        isChinese ? "固定窗口在最前" : "Pin Window on Top"
    }
    public static var unpinWindow: String {
        isChinese ? "取消窗口固定" : "Unpin Window"
    }
    public static var preferences: String {
        isChinese ? "偏好设置" : "Preferences"
    }
    public static var preferencesTitle: String {
        isChinese ? "偏好设置" : "Preferences"
    }
    public static var source: String {
        isChinese ? "原文" : "Source"
    }
    public static var copySource: String {
        isChinese ? "复制原文" : "Copy Source"
    }
    public static var clear: String {
        isChinese ? "清空" : "Clear"
    }
    public static var sourcePlaceholder: String {
        isChinese ? "在此输入文本（Enter 翻译，Shift+Enter 换行）..." : "Enter text here (Enter to translate, Shift+Enter for newline)..."
    }
    public static var translate: String {
        isChinese ? "翻译" : "Translate"
    }
    public static var translating: String {
        isChinese ? "翻译中..." : "Translating..."
    }
    public static var translateHelp: String {
        isChinese ? "翻译 (Enter)" : "Translate (Enter)"
    }
    public static var translation: String {
        isChinese ? "译文" : "Translation"
    }
    public static var copyTranslation: String {
        isChinese ? "复制译文" : "Copy Translation"
    }
    public static var retryTranslation: String {
        isChinese ? "重新翻译" : "Retry Translation"
    }
    public static var aiTranslating: String {
        isChinese ? "AI 正在思考并翻译中..." : "AI is translating..."
    }
    public static var resultPlaceholder: String {
        isChinese ? "翻译结果将在此显示" : "Translation will appear here"
    }
    public static func totalTokens(_ count: Int) -> String {
        isChinese ? "共计: \(count) \(count == 1 ? "token" : "tokens")" : "Total: \(count) \(count == 1 ? "token" : "tokens")"
    }
    public static func translationError(_ desc: String) -> String {
        isChinese ? "翻译请求失败: \(desc)" : "Translation failed: \(desc)"
    }
    public static func ocrError(_ desc: String) -> String {
        isChinese ? "OCR 识别失败: \(desc)" : "OCR failed: \(desc)"
    }
    public static var invalidBaseURLError: String {
        isChinese ? "翻译请求失败: 无效的 Base URL 配置" : "Translation failed: Invalid Base URL configuration"
    }
    
    // MARK: - Settings Window - Tabs
    public static var tabService: String { isChinese ? "服务配置" : "Service" }
    public static var tabOCR: String { isChinese ? "OCR 排版" : "OCR" }
    public static var tabPrompts: String { isChinese ? "提示词" : "Prompts" }
    public static var tabShortcuts: String { isChinese ? "快捷键" : "Shortcuts" }
    public static var tabGeneral: String { isChinese ? "通用" : "General" }
    
    // MARK: - Settings - General
    public static var generalPreferences: String { isChinese ? "常规偏好设置" : "General Preferences" }
    public static var uiLanguage: String { isChinese ? "界面语言" : "Language" }
    public static var uiLanguageDesc: String {
        isChinese ? "设置应用程序的界面显示语言，默认跟随系统设置。" : "Select the display language for the application interface. Defaults to system setting."
    }
    public static var languageSystem: String { isChinese ? "跟随系统 (System Default)" : "System Default" }
    public static var languageZh: String { isChinese ? "简体中文 (Chinese)" : "简体中文 (Chinese)" }
    public static var languageEn: String { isChinese ? "English" : "English" }
    public static var aboutSection: String { isChinese ? "关于 KTranslator" : "About KTranslator" }
    public static var appDescription: String {
        isChinese ? "轻量、高效的 macOS 原生 AI 截图 OCR 与输入翻译工具" : "A lightweight, powerful native macOS AI OCR & translation tool"
    }
    public static var versionLabel: String { isChinese ? "版本" : "Version" }
    
    // MARK: - Settings - Service
    public static var llmProviderConfig: String { isChinese ? "大模型服务商配置" : "AI Service Provider Configuration" }
    public static var providerPreset: String { isChinese ? "服务商预设" : "Provider Preset" }
    public static var baseURL: String { isChinese ? "接口地址 (Base URL)" : "Base URL" }
    public static var apiKey: String { isChinese ? "密钥 (API Key)" : "API Key" }
    public static var modelName: String { isChinese ? "模型名称 (Model)" : "Model Name" }
    public static var modelPlaceholder: String { isChinese ? "输入或获取模型名称" : "Enter or fetch model name" }
    public static var fetchModels: String { isChinese ? "拉取模型" : "Fetch Models" }
    public static var fetchingModels: String { isChinese ? "拉取中" : "Fetching..." }
    public static var noModelsFound: String { isChinese ? "未获取到模型列表" : "No models found" }
    public static func fetchSuccess(_ count: Int) -> String {
        isChinese ? "成功获取 \(count) 个在线模型" : "Successfully fetched \(count) online models"
    }
    public static func fetchFailed(_ desc: String) -> String {
        isChinese ? "获取失败: \(desc)" : "Fetch failed: \(desc)"
    }
    public static var temperature: String { isChinese ? "随机度 (Temperature)" : "Temperature" }
    
    // MARK: - Settings - OCR
    public static var ocrConfigTitle: String { isChinese ? "OCR 识别与排版" : "OCR Recognition & Typography" }
    public static var lineBreakStrategy: String { isChinese ? "换行处理策略：" : "Line Break Strategy:" }
    public static var visualGeometryAnalysis: String { isChinese ? "视觉几何排版分析" : "Visual Layout Analysis" }
    public static var visualGeometryDesc: String {
        isChinese ? "自动计算行距与行宽，精准区分排版软折行与真实段落" : "Calculates line spacing and width to accurately distinguish soft line breaks from true paragraphs"
    }
    public static var hyphenRepair: String { isChinese ? "英文连字符修复" : "Hyphen Reconnection" }
    public static var hyphenRepairDesc: String {
        isChinese ? "自动识别并合并换行断开的单词（如 inter- national）" : "Automatically detects and merges words broken across lines (e.g. inter- national)"
    }
    public static var cjkOptimization: String { isChinese ? "中文排版优化" : "CJK Typography Optimization" }
    public static var cjkOptimizationDesc: String {
        isChinese ? "中文字符无缝连接不产生多余空格，中英与数字保留标准间距" : "Seamlessly joins CJK characters without extra spaces, while keeping standard spacing between Chinese, English, and digits"
    }
    public static var structuredProtection: String { isChinese ? "结构化内容保护" : "Structured Content Protection" }
    public static var structuredProtectionDesc: String {
        isChinese ? "列表项（1. 2. 3. / • ）、代码块与标点独占行均不误合并" : "List items (1. 2. 3. / • ), code blocks, and standalone punctuation are preserved"
    }
    
    // MARK: - Settings - Prompt
    public static var customPromptTitle: String { isChinese ? "自定义 Prompt (系统提示词)" : "Custom Prompt (System Prompt)" }
    public static var clearCustom: String { isChinese ? "清空自定义" : "Clear Custom" }
    public static var promptDescription: String {
        isChinese ? "输入自定义系统提示词后，大模型将遵循该指示进行文本处理；留空则使用内置的高水准翻译提示词：" : "When set, the LLM follows this instruction. Leave empty to use the built-in professional translation prompt:"
    }
    public static var promptPlaceholder: String {
        isChinese ? "例如：你是一个资深科技论文翻译官，请使用地道学术英语翻译以下内容..." : "e.g. You are a senior technical paper translator, please translate into academic English..."
    }
    
    // MARK: - Settings - Shortcuts
    public static var globalShortcuts: String { isChinese ? "全局快捷键" : "Global Shortcuts" }
    public static var resetAllDefaults: String { isChinese ? "恢复全部默认" : "Reset All to Defaults" }
    public static var shortcutDefaultBadge: String { isChinese ? "默认" : "Default" }
    public static func resetShortcutHelp(_ display: String) -> String {
        isChinese ? "恢复为默认快捷键 (\(display))" : "Reset to default shortcut (\(display))"
    }
    public static var recordingPressKey: String { isChinese ? "按下按键..." : "Press a key..." }
    public static var recordingPressShortcut: String { isChinese ? "按下快捷键..." : "Press shortcut..." }
    public static var escToCancel: String { isChinese ? "Esc 取消" : "Esc to cancel" }
    public static var recordingHelp: String { isChinese ? "正在录制快捷键，按 Esc 键取消" : "Recording shortcut, press Esc to cancel" }
    public static var clickToRecordHelp: String { isChinese ? "点击以修改快捷键" : "Click to record shortcut" }
    public static var shortcutModifierError: String {
        isChinese ? "快捷键需包含 ⌥、⌘ 或 ⌃ 等修饰键" : "Shortcut must include modifiers like ⌥, ⌘, or ⌃"
    }
    public static func shortcutConflictError(_ title: String) -> String {
        isChinese ? "该快捷键与「\(title)」冲突" : "This shortcut conflicts with \"\(title)\""
    }
    public static var shortcutTip1: String {
        isChinese ? "点击快捷键按钮即可录制自定义快捷键，支持 ⌥、⌘、⌃、⇧ 等组合；按 Esc 键可取消录制。" : "Click the shortcut button to record custom shortcuts (supports ⌥, ⌘, ⌃, ⇧). Press Esc to cancel."
    }
    public static var shortcutTip2: String {
        isChinese ? "截图 OCR 功能需要在系统「设置 > 隐私与安全性 > 屏幕录制」中授予权限。" : "Screenshot OCR feature requires Screen Recording permission in macOS System Settings."
    }
    
    // MARK: - Settings - Bottom
    public static var done: String { isChinese ? "完成" : "Done" }
    
    // MARK: - Error Messages
    public static var screenshotReadError: String { isChinese ? "无法读取截图文件" : "Unable to read screenshot file" }
    public static var invalidBaseURL: String { isChinese ? "无效的 Base URL" : "Invalid Base URL" }
    public static var parseModelsError: String {
        isChinese ? "无法解析模型列表，请确认 API Key 和 Base URL" : "Failed to parse model list. Please check API Key and Base URL"
    }
}
