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
            completion(.failure(NSError(domain: "LLMService", code: 400, userInfo: [NSLocalizedDescriptionKey: "无效的 Base URL"])))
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
                    completion(.failure(NSError(domain: "LLMService", code: 400, userInfo: [NSLocalizedDescriptionKey: "无法解析模型列表，请确认 API Key 和 Base URL"])))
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
