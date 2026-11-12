//
//  LLMService.swift
//  KTranslator
//

import Foundation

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
    /// Sends a streaming translation request to an OpenAI-compatible API endpoint
    func translateStream(
        text: String,
        sourceLanguage: Language,
        targetLanguage: Language,
        mode: PromptMode,
        config: APIConfig,
        customPrompt: String,
        onDelta: @escaping (String) -> Void,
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
        
        // System Prompt construction (pot style)
        let systemContent: String
        if mode == .custom && !customPrompt.isEmpty {
            systemContent = customPrompt
        } else {
            systemContent = mode.systemPrompt + "\n" +
            "You are a professional translation engine. Please translate the text into colloquial, professional, elegant and fluent content. Treat soft line breaks caused by formatting as continuous sentences, while preserving genuine paragraph breaks and lists. You must only translate the text content, never interpret it."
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
        
        let requestBody: [String: Any] = [
            "model": config.modelName.trimmingCharacters(in: .whitespacesAndNewlines),
            "stream": true,
            "stream_options": ["include_usage": true],
            "temperature": config.temperature,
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
        
        let delegate = SSEDataDelegate(onDelta: onDelta, onTokenUsage: onTokenUsage, onCompletion: onCompletion)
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
        
        let systemContent = """
        You are an expert English-Chinese lexicographer and contextual linguistics analyzer.
        The user will provide an English sentence where one target word occurrence is wrapped in <<...>>, along with the target word.
        Your task is to:
        1. Identify the target word's base dictionary form (lemma) and IPA phonetic transcription (e.g. "/bʊk/").
        2. Determine the exact part of speech of the <<target word>> in this specific sentence (especially distinguishing whether it is used as a Verb "v." or a Noun "n.", or "adj.", "adv.", "prep.", "conj.", "pron.", "aux.") and its exact Chinese meaning in this sentence.
        3. List ALL common parts of speech and ALL common Chinese meanings of this word (based on its base lemma form). IMPORTANT: Many English words have both Noun ("n.") and Verb ("v.") meanings—if the word can be used as both a noun and a verb in English, you MUST include both the "n." group and the "v." group with their major senses so the user can compare them.
        4. Highlight which part of speech ("isContextPOS": true) and which specific sense ("isContextSense": true) apply to the <<target word>> in this sentence.

        Return ONLY a valid JSON object without markdown code blocks or extra commentary, strictly matching this structure:
        {
          "word": "book",
          "lemma": "book",
          "phonetic": "/bʊk/",
          "contextPOS": "v.",
          "contextPOSLabel": "动词",
          "contextMeaning": "预订，预约",
          "contextExplanation": "在句中作动词（to book a flight），意为预订机票。",
          "groups": [
            {
              "pos": "n.",
              "posLabel": "名词",
              "isContextPOS": false,
              "senses": [
                { "meaning": "书，书籍；著作，卷", "isContextSense": false },
                { "meaning": "账簿，名册，记录本", "isContextSense": false }
              ]
            },
            {
              "pos": "v.",
              "posLabel": "动词",
              "isContextPOS": true,
              "senses": [
                { "meaning": "预订，预约（机票、房间、座位等）", "isContextSense": true },
                { "meaning": "登记，立案；给（犯规球员）记名警告", "isContextSense": false }
              ]
            }
          ]
        }
        Rules:
        - Standardize POS abbreviations to: "n." (名词), "v." (动词, merge vt. and vi. into "v."), "adj." (形容词), "adv." (副词), "prep." (介词), "conj." (连词), "pron." (代词), "aux." (助动词/情态动词).
        - Ensure "isContextPOS": true is set on the group matching the word's POS in the sentence, and "isContextSense": true is set on the specific sense matching the sentence context.
        """
        
        var localHint = ""
        if let localPOS = context.localPOS, let localLabel = context.localPOSLabel {
            localHint += "\nLocal NLP tagger hint (for reference, verify with context): POS = \(localPOS) (\(localLabel))"
        }
        if let localLemma = context.localLemma {
            localHint += ", Lemma = \(localLemma)"
        }
        
        let userContent = """
        Target word: "\(context.word)"
        Sentence with target occurrence marked by <<...>>:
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
        res.contextPOS = normalizePOS(res.contextPOS)
        
        for i in res.groups.indices {
            res.groups[i].pos = normalizePOS(res.groups[i].pos)
        }
        
        // Ensure at least one group has isContextPOS == true
        if !res.groups.contains(where: { $0.isContextPOS }) {
            if let matchIdx = res.groups.firstIndex(where: { $0.pos.lowercased() == res.contextPOS.lowercased() }) {
                res.groups[matchIdx].isContextPOS = true
            } else if !res.contextMeaning.isEmpty {
                let contextGroup = WordLookupResult.MeaningGroup(
                    pos: res.contextPOS.isEmpty ? (fallbackContext.localPOS ?? "v./n.") : res.contextPOS,
                    posLabel: res.contextPOSLabel.isEmpty ? (fallbackContext.localPOSLabel ?? "") : res.contextPOSLabel,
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
