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
    
    var prevalenceRank: Int {
        switch self {
        case .en: return 1   // English
        case .zh: return 2   // Chinese
        case .es: return 3   // Spanish
        case .hi: return 4   // Hindi
        case .ar: return 5   // Arabic
        case .fr: return 6   // French
        case .pt: return 7   // Portuguese
        case .ru: return 8   // Russian
        case .de: return 9   // German
        case .ja: return 10  // Japanese
        case .id: return 11  // Indonesian
        case .vi: return 12  // Vietnamese
        case .ko: return 13  // Korean
        case .tr: return 14  // Turkish
        case .it: return 15  // Italian
        case .th: return 16  // Thai
        case .pl: return 17  // Polish
        case .uk: return 18  // Ukrainian
        case .nl: return 19  // Dutch
        case .ms: return 20  // Malay
        case .ro: return 21  // Romanian
        case .el: return 22  // Greek
        case .cs: return 23  // Czech
        case .hu: return 24  // Hungarian
        case .sv: return 25  // Swedish
        case .auto: return 999
        }
    }
    
    private static let englishEmbedding = NLEmbedding.wordEmbedding(for: .english)
    
    /// Map Apple NaturalLanguage NLLanguage to Language enum
    static func from(nlLanguage: NLLanguage) -> Language? {
        switch nlLanguage {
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
    
    /// Detect language of given string with multi-language ambiguity handling and prevalence ranking
    static func detect(from text: String) -> Language? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        
        // 1. Script-level direct detection for distinct writing systems
        var hasHan = false
        var hasKana = false
        var hasHangul = false
        var hasArabic = false
        var hasThai = false
        var hasDevanagari = false
        var hasGreek = false
        var hasCyrillic = false
        var hasUkrainianSpecific = false
        var hasRussianSpecific = false
        
        for scalar in trimmed.unicodeScalars {
            let val = scalar.value
            // Hiragana & Katakana
            if (0x3040...0x309F).contains(val) || (0x30A0...0x30FF).contains(val) {
                hasKana = true
            }
            // Hangul
            if (0xAC00...0xD7AF).contains(val) || (0x1100...0x11FF).contains(val) {
                hasHangul = true
            }
            // Han (Chinese Characters)
            if (0x4E00...0x9FFF).contains(val) || (0x3400...0x4DBF).contains(val) || (0x20000...0x2A6DF).contains(val) {
                hasHan = true
            }
            // Arabic
            if (0x0600...0x06FF).contains(val) || (0x0750...0x077F).contains(val) {
                hasArabic = true
            }
            // Thai
            if (0x0E00...0x0E7F).contains(val) {
                hasThai = true
            }
            // Devanagari (Hindi)
            if (0x0900...0x097F).contains(val) {
                hasDevanagari = true
            }
            // Greek
            if (0x0370...0x03FF).contains(val) {
                hasGreek = true
            }
            // Cyrillic
            if (0x0400...0x04FF).contains(val) || (0x0500...0x052F).contains(val) {
                hasCyrillic = true
                // Ukrainian specific characters: і, ї, є, ґ
                if [0x0456, 0x0457, 0x0454, 0x0491, 0x0406, 0x0407, 0x0404, 0x0490].contains(val) {
                    hasUkrainianSpecific = true
                }
                // Russian specific characters: ё, ъ, ы, э
                if [0x0451, 0x044A, 0x044B, 0x044D, 0x0401, 0x042A, 0x042B, 0x042D].contains(val) {
                    hasRussianSpecific = true
                }
            }
        }
        
        if hasKana { return .ja }
        if hasHangul { return .ko }
        if hasHan { return .zh }
        if hasArabic { return .ar }
        if hasThai { return .th }
        if hasDevanagari { return .hi }
        if hasGreek { return .el }
        
        if hasCyrillic {
            if hasUkrainianSpecific && !hasRussianSpecific { return .uk }
            if hasRussianSpecific && !hasUkrainianSpecific { return .ru }
            
            let recognizer = NLLanguageRecognizer()
            recognizer.processString(trimmed)
            let hypotheses = recognizer.languageHypotheses(withMaximum: 5)
            let ukProb = hypotheses[.ukrainian] ?? 0.0
            let ruProb = hypotheses[.russian] ?? 0.0
            if ukProb > 0.8 && ruProb < 0.2 { return .uk }
            if ruProb > 0.8 && ukProb < 0.2 { return .ru }
            // When ambiguous between Russian and Ukrainian, Russian has higher prevalence
            return .ru
        }
        
        // 2. Multi-language hypothesis evaluation & prevalence ranking
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(trimmed)
        let hypotheses = recognizer.languageHypotheses(withMaximum: 30)
        
        var langProbs: [Language: Double] = [:]
        for (nl, p) in hypotheses {
            if let lang = from(nlLanguage: nl) {
                langProbs[lang, default: 0.0] += p
            }
        }
        
        let rawMaxProb = langProbs.values.max() ?? 0.0
        
        // English lexicon support for single words and short phrases:
        let words = trimmed.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }
        let allWordsInEnglishLexicon = !words.isEmpty && words.allSatisfy { englishEmbedding?.contains($0) == true }
        
        // Non-English greeting/loanword exclusions from English lexicon false-positives
        let nonEnglishExceptions: Set<String> = [
            "amigo", "amigos", "hola", "adios", "gracias", "buenos", "dias", "por", "favor",
            "bonjour", "merci", "salut", "vie", "revoir",
            "danke", "hallo", "guten", "morgen", "tschuss", "wiedersehen",
            "dank", "alsjeblieft", "goedemorgen", "ciao", "grazie", "obrigado"
        ]
        let containsNonEnglishException = words.contains { nonEnglishExceptions.contains($0) }
        
        if allWordsInEnglishLexicon && !containsNonEnglishException {
            langProbs[.en] = max(langProbs[.en] ?? 0.0, rawMaxProb, 0.50)
        }
        
        guard !langProbs.isEmpty else {
            if let dom = recognizer.dominantLanguage, let lang = from(nlLanguage: dom) {
                return lang
            }
            return .en
        }
        
        let maxProb = langProbs.values.max() ?? 0.0
        
        // Unambiguous winner with overwhelming confidence
        let sortedByProb = langProbs.sorted { $0.value > $1.value }
        if let top1 = sortedByProb.first {
            let top2Prob = sortedByProb.count > 1 ? sortedByProb[1].value : 0.0
            if top1.value >= 0.80 && (top1.value - top2Prob >= 0.45 || top1.value >= top2Prob * 3.0) {
                return top1.key
            }
        }
        
        // When a word or phrase can satisfy multiple candidate languages:
        // Filter candidates with meaningful confidence and sort by prevalence rank (most widely used first)
        let candidateThreshold = max(0.04, maxProb * 0.20)
        let candidateList = langProbs.filter { $0.value >= candidateThreshold }
        
        let sortedByPrevalence = candidateList.sorted { (a, b) -> Bool in
            let diff = a.value - b.value
            if diff > 0.30 { return true }
            if diff < -0.30 { return false }
            
            if a.key.prevalenceRank != b.key.prevalenceRank {
                return a.key.prevalenceRank < b.key.prevalenceRank
            }
            return a.value > b.value
        }
        
        return sortedByPrevalence.first?.key ?? sortedByProb.first?.key ?? .en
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
