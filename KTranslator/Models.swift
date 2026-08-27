//
//  Models.swift
//  KTranslator
//

import Foundation
import NaturalLanguage

enum Language: String, CaseIterable, Identifiable, Codable {
    case auto = "Auto"
    case zh = "中文"
    case en = "English"
    case ja = "日本語"
    case ko = "한국어"
    case fr = "Français"
    case de = "Deutsch"
    case es = "Español"
    case ru = "Русский"
    case pt = "Português"
    case it = "Italiano"
    case nl = "Nederlands"
    case ar = "العربية"
    case vi = "Tiếng Việt"
    case th = "ไทย"
    case tr = "Türkçe"
    case pl = "Polski"
    case id = "Bahasa Indonesia"
    case ms = "Bahasa Melayu"
    case hi = "हिन्दी"
    case uk = "Українська"
    case cs = "Čeština"
    case el = "Ελληνικά"
    case sv = "Svenska"
    case ro = "Română"
    case hu = "Magyar"
    
    var id: String { self.rawValue }
    
    var displayName: String {
        let isZh = LanguageManager.shared.isChinese
        switch self {
        case .auto: return isZh ? "自动检测 (Auto)" : "Auto Detect"
        case .zh: return isZh ? "简体中文" : "Chinese (Simplified)"
        case .en: return isZh ? "英语 (English)" : "English"
        case .ja: return isZh ? "日语 (日本語)" : "Japanese (日本語)"
        case .ko: return isZh ? "韩语 (한국어)" : "Korean (한국어)"
        case .fr: return isZh ? "法语 (Français)" : "French (Français)"
        case .de: return isZh ? "德语 (Deutsch)" : "German (Deutsch)"
        case .es: return isZh ? "西班牙语 (Español)" : "Spanish (Español)"
        case .ru: return isZh ? "俄语 (Русский)" : "Russian (Русский)"
        case .pt: return isZh ? "葡萄牙语 (Português)" : "Portuguese (Português)"
        case .it: return isZh ? "意大利语 (Italiano)" : "Italian (Italiano)"
        case .nl: return isZh ? "荷兰语 (Nederlands)" : "Dutch (Nederlands)"
        case .ar: return isZh ? "阿拉伯语 (العربية)" : "Arabic (العربية)"
        case .vi: return isZh ? "越南语 (Tiếng Việt)" : "Vietnamese (Tiếng Việt)"
        case .th: return isZh ? "泰语 (ไทย)" : "Thai (ไทย)"
        case .tr: return isZh ? "土耳其语 (Türkçe)" : "Turkish (Türkçe)"
        case .pl: return isZh ? "波兰语 (Polski)" : "Polish (Polski)"
        case .id: return isZh ? "印尼语 (Bahasa Indonesia)" : "Indonesian (Bahasa Indonesia)"
        case .ms: return isZh ? "马来语 (Bahasa Melayu)" : "Malay (Bahasa Melayu)"
        case .hi: return isZh ? "印地语 (हिन्दी)" : "Hindi (हिन्दी)"
        case .uk: return isZh ? "乌克兰语 (Українська)" : "Ukrainian (Українська)"
        case .cs: return isZh ? "捷克语 (Čeština)" : "Czech (Čeština)"
        case .el: return isZh ? "希腊语 (Ελληνικά)" : "Greek (Ελληνικά)"
        case .sv: return isZh ? "瑞典语 (Svenska)" : "Swedish (Svenska)"
        case .ro: return isZh ? "罗马尼亚语 (Română)" : "Romanian (Română)"
        case .hu: return isZh ? "匈牙利语 (Magyar)" : "Hungarian (Magyar)"
        }
    }
    
    var shortName: String {
        let isZh = LanguageManager.shared.isChinese
        switch self {
        case .auto: return isZh ? "自动" : "Auto"
        case .zh: return isZh ? "中文" : "Chinese"
        case .en: return isZh ? "英语" : "English"
        case .ja: return isZh ? "日语" : "Japanese"
        case .ko: return isZh ? "韩语" : "Korean"
        case .fr: return isZh ? "法语" : "French"
        case .de: return isZh ? "德语" : "German"
        case .es: return isZh ? "西班牙语" : "Spanish"
        case .ru: return isZh ? "俄语" : "Russian"
        case .pt: return isZh ? "葡萄牙语" : "Portuguese"
        case .it: return isZh ? "意大利语" : "Italian"
        case .nl: return isZh ? "荷兰语" : "Dutch"
        case .ar: return isZh ? "阿拉伯语" : "Arabic"
        case .vi: return isZh ? "越南语" : "Vietnamese"
        case .th: return isZh ? "泰语" : "Thai"
        case .tr: return isZh ? "土耳其语" : "Turkish"
        case .pl: return isZh ? "波兰语" : "Polish"
        case .id: return isZh ? "印尼语" : "Indonesian"
        case .ms: return isZh ? "马来语" : "Malay"
        case .hi: return isZh ? "印地语" : "Hindi"
        case .uk: return isZh ? "乌克兰语" : "Ukrainian"
        case .cs: return isZh ? "捷克语" : "Czech"
        case .el: return isZh ? "希腊语" : "Greek"
        case .sv: return isZh ? "瑞典语" : "Swedish"
        case .ro: return isZh ? "罗马尼亚语" : "Romanian"
        case .hu: return isZh ? "匈牙利语" : "Hungarian"
        }
    }
    
    /// Detect language of given string using Apple NaturalLanguage framework
    static func detect(from text: String) -> Language? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(trimmed)
        
        guard let dominant = recognizer.dominantLanguage else { return nil }
        
        switch dominant {
        case .english:
            return .en
        case .simplifiedChinese, .traditionalChinese:
            return .zh
        case .japanese:
            return .ja
        case .korean:
            return .ko
        case .french:
            return .fr
        case .german:
            return .de
        case .spanish:
            return .es
        case .russian:
            return .ru
        case .portuguese:
            return .pt
        case .italian:
            return .it
        case .dutch:
            return .nl
        case .arabic:
            return .ar
        case .vietnamese:
            return .vi
        case .thai:
            return .th
        case .turkish:
            return .tr
        case .polish:
            return .pl
        case .indonesian:
            return .id
        case .malay:
            return .ms
        case .hindi:
            return .hi
        case .ukrainian:
            return .uk
        case .czech:
            return .cs
        case .greek:
            return .el
        case .swedish:
            return .sv
        case .romanian:
            return .ro
        case .hungarian:
            return .hu
        default:
            return nil
        }
    }
}

enum PromptMode: String, CaseIterable, Identifiable, Codable {
    case translate = "翻译"
    case polish = "润色"
    case summarize = "总结"
    case codeComment = "代码注释"
    case custom = "自定义"
    
    var id: String { self.rawValue }
    
    var title: String {
        let isZh = LanguageManager.shared.isChinese
        switch self {
        case .translate: return isZh ? "翻译" : "Translation"
        case .polish: return isZh ? "润色" : "Polish"
        case .summarize: return isZh ? "总结" : "Summary"
        case .codeComment: return isZh ? "代码注释" : "Code Comment"
        case .custom: return isZh ? "自定义" : "Custom"
        }
    }
    
    var iconName: String {
        switch self {
        case .translate: return "character.bubble"
        case .polish: return "wand.and.stars"
        case .summarize: return "doc.text.magnifyingglass"
        case .codeComment: return "chevron.left.forwardslash.chevron.right"
        case .custom: return "slider.horizontal.3"
        }
    }
    
    var systemPrompt: String {
        switch self {
        case .translate:
            return "你是一个精通多国语言的专业翻译官。请将用户输入的文本精准、地道地翻译成目标语言。请智能理顺排版产生的软折行，同时保留真实段落、代码与列表结构。只输出翻译结果，不要输出任何额外的解释、开场白或引导词。"
        case .polish:
            return "你是一个地道的母语表达专家和地道文章润色者。请在保留原文意思的前提下，对输入的文本进行地道、流畅、优雅的润色。直接返回润色后的结果。"
        case .summarize:
            return "请对用户输入的文本进行简明扼要的总结，提炼出核心要点，使用条理清晰的清单格式输出。"
        case .codeComment:
            return "你是一个顶尖软件工程师。请将代码中的注释翻译成目标语言，或者为输入的代码块添加清晰、准确的中文注释。只输出代码和注释。"
        case .custom:
            return "请处理用户输入的文本。"
        }
    }
}

enum OCRLineBreakMode: String, CaseIterable, Identifiable, Codable {
    case smart = "smart"
    case preserve = "preserve"
    case mergeAll = "mergeAll"
    
    var id: String { self.rawValue }
    
    var title: String {
        let isZh = LanguageManager.shared.isChinese
        switch self {
        case .smart: return isZh ? "智能合并（推荐）" : "Smart Merge (Recommended)"
        case .preserve: return isZh ? "保留原始换行" : "Preserve Line Breaks"
        case .mergeAll: return isZh ? "全部合并为单行" : "Merge to Single Line"
        }
    }
    
    var description: String {
        let isZh = LanguageManager.shared.isChinese
        switch self {
        case .smart: return isZh ? "自动识别并去除排版软折行，同时保留列表项与真实段落" : "Automatically detect and remove soft line breaks while preserving lists and genuine paragraphs"
        case .preserve: return isZh ? "完全保持 OCR 识别出的换行，适合代码、表格或诗歌" : "Completely preserve line breaks recognized by OCR, suitable for code, tables, or poetry"
        case .mergeAll: return isZh ? "将所有换行统一合并为连续文本" : "Merge all line breaks into continuous text"
        }
    }
}

struct APIConfig: Codable, Equatable {
    var providerName: String = "DeepSeek"
    var baseURL: String = "https://api.deepseek.com"
    var apiKey: String = ""
    var modelName: String = "deepseek-chat"
    var temperature: Double = 0.3
}

struct TokenUsage: Codable, Equatable {
    var promptTokens: Int
    var completionTokens: Int
    var totalTokens: Int {
        return promptTokens + completionTokens
    }
}

extension Notification.Name {
    static let updateSourceTextNotification = Notification.Name("updateSourceTextNotification")
    static let focusAndSelectSourceTextNotification = Notification.Name("focusAndSelectSourceTextNotification")
    static let openSettingsNotification = Notification.Name("openSettingsNotification")
    static let providerDidChangeNotification = Notification.Name("providerDidChangeNotification")
}
