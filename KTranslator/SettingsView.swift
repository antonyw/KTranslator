//
//  SettingsView.swift
//  KTranslator
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    
    @AppStorage("providerName") private var providerName: String = "DeepSeek"
    @AppStorage("baseURL") private var baseURL: String = "https://api.deepseek.com"
    @AppStorage("apiKey") private var apiKey: String = ""
    @AppStorage("modelName") private var modelName: String = ""
    @AppStorage("temperature") private var temperature: Double = 0.3
    @AppStorage("customPrompt") private var customPrompt: String = ""
    
    @State private var selectedTab: Int = 0
    @State private var fetchedModels: [String] = []
    @State private var isFetchingModels: Bool = false
    @State private var fetchStatusMessage: String? = nil
    
    var body: some View {
        VStack(spacing: 0) {
            // Title Header
            HStack {
                Text("KTranslator 偏好设置")
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.primary.opacity(0.04))
            
            Divider()
            
            // Tab Selection
            TabView(selection: $selectedTab) {
                // API Service Settings
                serviceSettingsTab
                    .tabItem {
                        Label("服务配置", systemImage: "cpu")
                    }
                    .tag(0)
                
                // Prompt Templates
                promptSettingsTab
                    .tabItem {
                        Label("提示词设置", systemImage: "text.bubble")
                    }
                    .tag(1)
                
                // Shortcuts Info
                shortcutsSettingsTab
                    .tabItem {
                        Label("快捷键", systemImage: "keyboard")
                    }
                    .tag(2)
            }
            .padding()
            
            Divider()
            
            // Bottom Action Bar
            HStack {
                Spacer()
                Button(action: { dismiss() }) {
                    Text("完成")
                        .font(.system(size: 13, weight: .medium))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 5)
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .cornerRadius(6)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.primary.opacity(0.02))
        }
        .frame(width: 480, height: 440)
        .onAppear {
            saveCurrentProviderState()
        }
    }
    
    // MARK: - Service Settings Tab
    private var serviceSettingsTab: some View {
        Form {
            Section("大模型服务商配置") {
                Picker("服务商预设", selection: $providerName) {
                    Text("DeepSeek").tag("DeepSeek")
                    Text("OpenAI").tag("OpenAI")
                    Text("Claude (Anthropic)").tag("Claude")
                    Text("Google Gemini").tag("Gemini")
                    Text("xAI (Grok)").tag("xAI")
                    Text("Mistral AI").tag("Mistral")
                    Text("OpenRouter").tag("OpenRouter")
                    Text("Groq").tag("Groq")
                    Text("硅基流动 (SiliconFlow)").tag("SiliconFlow")
                    Text("通义千问 (阿里云)").tag("Qwen")
                    Text("Kimi (月之暗面)").tag("Moonshot")
                    Text("智谱 GLM").tag("Zhipu")
                    Text("字节豆包 (火山引擎)").tag("Doubao")
                    Text("零一万物 (Yi)").tag("Yi")
                    Text("阶跃星辰 (StepFun)").tag("StepFun")
                    Text("自定义 (OpenAI 兼容)").tag("Custom")
                }
                .onChange(of: providerName) { oldValue, newValue in
                    switchProvider(from: oldValue, to: newValue)
                }
                
                TextField("Base URL (接口地址):", text: $baseURL)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: baseURL) { _, newValue in
                        UserDefaults.standard.set(newValue, forKey: "baseURL_\(providerName)")
                    }
                
                SecureField("API Key (密钥):", text: $apiKey)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: apiKey) { _, newValue in
                        UserDefaults.standard.set(newValue, forKey: "apiKey_\(providerName)")
                    }
                
                LabeledContent("Model (模型名称):") {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            TextField("", text: $modelName, prompt: Text("例如 deepseek-chat"))
                                .textFieldStyle(.roundedBorder)
                                .onChange(of: modelName) { _, newValue in
                                    UserDefaults.standard.set(newValue, forKey: "modelName_\(providerName)")
                                }
                            
                            if !fetchedModels.isEmpty {
                                Menu {
                                    ForEach(fetchedModels, id: \.self) { item in
                                        Button(item) {
                                            modelName = item
                                        }
                                    }
                                } label: {
                                    Image(systemName: "chevron.down.circle.fill")
                                        .foregroundColor(.accentColor)
                                }
                                .menuStyle(.borderlessButton)
                                .help("从在线列表选择模型")
                            }
                            
                            if isFetchingModels {
                                ProgressView()
                                    .controlSize(.small)
                            } else {
                                Button(action: fetchAvailableModels) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "arrow.clockwise")
                                        Text("获取列表")
                                    }
                                    .font(.caption)
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                        
                        if let msg = fetchStatusMessage {
                            Text(msg)
                                .font(.caption)
                                .foregroundColor(msg.contains("成功") ? .green : .red)
                        }
                    }
                }
                
                LabeledContent("Temperature (随机度):") {
                    HStack(spacing: 8) {
                        Slider(value: $temperature, in: 0.0...1.0, step: 0.05)
                        Text(String(format: "%.2f", temperature))
                            .font(.callout.monospacedDigit())
                            .foregroundColor(.secondary)
                            .frame(width: 36, alignment: .trailing)
                    }
                }
            }
        }
    }
    
    // MARK: - Prompt Settings Tab
    private var promptSettingsTab: some View {
        Form {
            Section("自定义 Prompt (系统提示词)") {
                Text("输入自定义 Prompt 时大模型将遵循该指示进行文本处理：")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                TextEditor(text: $customPrompt)
                    .font(.system(.body, design: .monospaced))
                    .frame(height: 140)
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.primary.opacity(0.15), lineWidth: 1)
                    )
            }
        }
    }
    
    // MARK: - Shortcuts Settings Tab
    private var shortcutsSettingsTab: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("全局快捷键说明")
                .font(.headline)
            
            VStack(spacing: 12) {
                shortcutRow(title: "划词翻译", keys: "⌥ + A (Option + A)")
                shortcutRow(title: "截图 OCR 翻译", keys: "⌥ + S (Option + S)")
                shortcutRow(title: "呼出输入框", keys: "⌥ + Z (Option + Z)")
            }
            .padding()
            .background(Color.primary.opacity(0.04))
            .cornerRadius(10)
            
            Spacer()
        }
    }
    
    private func shortcutRow(title: String, keys: String) -> some View {
        HStack {
            Text(title)
                .font(.body)
            Spacer()
            Text(keys)
            .font(.system(.callout, design: .monospaced))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.accentColor.opacity(0.12))
                .foregroundColor(.accentColor)
                .cornerRadius(6)
        }
    }
    
    private func saveCurrentProviderState() {
        if !providerName.isEmpty {
            UserDefaults.standard.set(apiKey, forKey: "apiKey_\(providerName)")
            UserDefaults.standard.set(modelName, forKey: "modelName_\(providerName)")
            UserDefaults.standard.set(baseURL, forKey: "baseURL_\(providerName)")
        }
    }
    
    private func switchProvider(from oldProvider: String, to newProvider: String) {
        // 1. 保存旧服务商的 Key, ModelName, BaseURL
        if !oldProvider.isEmpty {
            UserDefaults.standard.set(apiKey, forKey: "apiKey_\(oldProvider)")
            UserDefaults.standard.set(modelName, forKey: "modelName_\(oldProvider)")
            UserDefaults.standard.set(baseURL, forKey: "baseURL_\(oldProvider)")
        }
        
        fetchedModels.removeAll()
        fetchStatusMessage = nil
        
        // 2. 加载新服务商保存的数据
        apiKey = UserDefaults.standard.string(forKey: "apiKey_\(newProvider)") ?? ""
        modelName = UserDefaults.standard.string(forKey: "modelName_\(newProvider)") ?? ""
        
        if let savedURL = UserDefaults.standard.string(forKey: "baseURL_\(newProvider)"), !savedURL.isEmpty {
            baseURL = savedURL
        } else {
            switch newProvider {
            case "DeepSeek":
                baseURL = "https://api.deepseek.com"
            case "OpenAI":
                baseURL = "https://api.openai.com/v1"
            case "Claude":
                baseURL = "https://api.anthropic.com/v1"
            case "Gemini":
                baseURL = "https://generativelanguage.googleapis.com/v1beta/openai"
            case "xAI":
                baseURL = "https://api.x.ai/v1"
            case "Mistral":
                baseURL = "https://api.mistral.ai/v1"
            case "OpenRouter":
                baseURL = "https://openrouter.ai/api/v1"
            case "Groq":
                baseURL = "https://api.groq.com/openai/v1"
            case "SiliconFlow":
                baseURL = "https://api.siliconflow.cn/v1"
            case "Qwen":
                baseURL = "https://dashscope.aliyuncs.com/compatible-mode/v1"
            case "Moonshot":
                baseURL = "https://api.moonshot.cn/v1"
            case "Zhipu":
                baseURL = "https://open.bigmodel.cn/api/paas/v4"
            case "Doubao":
                baseURL = "https://ark.cn-beijing.volces.com/api/v3"
            case "Yi":
                baseURL = "https://api.lingyiwanwu.com/v1"
            case "StepFun":
                baseURL = "https://api.stepfun.com/v1"
            default:
                break
            }
        }
    }
    
    private func fetchAvailableModels() {
        isFetchingModels = true
        fetchStatusMessage = nil
        
        LLMService.shared.fetchModels(baseURLString: baseURL, apiKey: apiKey) { result in
            isFetchingModels = false
            switch result {
            case .success(let models):
                fetchedModels = models
                if models.isEmpty {
                    fetchStatusMessage = "未获取到模型列表"
                } else {
                    fetchStatusMessage = "成功获取 \(models.count) 个在线模型"
                }
            case .failure(let err):
                fetchStatusMessage = "获取失败: \(err.localizedDescription)"
            }
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
