//
//  LLMService.swift
//  KTranslator
//

import Foundation

/// Incrementally filters out a trailing `<<<PHRASES>>>...` metadata section from streamed LLM translations.
struct PhraseStreamFilter {
    static let marker = "<<<PHRASES>>>"
    
    private var pendingBuffer: String = ""
    private var inPhraseSection: Bool = false
    private var rawPhraseSection: String = ""
    private(set) var emittedTranslation: String = ""
    
    mutating func consume(_ delta: String) -> String {
        guard !delta.isEmpty else { return "" }
        
        if inPhraseSection {
            rawPhraseSection += delta
            return ""
        }
        
        pendingBuffer += delta
        
        if let markerRange = pendingBuffer.range(of: Self.marker) {
            var prefix = String(pendingBuffer[..<markerRange.lowerBound])
            let remainder = String(pendingBuffer[markerRange.upperBound...])
            
            // Trim trailing newlines/spaces right before the marker only if we already have translation content
            if !emittedTranslation.isEmpty || !prefix.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                while let last = prefix.last, last == "\n" || last == "\r" || last == " " || last == "\t" {
                    prefix.removeLast()
                }
            }
            
            pendingBuffer = ""
            inPhraseSection = true
            rawPhraseSection = remainder
            emittedTranslation += prefix
            return prefix
        }
        
        // Hold back any trailing substring that could be the beginning of optional whitespace/newlines + marker
        let holdbackStart = Self.computeHoldbackStartIndex(in: pendingBuffer)
        let safePrefix = String(pendingBuffer[..<holdbackStart])
        pendingBuffer = String(pendingBuffer[holdbackStart...])
        emittedTranslation += safePrefix
        return safePrefix
    }
    
    mutating func finish() -> (remainingTranslation: String, phrases: [String]) {
        if !inPhraseSection {
            let remaining = pendingBuffer
            pendingBuffer = ""
            emittedTranslation += remaining
            return (remaining, [])
        }
        
        let parsed = Self.parsePhrases(from: rawPhraseSection)
        rawPhraseSection = ""
        return ("", parsed)
    }
    
    private static func computeHoldbackStartIndex(in buffer: String) -> String.Index {
        let markerChars = Array(marker)
        var earliestHoldback = buffer.endIndex
        
        // 1. Check if buffer ends with a non-empty prefix of `marker`, optionally preceded by whitespace/newlines
        var idx = buffer.startIndex
        while idx < buffer.endIndex {
            let suffix = buffer[idx...]
            if isPotentialDelimiterPrefix(suffix, markerChars: markerChars) {
                earliestHoldback = idx
                break
            }
            idx = buffer.index(after: idx)
        }
        
        return earliestHoldback
    }
    
    private static func isPotentialDelimiterPrefix(_ substring: Substring, markerChars: [Character]) -> Bool {
        // Must start with newline/space/tab or '<'
        var cursor = substring.startIndex
        var sawNewlineOrWhitespace = false
        while cursor < substring.endIndex {
            let ch = substring[cursor]
            if ch == "\n" || ch == "\r" || ch == " " || ch == "\t" {
                sawNewlineOrWhitespace = true
                cursor = substring.index(after: cursor)
            } else {
                break
            }
        }
        
        // If only trailing newlines/whitespace remain, hold them back in case `<<<PHRASES>>>` follows next
        if cursor == substring.endIndex {
            return sawNewlineOrWhitespace
        }
        
        // Otherwise, the non-whitespace remainder must be a prefix of `<<<PHRASES>>>`
        let remaining = substring[cursor...]
        guard remaining.count < markerChars.count else { return false }
        for (offset, ch) in remaining.enumerated() {
            if ch != markerChars[offset] {
                return false
            }
        }
        return true
    }
    
    static func parsePhrases(from raw: String) -> [String] {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        cleaned = cleaned.replacingOccurrences(of: "```", with: "")
        
        let trimSet = CharacterSet.whitespacesAndNewlines
            .union(CharacterSet(charactersIn: "\"'“”‘’`•-*"))
        
        var seen = Set<String>()
        var result: [String] = []
        
        let parts = cleaned.components(separatedBy: CharacterSet(charactersIn: "|\n\r"))
        for part in parts {
            let item = part.trimmingCharacters(in: trimSet)
            guard !item.isEmpty else { continue }
            let lower = item.lowercased()
            if lower == "none" || lower == "n/a" || lower == "无" { continue }
            if seen.insert(lower).inserted {
                result.append(item)
            }
        }
        return result
    }
}

class LLMService {
    static let shared = LLMService()
    
    private init() {}
    
    /// Constructs the target completion URL from a base URL string cleanly
    func buildEndpointURL(baseURLString: String) -> URL? {
        var str = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        if str.isEmpty { return nil }
        
        if !str.hasPrefix("http://") && !str.hasPrefix("https://") {
            str = "https://" + str
        }
        
        while str.hasSuffix("/") {
            str.removeLast()
        }
        
        if str.hasSuffix("/chat/completions") {
            return URL(string: str)
        } else if str.hasSuffix("/v1") {
            return URL(string: str + "/chat/completions")
        } else {
            return URL(string: str + "/chat/completions")
        }
    }
    
    /// Constructs the models list URL from a base URL string cleanly
    func buildModelsEndpointURL(baseURLString: String) -> URL? {
        var str = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        if str.isEmpty { return nil }
        
        if !str.hasPrefix("http://") && !str.hasPrefix("https://") {
            str = "https://" + str
        }
        
        while str.hasSuffix("/") {
            str.removeLast()
        }
        
        if str.hasSuffix("/chat/completions") {
            str = String(str.dropLast("/chat/completions".count))
        }
        
        if str.hasSuffix("/models") {
            return URL(string: str)
        } else if str.hasSuffix("/v1") {
            return URL(string: str + "/models")
        } else {
            return URL(string: str + "/v1/models")
        }
    }
    
    /// Fetches available model IDs from an OpenAI-compatible /models endpoint
    func fetchModels(baseURLString: String, apiKey: String, completion: @escaping (Result<[String], Error>) -> Void) {
        guard let url = buildModelsEndpointURL(baseURLString: baseURLString) else {
            completion(.failure(NSError(domain: "LLMService", code: 400, userInfo: [NSLocalizedDescriptionKey: L10n.invalidBaseURL])))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 10
        
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedKey.isEmpty {
            request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
        }
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                DispatchQueue.main.async { completion(.failure(error)) }
                return
            }
            
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let dataArray = json["data"] as? [[String: Any]] else {
                DispatchQueue.main.async {
                    completion(.failure(NSError(domain: "LLMService", code: 400, userInfo: [NSLocalizedDescriptionKey: L10n.parseModelsError])))
                }
                return
            }
            
            let modelIDs = dataArray.compactMap { $0["id"] as? String }.sorted()
            DispatchQueue.main.async {
                completion(.success(modelIDs))
            }
        }.resume()
    }
    
    /// Sends a streaming translation request to an OpenAI-compatible API endpoint
    func translateStream(
        text: String,
        sourceLanguage: Language,
        targetLanguage: Language,
        mode: PromptMode,
        translationStyle: TranslationStyle = .balanced,
        config: APIConfig,
        customPrompt: String,
        extractEnglishPhrases: Bool = false,
        onDelta: @escaping (String) -> Void,
        onPhrasesExtracted: (([String]) -> Void)? = nil,
        onTokenUsage: ((TokenUsage) -> Void)? = nil,
        onCompletion: @escaping (Result<(fullText: String, usage: TokenUsage?), Error>) -> Void
    ) -> URLSessionDataTask? {
        
        guard let url = buildEndpointURL(baseURLString: config.baseURL) else {
            onCompletion(.failure(NSError(domain: "LLMService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid Base URL: '\(config.baseURL)'"])))
            return nil
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30
        
        let trimmedKey = config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedKey.isEmpty {
            request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
        }
        
        // System Prompt construction
        var systemContent: String
        if mode == .custom && !customPrompt.isEmpty {
            systemContent = customPrompt
        } else if mode == .translate {
            systemContent = translationStyle.systemPrompt
        } else {
            systemContent = mode.systemPrompt
        }
        
        let shouldExtractPhrases = extractEnglishPhrases && mode == .translate
        if shouldExtractPhrases {
            systemContent += "\n\nAfter the translation, output a new line `\(PhraseStreamFilter.marker)` followed by 1-6 notable multi-word English phrases, phrasal verbs, or collocations verbatim from the source text, separated by `|` (e.g. `pick up|instant access|going on`). If none, output only `\(PhraseStreamFilter.marker)`."
        }
        
        // User Prompt construction
        let userContent: String
        if sourceLanguage != .auto {
            userContent = """
            Translate from \(sourceLanguage.displayName) into \(targetLanguage.displayName):
            \"\"\"
            \(text)
            \"\"\"
            """
        } else {
            userContent = """
            Translate into \(targetLanguage.displayName):
            \"\"\"
            \(text)
            \"\"\"
            """
        }
        
        let effectiveTemperature = (mode == .translate && translationStyle == .literal)
            ? min(config.temperature, 0.2)
            : config.temperature
        
        let requestBody: [String: Any] = [
            "model": config.modelName.trimmingCharacters(in: .whitespacesAndNewlines),
            "stream": true,
            "stream_options": ["include_usage": true],
            "temperature": effectiveTemperature,
            "messages": [
                ["role": "system", "content": systemContent],
                ["role": "user", "content": userContent]
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            onCompletion(.failure(error))
            return nil
        }
        
        let delegate: SSEDataDelegate
        if shouldExtractPhrases {
            var filter = PhraseStreamFilter()
            delegate = SSEDataDelegate(
                onDelta: { rawDelta in
                    let cleanChunk = filter.consume(rawDelta)
                    if !cleanChunk.isEmpty {
                        onDelta(cleanChunk)
                    }
                },
                onTokenUsage: onTokenUsage,
                onCompletion: { result in
                    switch result {
                    case .success(let payload):
                        let finished = filter.finish()
                        if !finished.remainingTranslation.isEmpty {
                            onDelta(finished.remainingTranslation)
                        }
                        if !finished.phrases.isEmpty {
                            onPhrasesExtracted?(finished.phrases)
                        }
                        onCompletion(.success((fullText: filter.emittedTranslation, usage: payload.usage)))
                    case .failure(let error):
                        onCompletion(.failure(error))
                    }
                }
            )
        } else {
            delegate = SSEDataDelegate(onDelta: onDelta, onTokenUsage: onTokenUsage, onCompletion: onCompletion)
        }
        let session = URLSession(configuration: .default, delegate: delegate, delegateQueue: .main)
        let task = session.dataTask(with: request)
        delegate.task = task
        task.resume()
        
        return task
    }
    
    /// Contextual English word lookup: retrieves all POS & meanings of the selected word and highlights its exact POS (especially Verb vs Noun) and sense in the given sentence.
    func lookupWordInContext(
        context: WordSelectionContext,
        config: APIConfig,
        onCompletion: @escaping (Result<(result: WordLookupResult, usage: TokenUsage?), Error>) -> Void
    ) -> URLSessionDataTask? {
        guard let url = buildEndpointURL(baseURLString: config.baseURL) else {
            onCompletion(.failure(NSError(domain: "LLMService", code: 400, userInfo: [NSLocalizedDescriptionKey: "Invalid Base URL: '\(config.baseURL)'"])))
            return nil
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 25
        
        let trimmedKey = config.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedKey.isEmpty {
            request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
        }
        
        let systemContent: String
        if context.isPhrase {
            systemContent = """
            English-Chinese contextual phrase analyzer. Analyze the English phrase wrapped in <<...>>.
            Return ONLY valid JSON (no markdown fences):
            {"word":"","lemma":"","phonetic":"","entryType":"phrase","contextPOS":"","contextPOSLabel":"","contextMeaning":"","contextExplanation":"","groups":[{"pos":"","posLabel":"","isContextPOS":true,"senses":[{"meaning":"","isContextSense":true}]}]}
            Rules:
            - "lemma": base phrase form (e.g. "go on" for "going on"). "phonetic": "".
            - "contextPOS": one of "v. phr." (动词短语), "n. phr." (名词词组), "adj. phr." (形容词短语), "prep. phr." (介词短语), "idiom" (习语/固定搭配), "phr." (短语).
            - "contextMeaning": concise exact Chinese meaning in this sentence.
            - "contextExplanation": brief 1-sentence Chinese contextual usage note (literal vs figurative if helpful).
            - "groups": common meanings of this phrase grouped by type; mark the active group "isContextPOS":true and active sense "isContextSense":true.
            """
        } else {
            systemContent = """
            English-Chinese lexicographer. Analyze the single English word wrapped in <<...>> in context.
            Return ONLY valid JSON (no markdown fences):
            {"word":"","lemma":"","phonetic":"","entryType":"word","contextPOS":"","contextPOSLabel":"","contextMeaning":"","contextExplanation":"","groups":[{"pos":"","posLabel":"","isContextPOS":true,"senses":[{"meaning":"","isContextSense":true}]}]}
            Rules:
            - "lemma": base form; "phonetic": IPA e.g. "/bʊk/".
            - Standard POS: "n." (名词), "v." (动词, merge vt./vi.), "adj." (形容词), "adv." (副词), "prep." (介词), "conj." (连词), "pron." (代词), "aux." (助动词).
            - Include ALL common POS groups (especially both "n." and "v." if the word has both) with concise Chinese senses.
            - Mark the exact sentence POS "isContextPOS":true and exact sense "isContextSense":true.
            - "contextExplanation": brief 1-sentence Chinese note explaining its role in this sentence.
            """
        }
        
        var localHint = ""
        if !context.isPhrase {
            if let localPOS = context.localPOS, let localLabel = context.localPOSLabel {
                localHint += "\nNLP hint: POS=\(localPOS)(\(localLabel))"
            }
            if let localLemma = context.localLemma {
                localHint += ", lemma=\(localLemma)"
            }
        }
        
        let targetLabel = context.isPhrase ? "Target phrase" : "Target word"
        let userContent = """
        \(targetLabel): "\(context.word)"
        Sentence:
        \"\"\"
        \(context.markedSentence)
        \"\"\"\(localHint)
        """
        
        let requestBody: [String: Any] = [
            "model": config.modelName.trimmingCharacters(in: .whitespacesAndNewlines),
            "stream": true,
            "stream_options": ["include_usage": true],
            "temperature": min(config.temperature, 0.2),
            "messages": [
                ["role": "system", "content": systemContent],
                ["role": "user", "content": userContent]
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            onCompletion(.failure(error))
            return nil
        }
        
        let delegate = SSEDataDelegate(
            onDelta: { _ in },
            onTokenUsage: nil,
            onCompletion: { [weak self] result in
                switch result {
                case .success(let payload):
                    guard let self = self else { return }
                    do {
                        let parsed = try self.parseWordLookupJSON(from: payload.fullText, fallbackContext: context)
                        onCompletion(.success((parsed, payload.usage)))
                    } catch {
                        onCompletion(.failure(error))
                    }
                case .failure(let error):
                    onCompletion(.failure(error))
                }
            }
        )
        let session = URLSession(configuration: .default, delegate: delegate, delegateQueue: .main)
        let task = session.dataTask(with: request)
        delegate.task = task
        task.resume()
        
        return task
    }
    
    private func parseWordLookupJSON(from rawText: String, fallbackContext: WordSelectionContext) throws -> WordLookupResult {
        var cleaned = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Extract outermost JSON object {...} if wrapped in markdown fences or extra text
        if let firstBrace = cleaned.firstIndex(of: "{"),
           let lastBrace = cleaned.lastIndex(of: "}") {
            cleaned = String(cleaned[firstBrace...lastBrace])
        }
        
        guard let data = cleaned.data(using: .utf8) else {
            throw NSError(domain: "LLMService", code: 422, userInfo: [NSLocalizedDescriptionKey: "Invalid UTF-8 response"])
        }
        
        var decoded = try JSONDecoder().decode(WordLookupResult.self, from: data)
        decoded = normalizeWordLookupResult(decoded, fallbackContext: fallbackContext)
        return decoded
    }
    
    private func normalizePOS(_ pos: String) -> String {
        let lower = pos.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if lower == "v. phr." || lower == "v.phr." || lower == "vp" || lower == "phrasal verb" {
            return "v. phr."
        }
        if lower == "n. phr." || lower == "n.phr." || lower == "np" || lower == "noun phrase" {
            return "n. phr."
        }
        if lower == "adj. phr." || lower == "adj.phr." || lower == "adjective phrase" {
            return "adj. phr."
        }
        if lower == "prep. phr." || lower == "prep.phr." || lower == "prepositional phrase" {
            return "prep. phr."
        }
        if lower == "idiom" || lower == "idiom." {
            return "idiom"
        }
        if lower == "phr." || lower == "phr" || lower == "phrase" {
            return "phr."
        }
        if lower == "vt." || lower == "vi." || lower == "v" || lower == "verb" || lower == "vt" || lower == "vi" {
            return "v."
        }
        if lower == "n" || lower == "noun" {
            return "n."
        }
        if lower == "adj" || lower == "adjective" || lower == "a." {
            return "adj."
        }
        if lower == "adv" || lower == "adverb" || lower == "ad." {
            return "adv."
        }
        return pos.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func normalizeWordLookupResult(_ input: WordLookupResult, fallbackContext: WordSelectionContext) -> WordLookupResult {
        var res = input
        if res.word.isEmpty {
            res.word = fallbackContext.word
        }
        if res.lemma.isEmpty {
            res.lemma = fallbackContext.localLemma ?? fallbackContext.word.lowercased()
        }
        if res.entryType == nil || res.entryType?.isEmpty == true {
            res.entryType = fallbackContext.isPhrase ? "phrase" : "word"
        }
        res.contextPOS = normalizePOS(res.contextPOS)
        if res.contextPOS.isEmpty && fallbackContext.isPhrase {
            res.contextPOS = "phr."
        }
        if res.contextPOSLabel.isEmpty && fallbackContext.isPhrase {
            res.contextPOSLabel = L10n.isChinese ? "短语" : "Phrase"
        }
        
        for i in res.groups.indices {
            res.groups[i].pos = normalizePOS(res.groups[i].pos)
        }
        
        // Ensure at least one group has isContextPOS == true
        if !res.groups.contains(where: { $0.isContextPOS }) {
            if let matchIdx = res.groups.firstIndex(where: { $0.pos.lowercased() == res.contextPOS.lowercased() }) {
                res.groups[matchIdx].isContextPOS = true
            } else if !res.contextMeaning.isEmpty {
                let defaultPOS = fallbackContext.isPhrase ? "phr." : (fallbackContext.localPOS ?? "v./n.")
                let defaultLabel = fallbackContext.isPhrase ? (L10n.isChinese ? "短语" : "Phrase") : (fallbackContext.localPOSLabel ?? "")
                let contextGroup = WordLookupResult.MeaningGroup(
                    pos: res.contextPOS.isEmpty ? defaultPOS : res.contextPOS,
                    posLabel: res.contextPOSLabel.isEmpty ? defaultLabel : res.contextPOSLabel,
                    isContextPOS: true,
                    senses: [WordLookupResult.SenseItem(meaning: res.contextMeaning, isContextSense: true)]
                )
                res.groups.insert(contextGroup, at: 0)
            }
        }
        
        // Inside the active context POS group, ensure at least one sense has isContextSense == true
        if let activeIdx = res.groups.firstIndex(where: { $0.isContextPOS }) {
            if !res.groups[activeIdx].senses.contains(where: { $0.isContextSense }) {
                if !res.contextMeaning.isEmpty,
                   let matchSenseIdx = res.groups[activeIdx].senses.firstIndex(where: {
                       $0.meaning.contains(res.contextMeaning) || res.contextMeaning.contains($0.meaning)
                   }) {
                    res.groups[activeIdx].senses[matchSenseIdx].isContextSense = true
                } else if !res.contextMeaning.isEmpty {
                    res.groups[activeIdx].senses.insert(
                        WordLookupResult.SenseItem(meaning: res.contextMeaning, isContextSense: true),
                        at: 0
                    )
                } else if !res.groups[activeIdx].senses.isEmpty {
                    res.groups[activeIdx].senses[0].isContextSense = true
                }
            }
        }
        
        return res
    }
}

// MARK: - SSE Stream Delegate
private class SSEDataDelegate: NSObject, URLSessionDataDelegate {
    let onDelta: (String) -> Void
    let onTokenUsage: ((TokenUsage) -> Void)?
    let onCompletion: (Result<(fullText: String, usage: TokenUsage?), Error>) -> Void
    
    weak var task: URLSessionDataTask?
    private var fullText: String = ""
    private var buffer: String = ""
    private var httpStatusCode: Int = 200
    private var errorBodyData: Data = Data()
    private var serverTokenUsage: TokenUsage?
    private var isCompleted: Bool = false
    
    init(
        onDelta: @escaping (String) -> Void,
        onTokenUsage: ((TokenUsage) -> Void)?,
        onCompletion: @escaping (Result<(fullText: String, usage: TokenUsage?), Error>) -> Void
    ) {
        self.onDelta = onDelta
        self.onTokenUsage = onTokenUsage
        self.onCompletion = onCompletion
    }
    
    private func extractInt(_ val: Any?) -> Int? {
        if let i = val as? Int { return i }
        if let d = val as? Double { return Int(d) }
        if let n = val as? NSNumber { return n.intValue }
        if let s = val as? String, let i = Int(s) { return i }
        return nil
    }
    
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse, completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        if let httpResponse = response as? HTTPURLResponse {
            httpStatusCode = httpResponse.statusCode
        }
        completionHandler(.allow)
    }
    
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        if httpStatusCode != 200 {
            errorBodyData.append(data)
            return
        }
        
        guard let chunk = String(data: data, encoding: .utf8) else { return }
        buffer += chunk
        
        let lines = buffer.components(separatedBy: "\n")
        buffer = lines.last ?? ""
        
        for line in lines.dropLast() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("data:") {
                let jsonString = trimmed.dropFirst(5).trimmingCharacters(in: .whitespaces)
                if jsonString == "[DONE]" {
                    if !isCompleted {
                        isCompleted = true
                        let usage = serverTokenUsage
                        let text = fullText
                        DispatchQueue.main.async {
                            self.onCompletion(.success((text, usage)))
                        }
                    }
                    return
                }
                
                if let jsonData = jsonString.data(using: .utf8),
                   let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] {
                    
                    if let usageDict = json["usage"] as? [String: Any] {
                        let p = extractInt(usageDict["prompt_tokens"]) ?? extractInt(usageDict["promptTokens"]) ?? 0
                        let c = extractInt(usageDict["completion_tokens"]) ?? extractInt(usageDict["completionTokens"]) ?? 0
                        if p > 0 || c > 0 {
                            let usage = TokenUsage(promptTokens: p, completionTokens: c)
                            self.serverTokenUsage = usage
                            DispatchQueue.main.async {
                                self.onTokenUsage?(usage)
                            }
                        }
                    }
                    
                    if let choices = json["choices"] as? [[String: Any]],
                       let firstChoice = choices.first,
                       let delta = firstChoice["delta"] as? [String: Any],
                       let content = delta["content"] as? String {
                        fullText += content
                        DispatchQueue.main.async {
                            self.onDelta(content)
                        }
                    }
                }
            }
        }
    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if httpStatusCode != 200 {
            var detail = "HTTP \(httpStatusCode)"
            if !errorBodyData.isEmpty,
               let errorJson = try? JSONSerialization.jsonObject(with: errorBodyData) as? [String: Any] {
                if let errorObj = errorJson["error"] as? [String: Any], let msg = errorObj["message"] as? String {
                    detail += ": \(msg)"
                } else if let msg = errorJson["message"] as? String {
                    detail += ": \(msg)"
                }
            } else if let str = String(data: errorBodyData, encoding: .utf8), !str.isEmpty {
                detail += ": \(str)"
            }
            if !isCompleted {
                isCompleted = true
                DispatchQueue.main.async {
                    self.onCompletion(.failure(NSError(domain: "LLMService", code: self.httpStatusCode, userInfo: [NSLocalizedDescriptionKey: detail])))
                }
            }
            return
        }
        
        if let error = error {
            if !isCompleted {
                isCompleted = true
                DispatchQueue.main.async {
                    self.onCompletion(.failure(error))
                }
            }
        } else if !isCompleted {
            isCompleted = true
            let usage = self.serverTokenUsage
            let text = self.fullText
            DispatchQueue.main.async {
                self.onCompletion(.success((text, usage)))
            }
        }
    }
}
