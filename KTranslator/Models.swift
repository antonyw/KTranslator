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
    
    var code: String {
        switch self {
        case .auto: return "auto"
        case .zh: return "zh"
        case .en: return "en"
        case .ja: return "ja"
        case .ko: return "ko"
        case .fr: return "fr"
        case .de: return "de"
        case .es: return "es"
        case .ru: return "ru"
        case .pt: return "pt"
        case .it: return "it"
        case .nl: return "nl"
        case .ar: return "ar"
        case .vi: return "vi"
        case .th: return "th"
        case .tr: return "tr"
        case .pl: return "pl"
        case .id: return "id"
        case .ms: return "ms"
        case .hi: return "hi"
        case .uk: return "uk"
        case .cs: return "cs"
        case .el: return "el"
        case .sv: return "sv"
        case .ro: return "ro"
        case .hu: return "hu"
        }
    }
    
    var displayName: String {
        L10n.tr("language.\(code).display")
    }
    
    var shortName: String {
        L10n.tr("language.\(code).short")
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
        switch self {
        case .translate: return L10n.tr("quick_mode.translate.title")
        case .polish: return L10n.tr("quick_mode.polish.title")
        case .summarize: return L10n.tr("quick_mode.summarize.title")
        case .codeComment: return L10n.tr("quick_mode.codeComment.title")
        case .custom: return L10n.tr("quick_mode.custom.title")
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
            return TranslationStyle.balanced.systemPrompt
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
        L10n.tr("ocr_line_break.\(rawValue).title")
    }
    
    var description: String {
        L10n.tr("ocr_line_break.\(rawValue).desc")
    }
}

enum TranslationStyle: String, CaseIterable, Identifiable, Codable {
    case literal = "literal"
    case balanced = "balanced"
    case localized = "localized"
    
    static let storageKey = "translationStyle"
    
    static func fromStorage(_ rawValue: String) -> TranslationStyle {
        TranslationStyle(rawValue: rawValue) ?? .balanced
    }
    
    var id: String { rawValue }
    
    var shortTitle: String {
        L10n.tr("translation_style.\(rawValue).short")
    }
    
    var title: String {
        L10n.tr("translation_style.\(rawValue).title")
    }
    
    var description: String {
        L10n.tr("translation_style.\(rawValue).desc")
    }
    
    var exampleOutput: String {
        L10n.tr("translation_style.\(rawValue).example")
    }
    
    var iconName: String {
        switch self {
        case .literal: return "text.alignleft"
        case .balanced: return "slider.horizontal.3"
        case .localized: return "sparkles"
        }
    }
    
    var systemPrompt: String {
        switch self {
        case .literal:
            return """
            你是一个严谨的直译引擎。请将用户输入的文本尽可能贴近原文词汇与句式结构进行准确直译，保持近乎一对一的词义对应：
            - 忠实传达原文的每一个实词与逻辑关系，不要擅自增删信息、扩写修饰或过度意译。
            - 避免使用华丽辞藻、套话或过度本土化的成语/习语替代原文直白表达。
            - 仅在目标语言语法所必需的最小限度内调整语序，确保语义清晰无歧义。
            - 智能理顺排版产生的软折行，同时保留真实段落、代码与列表结构。
            - 只输出翻译结果，不要输出任何额外的解释、开场白或引导词。

            You are a strict literal translation engine. Translate the text faithfully into the target language, keeping close to the original wording, clause structure, and near one-to-one word meaning correspondence. Do NOT embellish, paraphrase freely, add unstated phrases, or replace plain expressions with idioms. Make only minimal grammatical adjustments required for readability. Treat soft line breaks caused by formatting as continuous sentences while preserving genuine paragraph breaks, code, and lists. Output ONLY the translation.
            """
        case .balanced:
            return """
            你是一个专业、克制的翻译引擎。请将用户输入的文本准确、自然地翻译成目标语言：
            - 忠实还原原文含义与语气，在保持原意和主要结构清晰的前提下使译文流畅自然。
            - 克制本地化程度：不要为了追求“文采”或“地道”而擅自增添原文没有的意象、修饰语或过度意译。
            - 智能理顺排版产生的软折行，同时保留真实段落、代码与列表结构。
            - 只输出翻译结果，不要输出任何额外的解释、开场白或引导词。

            You are a professional, restrained translation engine. Translate the text accurately and naturally into the target language. Keep the output clear and fluent while staying faithful to the source meaning and tone. Avoid over-localization, literary embellishment, or adding imagery not present in the source text. Treat soft line breaks caused by formatting as continuous sentences while preserving genuine paragraph breaks, code, and lists. Output ONLY the translation.
            """
        case .localized:
            return """
            你是一个精通多国语言的专业翻译官。请将用户输入的文本精准、地道、流畅地本地化翻译成目标语言，优先符合母语者的自然表达习惯，可灵活调整句式并选用恰当的地道表达。请智能理顺排版产生的软折行，同时保留真实段落、代码与列表结构。只输出翻译结果，不要输出任何额外的解释、开场白或引导词。

            You are a professional translation engine. Translate the text into highly natural, idiomatic, fluent, and localized target-language expression that reads as if originally written by a native speaker. Treat soft line breaks caused by formatting as continuous sentences while preserving genuine paragraph breaks, code, and lists. You must only translate the text content, never interpret it. Output ONLY the translation.
            """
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

// MARK: - English Word & Phrase Contextual Lookup Models

struct DetectedPhrase: Equatable, Identifiable {
    var id: String { "\(range.location)-\(range.length)" }
    var text: String
    var range: NSRange
}

struct WordSelectionContext: Equatable {
    var word: String
    var range: NSRange
    var sentence: String
    var localLemma: String?
    var localPOS: String?
    var localPOSLabel: String?
    var isPhrase: Bool = false
    var wordCount: Int = 1
    var clickedWord: String? = nil
    var clickedWordRange: NSRange? = nil
    
    /// Returns the sentence with the selected word or phrase occurrence wrapped in <<...>> for unambiguous LLM context
    var markedSentence: String {
        let nsSentence = sentence as NSString
        guard range.location != NSNotFound,
              range.location + range.length <= nsSentence.length else {
            return sentence
        }
        let target = nsSentence.substring(with: range)
        return nsSentence.replacingCharacters(in: range, with: "<<\(target)>>")
    }
}

struct WordLookupResult: Codable, Equatable {
    struct MeaningGroup: Codable, Equatable, Identifiable {
        var id: String { "\(pos)-\(posLabel)" }
        var pos: String
        var posLabel: String
        var isContextPOS: Bool
        var senses: [SenseItem]
        
        init(pos: String, posLabel: String, isContextPOS: Bool, senses: [SenseItem]) {
            self.pos = pos
            self.posLabel = posLabel
            self.isContextPOS = isContextPOS
            self.senses = senses
        }
        
        enum CodingKeys: String, CodingKey {
            case pos, posLabel, isContextPOS, senses
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.pos = try container.decodeIfPresent(String.self, forKey: .pos) ?? ""
            self.posLabel = try container.decodeIfPresent(String.self, forKey: .posLabel) ?? ""
            self.isContextPOS = try container.decodeIfPresent(Bool.self, forKey: .isContextPOS) ?? false
            self.senses = try container.decodeIfPresent([SenseItem].self, forKey: .senses) ?? []
        }
    }
    
    struct SenseItem: Codable, Equatable, Identifiable {
        var id: String { "\(meaning)-\(isContextSense)" }
        var meaning: String
        var isContextSense: Bool
        
        init(meaning: String, isContextSense: Bool) {
            self.meaning = meaning
            self.isContextSense = isContextSense
        }
        
        enum CodingKeys: String, CodingKey {
            case meaning, isContextSense
        }
        
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            self.meaning = try container.decodeIfPresent(String.self, forKey: .meaning) ?? ""
            self.isContextSense = try container.decodeIfPresent(Bool.self, forKey: .isContextSense) ?? false
        }
    }
    
    var word: String
    var lemma: String
    var phonetic: String
    var contextPOS: String
    var contextPOSLabel: String
    var contextMeaning: String
    var contextExplanation: String
    var groups: [MeaningGroup]
    var entryType: String? = nil
    
    init(
        word: String,
        lemma: String,
        phonetic: String,
        contextPOS: String,
        contextPOSLabel: String,
        contextMeaning: String,
        contextExplanation: String,
        groups: [MeaningGroup],
        entryType: String? = nil
    ) {
        self.word = word
        self.lemma = lemma
        self.phonetic = phonetic
        self.contextPOS = contextPOS
        self.contextPOSLabel = contextPOSLabel
        self.contextMeaning = contextMeaning
        self.contextExplanation = contextExplanation
        self.groups = groups
        self.entryType = entryType
    }
    
    enum CodingKeys: String, CodingKey {
        case word, lemma, phonetic, contextPOS, contextPOSLabel, contextMeaning, contextExplanation, groups, entryType
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.word = try container.decodeIfPresent(String.self, forKey: .word) ?? ""
        self.lemma = try container.decodeIfPresent(String.self, forKey: .lemma) ?? ""
        self.phonetic = try container.decodeIfPresent(String.self, forKey: .phonetic) ?? ""
        self.contextPOS = try container.decodeIfPresent(String.self, forKey: .contextPOS) ?? ""
        self.contextPOSLabel = try container.decodeIfPresent(String.self, forKey: .contextPOSLabel) ?? ""
        self.contextMeaning = try container.decodeIfPresent(String.self, forKey: .contextMeaning) ?? ""
        self.contextExplanation = try container.decodeIfPresent(String.self, forKey: .contextExplanation) ?? ""
        self.groups = try container.decodeIfPresent([MeaningGroup].self, forKey: .groups) ?? []
        self.entryType = try container.decodeIfPresent(String.self, forKey: .entryType)
    }
}

enum EnglishWordAnalyzer {
    static let maxPhraseWords = 6
    private static let validEnglishWordRegex = try? NSRegularExpression(pattern: "^[A-Za-z]+(?:[-'][A-Za-z]+)*$")
    private static let sentenceSeparatorSet = CharacterSet(charactersIn: ".?!;\n\r")
    
    /// Checks whether a string is a valid single English word
    static func isEnglishWord(_ token: String) -> Bool {
        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        let range = NSRange(location: 0, length: (trimmed as NSString).length)
        return validEnglishWordRegex?.firstMatch(in: trimmed, options: [], range: range) != nil
    }
    
    /// Checks whether the given source text contains an English sentence/phrase (at least 2 English words)
    static func hasEnglishSentenceContext(_ text: String) -> Bool {
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = text
        var englishWordCount = 0
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            let token = String(text[range])
            if isEnglishWord(token) {
                englishWordCount += 1
            }
            return englishWordCount < 2
        }
        return englishWordCount >= 2
    }
    
    private static func tokenizeEnglishWords(in text: String) -> [(word: String, nsRange: NSRange, swiftRange: Range<String.Index>)] {
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = text
        tokenizer.setLanguage(.english)
        var tokens: [(word: String, nsRange: NSRange, swiftRange: Range<String.Index>)] = []
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { tokenSwiftRange, _ in
            let word = String(text[tokenSwiftRange])
            let nsRange = NSRange(tokenSwiftRange, in: text)
            tokens.append((word, nsRange, tokenSwiftRange))
            return true
        }
        return tokens
    }
    
    /// Maps raw phrase strings extracted by the LLM back to non-overlapping NSRanges in sourceText
    static func matchPhrasesInSource(phrases: [String], sourceText: String) -> [DetectedPhrase] {
        let nsSource = sourceText as NSString
        guard nsSource.length > 0, !phrases.isEmpty else { return [] }
        
        let sourceWordCount = tokenizeEnglishWords(in: sourceText).filter { isEnglishWord($0.word) }.count
        guard sourceWordCount >= 2 else { return [] }
        
        let trimSet = CharacterSet.whitespacesAndNewlines
            .union(CharacterSet(charactersIn: "\"'“”‘’`•-*.,;:!?()[]{}"))
        
        var candidates: [DetectedPhrase] = []
        let fullSourceRange = NSRange(location: 0, length: nsSource.length)
        
        for rawPhrase in phrases {
            let cleaned = rawPhrase.trimmingCharacters(in: trimSet)
            guard !cleaned.isEmpty else { continue }
            
            let words = cleaned
                .components(separatedBy: CharacterSet.whitespacesAndNewlines)
                .map { $0.trimmingCharacters(in: trimSet) }
                .filter { !$0.isEmpty }
            
            guard words.count >= 2 && words.count <= maxPhraseWords else { continue }
            guard words.allSatisfy({ isEnglishWord($0) }) else { continue }
            
            // Skip if the phrase spans the entire long sentence
            if sourceWordCount > maxPhraseWords && words.count >= sourceWordCount {
                continue
            }
            
            let escapedWords = words.map { NSRegularExpression.escapedPattern(for: $0) }
            let pattern = "(?<![A-Za-z0-9'])" + escapedWords.joined(separator: "\\s+") + "(?![A-Za-z0-9'])"
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
                continue
            }
            
            let matches = regex.matches(in: sourceText, options: [], range: fullSourceRange)
            for match in matches {
                guard match.range.location != NSNotFound,
                      NSMaxRange(match.range) <= nsSource.length else { continue }
                let matchedText = nsSource.substring(with: match.range)
                candidates.append(DetectedPhrase(text: matchedText, range: match.range))
            }
        }
        
        // Sort by location ascending, then longer match first for deterministic non-overlapping selection
        let sorted = candidates.sorted { a, b in
            if a.range.location != b.range.location {
                return a.range.location < b.range.location
            }
            return a.range.length > b.range.length
        }
        
        var accepted: [DetectedPhrase] = []
        for candidate in sorted {
            let overlaps = accepted.contains { existing in
                NSIntersectionRange(existing.range, candidate.range).length > 0
            }
            if !overlaps {
                accepted.append(candidate)
            }
        }
        return accepted
    }
    
    /// Determines the hover target range (detected phrase preferred over single English word) for a character index
    static func hoveredTarget(at charIndex: Int, in text: String, detectedPhrases: [DetectedPhrase]) -> (range: NSRange, isPhrase: Bool)? {
        let nsText = text as NSString
        guard charIndex >= 0 && charIndex < nsText.length,
              hasEnglishSentenceContext(text) else {
            return nil
        }
        
        for phrase in detectedPhrases {
            if NSLocationInRange(charIndex, phrase.range) {
                return (phrase.range, true)
            }
        }
        
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = text
        tokenizer.setLanguage(.english)
        
        var found: (range: NSRange, isPhrase: Bool)? = nil
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { tokenSwiftRange, _ in
            let tokenNSRange = NSRange(tokenSwiftRange, in: text)
            if NSLocationInRange(charIndex, tokenNSRange) {
                let word = String(text[tokenSwiftRange])
                if isEnglishWord(word) {
                    found = (tokenNSRange, false)
                }
                return false
            }
            return true
        }
        return found
    }
    
    /// Extracts a single English word or multi-word phrase (1...maxPhraseWords) with optional snapping to detected phrases
    static func extractSelection(
        in text: String,
        selectedRange: NSRange,
        allowZeroLengthAtCursor: Bool = false,
        detectedPhrases: [DetectedPhrase] = [],
        preferDetectedPhrase: Bool = false
    ) -> WordSelectionContext? {
        let nsText = text as NSString
        guard nsText.length > 0,
              selectedRange.location != NSNotFound,
              selectedRange.location + selectedRange.length <= nsText.length else {
            return nil
        }
        
        if !allowZeroLengthAtCursor && selectedRange.length == 0 {
            return nil
        }
        
        // Require at least 2 English words in the source text so we only trigger on words/phrases inside a sentence
        guard hasEnglishSentenceContext(text) else {
            return nil
        }
        
        let allTokens = tokenizeEnglishWords(in: text)
        var matchedTokens: [(word: String, nsRange: NSRange, swiftRange: Range<String.Index>)] = []
        
        for token in allTokens {
            let intersects: Bool
            if selectedRange.length == 0 {
                intersects = NSLocationInRange(selectedRange.location, token.nsRange)
                    || (selectedRange.location == NSMaxRange(token.nsRange))
            } else {
                intersects = NSIntersectionRange(selectedRange, token.nsRange).length > 0
            }
            if intersects {
                matchedTokens.append(token)
            }
        }
        
        guard !matchedTokens.isEmpty else { return nil }
        
        // Snap single-word double-click/Option-click to containing detected phrase when enabled
        if preferDetectedPhrase && matchedTokens.count == 1, let single = matchedTokens.first, isEnglishWord(single.word) {
            if let phrase = detectedPhrases.first(where: { NSIntersectionRange($0.range, single.nsRange).length > 0 }),
               NSMaxRange(phrase.range) <= nsText.length {
                let phraseText = nsText.substring(with: phrase.range)
                let phraseWordCount = tokenizeEnglishWords(in: phraseText).filter { isEnglishWord($0.word) }.count
                return WordSelectionContext(
                    word: phraseText,
                    range: phrase.range,
                    sentence: text,
                    localLemma: nil,
                    localPOS: "phr.",
                    localPOSLabel: L10n.isChinese ? "短语/词组" : "Phrase",
                    isPhrase: true,
                    wordCount: max(2, phraseWordCount),
                    clickedWord: single.word,
                    clickedWordRange: single.nsRange
                )
            }
        }
        
        guard matchedTokens.count >= 1 && matchedTokens.count <= maxPhraseWords,
              matchedTokens.allSatisfy({ isEnglishWord($0.word) }) else {
            return nil
        }
        
        // Multi-word phrase selection
        if matchedTokens.count >= 2,
           let first = matchedTokens.first,
           let last = matchedTokens.last {
            let combinedRange = NSRange(location: first.nsRange.location, length: NSMaxRange(last.nsRange) - first.nsRange.location)
            guard NSMaxRange(combinedRange) <= nsText.length else { return nil }
            let betweenText = nsText.substring(with: combinedRange)
            if betweenText.rangeOfCharacter(from: sentenceSeparatorSet) != nil {
                return nil
            }
            return WordSelectionContext(
                word: betweenText,
                range: combinedRange,
                sentence: text,
                localLemma: nil,
                localPOS: "phr.",
                localPOSLabel: L10n.isChinese ? "短语/词组" : "Phrase",
                isPhrase: true,
                wordCount: matchedTokens.count
            )
        }
        
        // Single-word selection with instant local NLP POS tagging and lemmatization
        guard let target = matchedTokens.first else { return nil }
        let tagger = NLTagger(tagSchemes: [.lexicalClass, .lemma])
        tagger.string = text
        tagger.setLanguage(.english, range: text.startIndex..<text.endIndex)
        
        let (posTag, _) = tagger.tag(at: target.swiftRange.lowerBound, unit: .word, scheme: .lexicalClass)
        let (lemmaTag, _) = tagger.tag(at: target.swiftRange.lowerBound, unit: .word, scheme: .lemma)
        
        let mappedPOS = mapNLTagToPOS(posTag)
        let localLemma = lemmaTag?.rawValue.lowercased()
        
        return WordSelectionContext(
            word: target.word,
            range: target.nsRange,
            sentence: text,
            localLemma: localLemma,
            localPOS: mappedPOS?.pos,
            localPOSLabel: mappedPOS?.label,
            isPhrase: false,
            wordCount: 1
        )
    }
    
    /// Extracts a single English word token and its local NLP POS/lemma from a selection range or click index
    static func extractWordSelection(in text: String, selectedRange: NSRange, allowZeroLengthAtCursor: Bool = false) -> WordSelectionContext? {
        guard let ctx = extractSelection(
            in: text,
            selectedRange: selectedRange,
            allowZeroLengthAtCursor: allowZeroLengthAtCursor,
            detectedPhrases: [],
            preferDetectedPhrase: false
        ), !ctx.isPhrase else {
            return nil
        }
        return ctx
    }
    
    private static func mapNLTagToPOS(_ tag: NLTag?) -> (pos: String, label: String)? {
        guard let tag = tag else { return nil }
        switch tag {
        case .noun:
            return ("n.", L10n.isChinese ? "名词" : "Noun")
        case .verb:
            return ("v.", L10n.isChinese ? "动词" : "Verb")
        case .adjective:
            return ("adj.", L10n.isChinese ? "形容词" : "Adjective")
        case .adverb:
            return ("adv.", L10n.isChinese ? "副词" : "Adverb")
        case .preposition:
            return ("prep.", L10n.isChinese ? "介词" : "Preposition")
        case .conjunction:
            return ("conj.", L10n.isChinese ? "连词" : "Conjunction")
        case .pronoun:
            return ("pron.", L10n.isChinese ? "代词" : "Pronoun")
        case .determiner:
            return ("det.", L10n.isChinese ? "限定词" : "Determiner")
        case .interjection:
            return ("interj.", L10n.isChinese ? "感叹词" : "Interjection")
        default:
            return nil
        }
    }
}

extension Notification.Name {
    static let updateSourceTextNotification = Notification.Name("updateSourceTextNotification")
    static let focusAndSelectSourceTextNotification = Notification.Name("focusAndSelectSourceTextNotification")
    static let openSettingsNotification = Notification.Name("openSettingsNotification")
    static let providerDidChangeNotification = Notification.Name("providerDidChangeNotification")
}
