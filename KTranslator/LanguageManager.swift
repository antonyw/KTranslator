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
    
    public var localeIdentifier: String {
        switch self {
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            return preferred.hasPrefix("zh") ? "zh-Hans" : "en"
        case .zh:
            return "zh-Hans"
        case .en:
            return "en"
        }
    }
    
    public var displayName: String {
        switch self {
        case .system:
            return L10n.languageSystem
        case .zh:
            return "简体中文"
        case .en:
            return "English"
        }
    }
}

/// Centralized manager for application UI localization and dynamic language switching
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
    @Published public private(set) var locale: Locale = Locale(identifier: "zh-Hans")
    @Published public private(set) var bundle: Bundle = .main
    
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
            currentLanguage = preferred.hasPrefix("zh") ? .zh : .en
        case .zh:
            currentLanguage = .zh
        case .en:
            currentLanguage = .en
        }
        
        let identifier = currentLanguage.localeIdentifier
        self.locale = Locale(identifier: identifier)
        
        if let path = Bundle.main.path(forResource: identifier, ofType: "lproj"),
           let langBundle = Bundle(path: path) {
            self.bundle = langBundle
        } else {
            self.bundle = .main
        }
    }
}

/// Centralized UI String Localization Repository powered by Apple String Catalogs
public enum L10n {
    public static var isChinese: Bool { LanguageManager.shared.isChinese }
    
    @inline(__always)
    public static func tr(_ key: String) -> String {
        LanguageManager.shared.bundle.localizedString(forKey: key, value: key, table: nil)
    }
    
    public static func tr(_ key: String, _ args: CVarArg...) -> String {
        let bundle = LanguageManager.shared.bundle
        let format = bundle.localizedString(forKey: key, value: key, table: nil)
        let locale = LanguageManager.shared.locale
        return String(format: format, locale: locale, arguments: args)
    }
    
    // MARK: - Menu Bar Extra
    public static func menuShowWindow(_ shortcut: String) -> String {
        tr("menu.show_window", shortcut)
    }
    public static func menuClipboardTranslate(_ shortcut: String) -> String {
        tr("menu.clipboard_translate", shortcut)
    }
    public static func menuOCRTranslate(_ shortcut: String) -> String {
        tr("menu.ocr_translate", shortcut)
    }
    public static func menuAppendOCRTranslate(_ shortcut: String) -> String {
        tr("menu.append_ocr_translate", shortcut)
    }
    public static var menuModel: String {
        tr("menu.model")
    }
    public static func menuModelWithCurrent(_ model: String) -> String {
        tr("menu.model_with_current", model)
    }
    public static var menuSwitchModel: String {
        tr("menu.switch_model")
    }
    public static func menuTranslationStyleWithCurrent(_ style: String) -> String {
        tr("menu.translation_style_with_current", style)
    }
    public static var menuPreferences: String {
        tr("menu.preferences")
    }
    public static var menuQuit: String {
        tr("menu.quit")
    }
    
    // MARK: - Main Window / Translation Panel
    public static var autoDetect: String {
        tr("translation.auto_detect")
    }
    public static func autoDetectWithLang(_ name: String) -> String {
        tr("translation.auto_detect_with_lang", name)
    }
    public static var swapLanguages: String {
        tr("translation.swap_languages")
    }
    public static func ocrTooltip(_ shortcut: String) -> String {
        tr("translation.ocr_tooltip", shortcut)
    }
    public static func appendOCRTooltip(_ shortcut: String) -> String {
        tr("translation.append_ocr_tooltip", shortcut)
    }
    public static var pinWindow: String {
        tr("translation.pin_window")
    }
    public static var unpinWindow: String {
        tr("translation.unpin_window")
    }
    public static var preferences: String {
        tr("translation.preferences")
    }
    public static var preferencesTitle: String {
        tr("translation.preferences_title")
    }
    public static var source: String {
        tr("translation.source")
    }
    public static var copySource: String {
        tr("translation.copy_source")
    }
    public static var clear: String {
        tr("translation.clear")
    }
    public static var sourcePlaceholder: String {
        tr("translation.source_placeholder")
    }
    public static var translate: String {
        tr("translation.translate")
    }
    public static var translating: String {
        tr("translation.translating")
    }
    public static var translateHelp: String {
        tr("translation.translate_help")
    }
    public static var translation: String {
        tr("translation.translation")
    }
    public static var copyTranslation: String {
        tr("translation.copy_translation")
    }
    public static var retryTranslation: String {
        tr("translation.retry_translation")
    }
    public static var aiTranslating: String {
        tr("translation.ai_translating")
    }
    public static var resultPlaceholder: String {
        tr("translation.result_placeholder")
    }
    public static func totalTokens(_ count: Int) -> String {
        tr("translation.tokens_count", count)
    }
    public static func translationError(_ desc: String) -> String {
        tr("translation.error", desc)
    }
    public static func ocrError(_ desc: String) -> String {
        tr("translation.ocr_error", desc)
    }
    public static var invalidBaseURLError: String {
        tr("translation.invalid_base_url_error")
    }
    
    // MARK: - Settings Window - Tabs
    public static var tabService: String { tr("settings.tab.service") }
    public static var tabOCR: String { tr("settings.tab.ocr") }
    public static var tabPrompts: String { tr("settings.tab.prompts") }
    public static var tabShortcuts: String { tr("settings.tab.shortcuts") }
    public static var tabGeneral: String { tr("settings.tab.general") }
    
    // MARK: - Settings - General
    public static var generalPreferences: String { tr("settings.general.preferences") }
    public static var uiLanguage: String { tr("settings.general.ui_language") }
    public static var uiLanguageDesc: String {
        tr("settings.general.ui_language_desc")
    }
    public static var languageSystem: String { tr("settings.general.language_system") }
    public static var languageZh: String { tr("settings.general.language_zh") }
    public static var languageEn: String { tr("settings.general.language_en") }
    public static var aboutSection: String { tr("settings.general.about_section") }
    public static var appDescription: String {
        tr("settings.general.app_description")
    }
    public static var versionLabel: String { tr("settings.general.version_label") }
    
    // MARK: - Settings - Service
    public static var llmProviderConfig: String { tr("settings.service.llm_provider_config") }
    public static var providerPreset: String { tr("settings.service.provider_preset") }
    public static var baseURL: String { tr("settings.service.base_url") }
    public static var apiKey: String { tr("settings.service.api_key") }
    public static var modelName: String { tr("settings.service.model_name") }
    public static var modelPlaceholder: String { tr("settings.service.model_placeholder") }
    public static var fetchModels: String { tr("settings.service.fetch_models") }
    public static var fetchingModels: String { tr("settings.service.fetching_models") }
    public static var noModelsFound: String { tr("settings.service.no_models_found") }
    public static func fetchSuccess(_ count: Int) -> String {
        tr("settings.service.fetch_success", count)
    }
    public static func fetchFailed(_ desc: String) -> String {
        tr("settings.service.fetch_failed", desc)
    }
    public static var temperature: String { tr("settings.service.temperature") }
    
    // MARK: - Settings - OCR
    public static var ocrConfigTitle: String { tr("settings.ocr.config_title") }
    public static var lineBreakStrategy: String { tr("settings.ocr.line_break_strategy") }
    public static var visualGeometryAnalysis: String { tr("settings.ocr.visual_geometry") }
    public static var visualGeometryDesc: String {
        tr("settings.ocr.visual_geometry_desc")
    }
    public static var hyphenRepair: String { tr("settings.ocr.hyphen_repair") }
    public static var hyphenRepairDesc: String {
        tr("settings.ocr.hyphen_repair_desc")
    }
    public static var cjkOptimization: String { tr("settings.ocr.cjk_optimization") }
    public static var cjkOptimizationDesc: String {
        tr("settings.ocr.cjk_optimization_desc")
    }
    public static var structuredProtection: String { tr("settings.ocr.structured_protection") }
    public static var structuredProtectionDesc: String {
        tr("settings.ocr.structured_protection_desc")
    }
    
    // MARK: - Settings - Prompt
    public static var customPromptTitle: String { tr("settings.prompt.custom_title") }
    public static var clearCustom: String { tr("settings.prompt.clear_custom") }
    public static var promptDescription: String {
        tr("settings.prompt.description")
    }
    public static var promptPlaceholder: String {
        tr("settings.prompt.placeholder")
    }
    public static var translationStyleLabel: String {
        tr("translation.style_label")
    }
    public static var translationStyleConfigTitle: String {
        tr("settings.prompt.style_title")
    }
    public static var translationStylePickerLabel: String {
        tr("settings.prompt.style_picker_label")
    }
    public static var translationStyleExampleSource: String {
        tr("settings.prompt.style_example_source")
    }
    public static func translationStyleExampleResult(_ text: String) -> String {
        tr("settings.prompt.style_example_result", text)
    }
    
    // MARK: - Settings - Shortcuts
    public static var globalShortcuts: String { tr("settings.shortcuts.global") }
    public static var resetAllDefaults: String { tr("settings.shortcuts.reset_all_defaults") }
    public static var shortcutDefaultBadge: String { tr("settings.shortcuts.default_badge") }
    public static func resetShortcutHelp(_ display: String) -> String {
        tr("settings.shortcuts.reset_shortcut_help", display)
    }
    public static var recordingPressKey: String { tr("settings.shortcuts.recording_press_key") }
    public static var recordingPressShortcut: String { tr("settings.shortcuts.recording_press_shortcut") }
    public static var escToCancel: String { tr("settings.shortcuts.esc_to_cancel") }
    public static var recordingHelp: String { tr("settings.shortcuts.recording_help") }
    public static var clickToRecordHelp: String { tr("settings.shortcuts.click_to_record_help") }
    public static var shortcutModifierError: String {
        tr("settings.shortcuts.modifier_error")
    }
    public static func shortcutConflictError(_ title: String) -> String {
        tr("settings.shortcuts.conflict_error", title)
    }
    public static var shortcutTip1: String {
        tr("settings.shortcuts.tip1")
    }
    public static var shortcutTip2: String {
        tr("settings.shortcuts.tip2")
    }
    
    // MARK: - Settings - Bottom
    public static var done: String { tr("common.done") }
    
    // MARK: - Error Messages
    public static var screenshotReadError: String { tr("error.screenshot_read") }
    public static var invalidBaseURL: String { tr("error.invalid_base_url") }
    public static var parseModelsError: String {
        tr("error.parse_models")
    }
    
    // MARK: - Contextual Word & Phrase Lookup
    public static var wordLookupHint: String {
        isChinese ? "双击或划选词/短语后点解析" : "Double-click or select word/phrase to look up"
    }
    public static var wordLookupHintWithPhrases: String {
        isChinese ? "悬停可见词组框，双击或划选后解析" : "Hover for phrase boxes; double-click or select"
    }
    public static var wordLookupAction: String {
        isChinese ? "语境解析" : "Analyze"
    }
    public static var wordLookupCachedAction: String {
        isChinese ? "查看释义 (缓存)" : "View (Cached)"
    }
    public static func wordLookupOnlyWord(_ word: String) -> String {
        isChinese ? "仅查 \"\(word)\"" : "Only \"\(word)\""
    }
    public static var wordLookupPhraseBadge: String {
        isChinese ? "短语" : "Phrase"
    }
    public static var wordLookupWordBadge: String {
        isChinese ? "单词" : "Word"
    }
    public static var wordLookupSelectedLabel: String {
        isChinese ? "已选" : "Selected"
    }
    public static var wordLookupCacheHitBadge: String {
        isChinese ? "缓存命中 · 0 Token" : "Cached · 0 Tokens"
    }
    public static var wordLookupPhraseMeaningsLabel: String {
        isChinese ? "常见释义与用法" : "Common Meanings & Usage"
    }
    public static var wordLookupAnalyzing: String {
        isChinese ? "正在结合句中语境分析全词性与义项..." : "Analyzing contextual POS & all definitions..."
    }
    public static var wordLookupTitle: String {
        isChinese ? "句中词义辨析" : "Contextual Word Analysis"
    }
    public static var wordLookupLemmaPrefix: String {
        isChinese ? "原形:" : "Lemma:"
    }
    public static var wordLookupContextBadge: String {
        isChinese ? "句中词性" : "In Sentence"
    }
    public static var wordLookupContextMeaningLabel: String {
        isChinese ? "当前句中含义" : "Meaning in Sentence"
    }
    public static var wordLookupAllMeaningsLabel: String {
        isChinese ? "全部词性与释义对比" : "All Parts of Speech & Meanings"
    }
    public static var wordLookupCurrentSenseBadge: String {
        isChinese ? "当前语境" : "Active"
    }
    public static var wordLookupClose: String {
        isChinese ? "关闭词义卡片" : "Close Word Lookup"
    }
    public static var wordLookupRetry: String {
        isChinese ? "重新分析单词" : "Retry Word Lookup"
    }
}
