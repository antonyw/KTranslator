//
//  LLMProviderManager.swift
//  KTranslator
//

import SwiftUI
import Combine

public struct LLMProviderPreset: Identifiable, Equatable {
    public let id: String
    public let nameZh: String
    public let nameEn: String
    public let shortNameZh: String
    public let shortNameEn: String
    public let defaultBaseURL: String
    public let defaultModel: String
    
    public var displayName: String {
        LanguageManager.shared.isChinese ? nameZh : nameEn
    }
    
    public var shortDisplayName: String {
        LanguageManager.shared.isChinese ? shortNameZh : shortNameEn
    }
    
    /// Cleans and formats long or complex model IDs into concise, human-friendly names
    public static func formatCleanModelName(_ rawModel: String) -> String {
        var model = rawModel.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !model.isEmpty else { return "" }
        
        // 1. If it contains repository/org slash (e.g. "deepseek-ai/DeepSeek-V3", "openai/gpt-4o"), extract model part
        if let lastSlashIndex = model.lastIndex(of: "/") {
            let afterSlash = String(model[model.index(after: lastSlashIndex)...])
            if !afterSlash.isEmpty {
                model = afterSlash
            }
        }
        
        // 2. Remove date suffixes (e.g. -20241022, -20250219, -2024-08-06, -2024-05-13)
        let datePattern = #"-(20\d{2})[-_]?(0[1-9]|1[0-2])[-_]?(0[1-9]|[12]\d|3[01])$"#
        if let regex = try? NSRegularExpression(pattern: datePattern) {
            let range = NSRange(model.startIndex..., in: model)
            model = regex.stringByReplacingMatches(in: model, options: [], range: range, withTemplate: "")
        }
        
        // 3. Remove -latest or :latest suffix if present
        if model.hasSuffix("-latest") {
            model = String(model.dropLast("-latest".count))
        } else if model.hasSuffix(":latest") {
            model = String(model.dropLast(":latest".count))
        }
        
        // 4. Max length protection for menu display
        if model.count > 22 {
            model = String(model.prefix(20)) + "…"
        }
        
        return model
    }
    
    public static let allPresets: [LLMProviderPreset] = [
        LLMProviderPreset(
            id: "DeepSeek",
            nameZh: "DeepSeek",
            nameEn: "DeepSeek",
            shortNameZh: "DeepSeek",
            shortNameEn: "DeepSeek",
            defaultBaseURL: "https://api.deepseek.com",
            defaultModel: "deepseek-chat"
        ),
        LLMProviderPreset(
            id: "OpenAI",
            nameZh: "OpenAI",
            nameEn: "OpenAI",
            shortNameZh: "OpenAI",
            shortNameEn: "OpenAI",
            defaultBaseURL: "https://api.openai.com/v1",
            defaultModel: "gpt-4o-mini"
        ),
        LLMProviderPreset(
            id: "Claude",
            nameZh: "Claude (Anthropic)",
            nameEn: "Claude (Anthropic)",
            shortNameZh: "Claude",
            shortNameEn: "Claude",
            defaultBaseURL: "https://api.anthropic.com/v1",
            defaultModel: "claude-3-5-sonnet-20241022"
        ),
        LLMProviderPreset(
            id: "Gemini",
            nameZh: "Google Gemini",
            nameEn: "Google Gemini",
            shortNameZh: "Gemini",
            shortNameEn: "Gemini",
            defaultBaseURL: "https://generativelanguage.googleapis.com/v1beta/openai",
            defaultModel: "gemini-2.0-flash"
        ),
        LLMProviderPreset(
            id: "xAI",
            nameZh: "xAI (Grok)",
            nameEn: "xAI (Grok)",
            shortNameZh: "xAI",
            shortNameEn: "xAI",
            defaultBaseURL: "https://api.x.ai/v1",
            defaultModel: "grok-2-latest"
        ),
        LLMProviderPreset(
            id: "Mistral",
            nameZh: "Mistral AI",
            nameEn: "Mistral AI",
            shortNameZh: "Mistral",
            shortNameEn: "Mistral",
            defaultBaseURL: "https://api.mistral.ai/v1",
            defaultModel: "mistral-small-latest"
        ),
        LLMProviderPreset(
            id: "OpenRouter",
            nameZh: "OpenRouter",
            nameEn: "OpenRouter",
            shortNameZh: "OpenRouter",
            shortNameEn: "OpenRouter",
            defaultBaseURL: "https://openrouter.ai/api/v1",
            defaultModel: "deepseek/deepseek-chat"
        ),
        LLMProviderPreset(
            id: "Groq",
            nameZh: "Groq",
            nameEn: "Groq",
            shortNameZh: "Groq",
            shortNameEn: "Groq",
            defaultBaseURL: "https://api.groq.com/openai/v1",
            defaultModel: "llama-3.3-70b-versatile"
        ),
        LLMProviderPreset(
            id: "SiliconFlow",
            nameZh: "硅基流动 (SiliconFlow)",
            nameEn: "SiliconFlow",
            shortNameZh: "硅基流动",
            shortNameEn: "SiliconFlow",
            defaultBaseURL: "https://api.siliconflow.cn/v1",
            defaultModel: "deepseek-ai/DeepSeek-V3"
        ),
        LLMProviderPreset(
            id: "Qwen",
            nameZh: "通义千问 (阿里云)",
            nameEn: "Qwen (Alibaba Cloud)",
            shortNameZh: "通义千问",
            shortNameEn: "Qwen",
            defaultBaseURL: "https://dashscope.aliyuncs.com/compatible-mode/v1",
            defaultModel: "qwen-plus"
        ),
        LLMProviderPreset(
            id: "Moonshot",
            nameZh: "Kimi (月之暗面)",
            nameEn: "Kimi (Moonshot)",
            shortNameZh: "Kimi",
            shortNameEn: "Kimi",
            defaultBaseURL: "https://api.moonshot.cn/v1",
            defaultModel: "moonshot-v1-8k"
        ),
        LLMProviderPreset(
            id: "Zhipu",
            nameZh: "智谱 GLM",
            nameEn: "Zhipu GLM",
            shortNameZh: "智谱 GLM",
            shortNameEn: "GLM",
            defaultBaseURL: "https://open.bigmodel.cn/api/paas/v4",
            defaultModel: "glm-4-flash"
        ),
        LLMProviderPreset(
            id: "Doubao",
            nameZh: "字节豆包 (火山引擎)",
            nameEn: "Doubao (Volcengine)",
            shortNameZh: "豆包",
            shortNameEn: "Doubao",
            defaultBaseURL: "https://ark.cn-beijing.volces.com/api/v3",
            defaultModel: "doubao-pro-4k"
        ),
        LLMProviderPreset(
            id: "Yi",
            nameZh: "零一万物 (Yi)",
            nameEn: "01.AI (Yi)",
            shortNameZh: "零一万物",
            shortNameEn: "01.AI",
            defaultBaseURL: "https://api.lingyiwanwu.com/v1",
            defaultModel: "yi-lightning"
        ),
        LLMProviderPreset(
            id: "StepFun",
            nameZh: "阶跃星辰 (StepFun)",
            nameEn: "StepFun",
            shortNameZh: "阶跃星辰",
            shortNameEn: "StepFun",
            defaultBaseURL: "https://api.stepfun.com/v1",
            defaultModel: "step-1-8k"
        ),
        LLMProviderPreset(
            id: "Custom",
            nameZh: "自定义 (OpenAI 兼容)",
            nameEn: "Custom (OpenAI Compatible)",
            shortNameZh: "自定义",
            shortNameEn: "Custom",
            defaultBaseURL: "",
            defaultModel: ""
        )
    ]
}

public struct ConfiguredProviderItem: Identifiable, Equatable {
    public let id: String
    public let preset: LLMProviderPreset
    public let apiKey: String
    public let baseURL: String
    public let modelName: String
    
    public var displayTitle: String {
        let shortName = preset.shortDisplayName
        let cleanModel = LLMProviderPreset.formatCleanModelName(modelName)
        
        if cleanModel.isEmpty {
            return shortName
        }
        
        if cleanModel.caseInsensitiveCompare(shortName) == .orderedSame {
            return shortName
        }
        
        return "\(shortName) · \(cleanModel)"
    }
}

public class LLMProviderManager: ObservableObject {
    public static let shared = LLMProviderManager()
    
    @Published public var activeProviderName: String = "DeepSeek"
    @Published public var availableProviders: [ConfiguredProviderItem] = []
    
    private var isSwitchingInternally: Bool = false
    
    private init() {
        let current = UserDefaults.standard.string(forKey: "providerName") ?? "DeepSeek"
        self.activeProviderName = current
        
        // Sync active global keys to provider-specific keys on startup if missing
        if let key = UserDefaults.standard.string(forKey: "apiKey"), !key.isEmpty {
            if UserDefaults.standard.string(forKey: "apiKey_\(current)") == nil {
                UserDefaults.standard.set(key, forKey: "apiKey_\(current)")
            }
        }
        if let model = UserDefaults.standard.string(forKey: "modelName"), !model.isEmpty {
            if UserDefaults.standard.string(forKey: "modelName_\(current)") == nil {
                UserDefaults.standard.set(model, forKey: "modelName_\(current)")
            }
        }
        if let url = UserDefaults.standard.string(forKey: "baseURL"), !url.isEmpty {
            if UserDefaults.standard.string(forKey: "baseURL_\(current)") == nil {
                UserDefaults.standard.set(url, forKey: "baseURL_\(current)")
            }
        }
        
        self.availableProviders = getAvailableProviders()
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleUserDefaultsChange),
            name: UserDefaults.didChangeNotification,
            object: nil
        )
    }
    
    @objc private func handleUserDefaultsChange() {
        guard !isSwitchingInternally else { return }
        DispatchQueue.main.async { [weak self] in
            self?.refresh()
        }
    }
    
    public func preset(for id: String) -> LLMProviderPreset? {
        LLMProviderPreset.allPresets.first { $0.id == id }
    }
    
    public func apiKey(for providerId: String) -> String {
        let saved = UserDefaults.standard.string(forKey: "apiKey_\(providerId)") ?? ""
        if !saved.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return saved
        }
        let currentProvider = UserDefaults.standard.string(forKey: "providerName") ?? "DeepSeek"
        if currentProvider == providerId {
            return UserDefaults.standard.string(forKey: "apiKey") ?? ""
        }
        return ""
    }
    
    public func modelName(for providerId: String) -> String {
        let saved = UserDefaults.standard.string(forKey: "modelName_\(providerId)") ?? ""
        if !saved.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return saved
        }
        let currentProvider = UserDefaults.standard.string(forKey: "providerName") ?? "DeepSeek"
        if currentProvider == providerId {
            let activeModel = UserDefaults.standard.string(forKey: "modelName") ?? ""
            if !activeModel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return activeModel
            }
        }
        return preset(for: providerId)?.defaultModel ?? ""
    }
    
    public func baseURL(for providerId: String) -> String {
        let saved = UserDefaults.standard.string(forKey: "baseURL_\(providerId)") ?? ""
        if !saved.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return saved
        }
        let currentProvider = UserDefaults.standard.string(forKey: "providerName") ?? "DeepSeek"
        if currentProvider == providerId {
            let activeURL = UserDefaults.standard.string(forKey: "baseURL") ?? ""
            if !activeURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return activeURL
            }
        }
        return preset(for: providerId)?.defaultBaseURL ?? ""
    }
    
    public func getAvailableProviders() -> [ConfiguredProviderItem] {
        var items: [ConfiguredProviderItem] = []
        for preset in LLMProviderPreset.allPresets {
            let key = apiKey(for: preset.id).trimmingCharacters(in: .whitespacesAndNewlines)
            if !key.isEmpty {
                let model = modelName(for: preset.id)
                let url = baseURL(for: preset.id)
                items.append(ConfiguredProviderItem(
                    id: preset.id,
                    preset: preset,
                    apiKey: key,
                    baseURL: url,
                    modelName: model
                ))
            }
        }
        return items
    }
    
    public var currentDisplayModelTitle: String {
        let currentId = activeProviderName
        if let matched = availableProviders.first(where: { $0.id == currentId }) {
            return matched.displayTitle
        }
        if let preset = preset(for: currentId) {
            let shortName = preset.shortDisplayName
            let model = modelName(for: currentId)
            let cleanModel = LLMProviderPreset.formatCleanModelName(model)
            if !cleanModel.isEmpty && cleanModel.caseInsensitiveCompare(shortName) != .orderedSame {
                return "\(shortName) · \(cleanModel)"
            }
            return shortName
        }
        return currentId
    }
    
    public func refresh() {
        let current = UserDefaults.standard.string(forKey: "providerName") ?? "DeepSeek"
        let available = getAvailableProviders()
        if self.activeProviderName != current {
            self.activeProviderName = current
        }
        if self.availableProviders != available {
            self.availableProviders = available
        }
    }
    
    public func switchToProvider(id targetId: String) {
        guard let targetPreset = preset(for: targetId) else { return }
        let currentId = UserDefaults.standard.string(forKey: "providerName") ?? "DeepSeek"
        
        isSwitchingInternally = true
        defer {
            isSwitchingInternally = false
        }
        
        // 1. Save current provider's active settings to its dedicated keys
        if !currentId.isEmpty {
            if let activeKey = UserDefaults.standard.string(forKey: "apiKey") {
                UserDefaults.standard.set(activeKey, forKey: "apiKey_\(currentId)")
            }
            if let activeModel = UserDefaults.standard.string(forKey: "modelName") {
                UserDefaults.standard.set(activeModel, forKey: "modelName_\(currentId)")
            }
            if let activeURL = UserDefaults.standard.string(forKey: "baseURL") {
                UserDefaults.standard.set(activeURL, forKey: "baseURL_\(currentId)")
            }
        }
        
        // 2. Load target provider's settings
        let targetKey = UserDefaults.standard.string(forKey: "apiKey_\(targetId)") ?? ""
        var targetModel = UserDefaults.standard.string(forKey: "modelName_\(targetId)") ?? ""
        if targetModel.isEmpty {
            targetModel = targetPreset.defaultModel
        }
        var targetURL = UserDefaults.standard.string(forKey: "baseURL_\(targetId)") ?? ""
        if targetURL.isEmpty {
            targetURL = targetPreset.defaultBaseURL
        }
        
        // 3. Update main active keys
        UserDefaults.standard.set(targetId, forKey: "providerName")
        UserDefaults.standard.set(targetKey, forKey: "apiKey")
        UserDefaults.standard.set(targetModel, forKey: "modelName")
        UserDefaults.standard.set(targetURL, forKey: "baseURL")
        
        // 4. Update published states
        self.activeProviderName = targetId
        self.availableProviders = getAvailableProviders()
        
        // 5. Post notification
        NotificationCenter.default.post(name: .providerDidChangeNotification, object: targetId)
    }
}
