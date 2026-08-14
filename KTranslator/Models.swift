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
        switch self {
        case .auto: return "自动检测 (Auto)"
        case .zh: return "简体中文"
        case .en: return "英语 (English)"
        case .ja: return "日语 (日本語)"
        case .ko: return "韩语 (한국어)"
        case .fr: return "法语 (Français)"
        case .de: return "德语 (Deutsch)"
        case .es: return "西班牙语 (Español)"
        case .ru: return "俄语 (Русский)"
        case .pt: return "葡萄牙语 (Português)"
        case .it: return "意大利语 (Italiano)"
        case .nl: return "荷兰语 (Nederlands)"
        case .ar: return "阿拉伯语 (العربية)"
        case .vi: return "越南语 (Tiếng Việt)"
        case .th: return "泰语 (ไทย)"
        case .tr: return "土耳其语 (Türkçe)"
        case .pl: return "波兰语 (Polski)"
        case .id: return "印尼语 (Bahasa Indonesia)"
        case .ms: return "马来语 (Bahasa Melayu)"
        case .hi: return "印地语 (हिन्दी)"
        case .uk: return "乌克兰语 (Українська)"
        case .cs: return "捷克语 (Čeština)"
        case .el: return "希腊语 (Ελληνικά)"
        case .sv: return "瑞典语 (Svenska)"
        case .ro: return "罗马尼亚语 (Română)"
        case .hu: return "匈牙利语 (Magyar)"
        }
    }
    
    var shortName: String {
        switch self {
        case .auto: return "自动"
        case .zh: return "中文"
        case .en: return "英语"
        case .ja: return "日语"
        case .ko: return "韩语"
        case .fr: return "法语"
        case .de: return "德语"
        case .es: return "西班牙语"
        case .ru: return "俄语"
        case .pt: return "葡萄牙语"
        case .it: return "意大利语"
        case .nl: return "荷兰语"
        case .ar: return "阿拉伯语"
        case .vi: return "越南语"
        case .th: return "泰语"
        case .tr: return "土耳其语"
        case .pl: return "波兰语"
        case .id: return "印尼语"
        case .ms: return "马来语"
        case .hi: return "印地语"
        case .uk: return "乌克兰语"
        case .cs: return "捷克语"
        case .el: return "希腊语"
        case .sv: return "瑞典语"
        case .ro: return "罗马尼亚语"
        case .hu: return "匈牙利语"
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
        switch self {
        case .smart: return "智能合并（推荐）"
        case .preserve: return "保留原始换行"
        case .mergeAll: return "全部合并为单行"
        }
    }
    
    var description: String {
        switch self {
        case .smart: return "自动识别并去除排版软折行，同时保留列表项与真实段落"
        case .preserve: return "完全保持 OCR 识别出的换行，适合代码、表格或诗歌"
        case .mergeAll: return "将所有换行统一合并为连续文本"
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
}
