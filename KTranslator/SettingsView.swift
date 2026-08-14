//
//  SettingsView.swift
//  KTranslator
//

import SwiftUI
import Carbon

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    
    @ObservedObject private var hotkeyManager = HotkeyManager.shared
    
    @AppStorage("providerName") private var providerName: String = "DeepSeek"
    @AppStorage("baseURL") private var baseURL: String = "https://api.deepseek.com"
    @AppStorage("apiKey") private var apiKey: String = ""
    @AppStorage("modelName") private var modelName: String = ""
    @AppStorage("temperature") private var temperature: Double = 0.3
    @AppStorage("customPrompt") private var customPrompt: String = ""
    @AppStorage("ocrLineBreakMode") private var ocrLineBreakMode: String = OCRLineBreakMode.smart.rawValue
    
    @State private var selectedTab: Int = 0
    @State private var fetchedModels: [String] = []
    @State private var isFetchingModels: Bool = false
    @State private var fetchStatusMessage: String? = nil
    
    @State private var recordingType: ShortcutType? = nil
    @State private var currentPressedModifiers: UInt32 = 0
    @State private var shortcutErrorMessage: String? = nil
    @State private var eventMonitor: Any? = nil
    
    var body: some View {
        VStack(spacing: 0) {
            // Header with Tab Bar
            headerView
            
            Divider()
                .opacity(0.15)
            
            // Tab Content
            tabContentView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            Divider()
                .opacity(0.15)
            
            // Bottom Action Bar
            bottomBar
        }
        .frame(width: 530, height: 490)
        .background(.regularMaterial)
        .onAppear {
            saveCurrentProviderState()
        }
        .onDisappear {
            stopShortcutRecording()
        }
        .onChange(of: selectedTab) { _, _ in
            stopShortcutRecording()
        }
    }
    
    // MARK: - Header & Tab Bar
    private var headerView: some View {
        VStack(spacing: 12) {
            HStack {
                Text("偏好设置")
                    .font(.headline)
                    .fontWeight(.semibold)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            
            // Modern Segmented Tab Bar
            HStack(spacing: 4) {
                TabButton(index: 0, title: "服务配置", icon: "cpu", selectedTab: $selectedTab)
                TabButton(index: 1, title: "OCR 与排版", icon: "text.viewfinder", selectedTab: $selectedTab)
                TabButton(index: 2, title: "提示词", icon: "text.bubble", selectedTab: $selectedTab)
                TabButton(index: 3, title: "快捷键", icon: "keyboard", selectedTab: $selectedTab)
            }
            .padding(3)
            .background(Color.primary.opacity(0.04))
            .cornerRadius(8)
            .padding(.horizontal, 20)
            .padding(.bottom, 10)
        }
        .background(Color.primary.opacity(0.02))
    }
    
    // MARK: - Tab Content Switcher
    @ViewBuilder
    private var tabContentView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                switch selectedTab {
                case 0:
                    serviceSettingsTab
                case 1:
                    ocrSettingsTab
                case 2:
                    promptSettingsTab
                case 3:
                    shortcutsSettingsTab
                default:
                    EmptyView()
                }
            }
            .padding(20)
        }
    }
    
    // MARK: - Tab 1: Service Settings
    private var serviceSettingsTab: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Provider & URL Group
            VStack(alignment: .leading, spacing: 12) {
                Text("大模型服务商配置")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                
                VStack(spacing: 10) {
                    // Provider Picker
                    SettingsRow(label: "服务商预设") {
                        Picker("", selection: $providerName) {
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
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .onChange(of: providerName) { oldValue, newValue in
                            switchProvider(from: oldValue, to: newValue)
                        }
                    }
                    
                    // Base URL
                    SettingsRow(label: "接口地址 (Base URL)") {
                        TextField("https://api.deepseek.com/v1", text: $baseURL)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: baseURL) { _, newValue in
                                UserDefaults.standard.set(newValue, forKey: "baseURL_\(providerName)")
                            }
                    }
                    
                    // API Key
                    SettingsRow(label: "密钥 (API Key)") {
                        SecureField("sk-...", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: apiKey) { _, newValue in
                                UserDefaults.standard.set(newValue, forKey: "apiKey_\(providerName)")
                            }
                    }
                    
                    // Model Selection
                    SettingsRow(label: "模型名称 (Model)") {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                if fetchedModels.isEmpty {
                                    TextField("输入或获取模型名称", text: $modelName)
                                        .textFieldStyle(.roundedBorder)
                                        .onChange(of: modelName) { _, newValue in
                                            UserDefaults.standard.set(newValue, forKey: "modelName_\(providerName)")
                                        }
                                } else {
                                    Picker("", selection: $modelName) {
                                        if !fetchedModels.contains(modelName) && !modelName.isEmpty {
                                            Text(modelName).tag(modelName)
                                        }
                                        ForEach(fetchedModels, id: \.self) { model in
                                            Text(model).tag(model)
                                        }
                                    }
                                    .labelsHidden()
                                    .pickerStyle(.menu)
                                    .onChange(of: modelName) { _, newValue in
                                        UserDefaults.standard.set(newValue, forKey: "modelName_\(providerName)")
                                    }
                                }
                                
                                Button(action: fetchAvailableModels) {
                                    HStack(spacing: 4) {
                                        if isFetchingModels {
                                            ProgressView()
                                                .controlSize(.small)
                                        } else {
                                            Image(systemName: "arrow.clockwise")
                                                .font(.system(size: 10, weight: .bold))
                                        }
                                        Text(isFetchingModels ? "拉取中" : "拉取模型")
                                            .font(.system(size: 11))
                                    }
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.primary.opacity(0.05))
                                    .cornerRadius(6)
                                }
                                .buttonStyle(.plain)
                                .disabled(isFetchingModels || baseURL.isEmpty)
                            }
                            
                            if let msg = fetchStatusMessage {
                                Text(msg)
                                    .font(.system(size: 11))
                                    .foregroundColor(msg.contains("成功") ? .green : .red.opacity(0.85))
                            }
                        }
                    }
                    
                    // Temperature Slider
                    SettingsRow(label: "随机度 (Temperature)") {
                        HStack(spacing: 10) {
                            Slider(value: $temperature, in: 0.0...1.0, step: 0.05)
                            Text(String(format: "%.2f", temperature))
                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                                .foregroundColor(.secondary)
                                .frame(width: 34, alignment: .trailing)
                        }
                    }
                }
                .padding(14)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.primary.opacity(0.06), lineWidth: 1)
                )
            }
        }
    }
    
    // MARK: - Tab 2: OCR & Text Settings
    private var ocrSettingsTab: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 12) {
                Text("OCR 截图识别与排版处理")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                
                VStack(alignment: .leading, spacing: 14) {
                    // Line Break Strategy Picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text("换行处理策略：")
                            .font(.system(size: 12.5, weight: .medium))
                        
                        Picker("", selection: $ocrLineBreakMode) {
                            ForEach(OCRLineBreakMode.allCases) { mode in
                                Text(mode.title).tag(mode.rawValue)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                    }
                    
                    // Detailed Explanation Card
                    if let mode = OCRLineBreakMode(rawValue: ocrLineBreakMode) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 6) {
                                Image(systemName: mode == .smart ? "sparkles" : (mode == .preserve ? "list.bullet" : "arrow.right.to.line"))
                                    .foregroundColor(.accentColor)
                                    .font(.system(size: 13))
                                Text(mode.title)
                                    .font(.system(size: 12.5, weight: .semibold))
                            }
                            
                            Text(mode.description)
                                .font(.system(size: 11.5))
                                .foregroundColor(.secondary)
                                .lineSpacing(3)
                            
                            if mode == .smart {
                                Divider()
                                    .opacity(0.15)
                                
                                VStack(alignment: .leading, spacing: 6) {
                                    featureBullet(title: "视觉几何排版分析", desc: "自动计算行距与行宽，精准区分排版软折行与真实段落")
                                    featureBullet(title: "英文连字符修复", desc: "自动识别并合并换行断开的单词（如 inter- national）")
                                    featureBullet(title: "中文排版优化", desc: "中文字符无缝连接不产生多余空格，中英与数字保留标准间距")
                                    featureBullet(title: "结构化内容保护", desc: "列表项（1. 2. 3. / • ）、代码块与标点独占行均不误合并")
                                }
                            }
                        }
                        .padding(12)
                        .background(Color.accentColor.opacity(0.04))
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.accentColor.opacity(0.12), lineWidth: 1)
                        )
                    }
                }
                .padding(14)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.primary.opacity(0.06), lineWidth: 1)
                )
            }
        }
    }
    
    private func featureBullet(title: String, desc: String) -> some View {
        HStack(alignment: .top, spacing: 5) {
            Text("•")
                .foregroundColor(.secondary)
                .font(.system(size: 11))
            Text("\(Text(title + "：").fontWeight(.medium).foregroundColor(.primary))\(Text(desc).foregroundColor(.secondary))")
                .font(.system(size: 11))
        }
    }
    
    // MARK: - Tab 3: Prompt Settings
    private var promptSettingsTab: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("自定义 Prompt (系统提示词)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    if !customPrompt.isEmpty {
                        Button("清空自定义") {
                            customPrompt = ""
                        }
                        .font(.system(size: 11))
                        .buttonStyle(.borderless)
                        .foregroundColor(.secondary)
                    }
                }
                
                VStack(alignment: .leading, spacing: 10) {
                    Text("输入自定义系统提示词后，大模型将遵循该指示进行文本处理；留空则使用内置的高水准翻译提示词：")
                        .font(.system(size: 11.5))
                        .foregroundColor(.secondary)
                        .lineSpacing(2)
                    
                    ZStack(alignment: .topLeading) {
                        TextEditor(text: $customPrompt)
                            .font(.system(size: 12.5, design: .monospaced))
                            .lineSpacing(3)
                            .frame(height: 160)
                            .padding(8)
                            .background(Color(NSColor.textBackgroundColor))
                            .cornerRadius(6)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(Color.primary.opacity(0.1), lineWidth: 1)
                            )
                        
                        if customPrompt.isEmpty {
                            Text("例如：你是一个资深科技论文翻译官，请使用地道学术英语翻译以下内容...")
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundColor(Color(NSColor.placeholderTextColor))
                                .padding(.horizontal, 13)
                                .padding(.vertical, 12)
                                .allowsHitTesting(false)
                        }
                    }
                }
                .padding(14)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.primary.opacity(0.06), lineWidth: 1)
                )
            }
        }
    }
    
    // MARK: - Tab 4: Shortcuts Settings
    private var shortcutsSettingsTab: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("全局快捷键")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    if !hotkeyManager.isAllDefault {
                        Button("恢复全部默认") {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                hotkeyManager.resetToDefaults()
                                shortcutErrorMessage = nil
                                stopShortcutRecording()
                            }
                        }
                        .font(.system(size: 11))
                        .buttonStyle(.borderless)
                        .foregroundColor(.secondary)
                    }
                }
                
                VStack(spacing: 8) {
                    shortcutRow(type: .selection)
                    Divider().opacity(0.15)
                    shortcutRow(type: .ocr)
                    Divider().opacity(0.15)
                    shortcutRow(type: .input)
                }
                .padding(14)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.primary.opacity(0.06), lineWidth: 1)
                )
            }
            
            if let err = shortcutErrorMessage {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.system(size: 11.5))
                        .foregroundColor(.orange)
                    Text(err)
                        .font(.system(size: 11.5))
                        .foregroundColor(.orange)
                }
                .padding(.horizontal, 4)
                .transition(.opacity)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "keyboard")
                        .font(.system(size: 11))
                        .padding(.top, 1)
                    Text("点击快捷键按钮即可录制自定义快捷键，支持 ⌥、⌘、⌃、⇧ 等组合；按 Esc 键可取消录制。")
                        .font(.system(size: 11))
                        .lineSpacing(2)
                }
                .foregroundColor(.secondary.opacity(0.85))
                
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 11))
                        .padding(.top, 1)
                    Text("全局划词与截图功能需要在系统「设置 > 隐私与安全性 > 辅助功能与屏幕录制」中授予权限。")
                        .font(.system(size: 11))
                        .lineSpacing(2)
                }
                .foregroundColor(.secondary.opacity(0.85))
            }
            .padding(.horizontal, 4)
        }
    }
    
    private func shortcutRow(type: ShortcutType) -> some View {
        let currentShortcut = hotkeyManager.shortcut(for: type)
        let isRecording = (recordingType == type)
        let isDefault = hotkeyManager.isDefault(for: type)
        
        return HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(type.title)
                        .font(.system(size: 12.5, weight: .medium))
                    
                    if isDefault {
                        Text("默认")
                            .font(.system(size: 9.5, weight: .regular))
                            .foregroundColor(.secondary.opacity(0.7))
                            .padding(.horizontal, 4.5)
                            .padding(.vertical, 1.5)
                            .background(Color.primary.opacity(0.04))
                            .cornerRadius(3)
                    }
                }
                
                Text(type.description)
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                // Reset button if modified
                if !isDefault && !isRecording {
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            hotkeyManager.resetShortcut(for: type)
                            shortcutErrorMessage = nil
                        }
                    }) {
                        Image(systemName: "arrow.uturn.backward.circle")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    .help("恢复为默认快捷键 (\(type.defaultShortcut.displayString))")
                }
                
                // Shortcut badge / recorder button
                Button(action: {
                    if isRecording {
                        stopShortcutRecording()
                    } else {
                        startShortcutRecording(for: type)
                    }
                }) {
                    HStack(spacing: 4) {
                        if isRecording {
                            if currentPressedModifiers > 0 {
                                ForEach(AppShortcut.modifierBadges(from: currentPressedModifiers), id: \.self) { badge in
                                    Text(badge)
                                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3)
                                        .background(Color.accentColor.opacity(0.2))
                                        .foregroundColor(.accentColor)
                                        .cornerRadius(4)
                                }
                                Text("按下按键...")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(.secondary)
                                    .padding(.leading, 2)
                            } else {
                                Image(systemName: "record.circle")
                                    .font(.system(size: 11))
                                    .foregroundColor(.accentColor)
                                Text("按下快捷键...")
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundColor(.accentColor)
                                
                                Text("Esc 取消")
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary.opacity(0.8))
                                    .padding(.leading, 2)
                            }
                        } else {
                            ForEach(currentShortcut.allBadges, id: \.self) { key in
                                Text(key)
                                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 3.5)
                                    .background(Color(NSColor.controlBackgroundColor))
                                    .cornerRadius(5)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 5)
                                            .stroke(Color.primary.opacity(0.12), lineWidth: 1)
                                    )
                            }
                        }
                    }
                    .padding(.horizontal, isRecording ? 10 : 0)
                    .padding(.vertical, isRecording ? 4 : 0)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(isRecording ? Color.accentColor.opacity(0.08) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(isRecording ? Color.accentColor : Color.clear, lineWidth: 1.5)
                    )
                }
                .buttonStyle(.plain)
                .help(isRecording ? "正在录制快捷键，按 Esc 键取消" : "点击以修改快捷键")
            }
        }
        .padding(.vertical, 2)
    }
    
    // MARK: - Shortcut Recording Logic
    private func startShortcutRecording(for type: ShortcutType) {
        stopShortcutRecording()
        recordingType = type
        shortcutErrorMessage = nil
        currentPressedModifiers = 0
        
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            guard let activeType = self.recordingType else { return event }
            
            if event.type == .flagsChanged {
                let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask).carbonModifiers
                self.currentPressedModifiers = mods
                return nil
            }
            
            if event.type == .keyDown {
                // Esc cancels recording
                if event.keyCode == UInt16(kVK_Escape) {
                    self.stopShortcutRecording()
                    return nil
                }
                
                let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
                let carbonMods = flags.carbonModifiers
                let keyCode = UInt32(event.keyCode)
                
                let isFunctionKey = AppShortcut.isFunctionKey(keyCode)
                let hasModifier = (carbonMods & UInt32(cmdKey | optionKey | controlKey)) != 0
                
                if !isFunctionKey && !hasModifier {
                    self.shortcutErrorMessage = "快捷键需包含 ⌥、⌘ 或 ⌃ 等修饰键"
                    NSSound.beep()
                    return nil
                }
                
                let candidate = AppShortcut(keyCode: keyCode, modifiers: carbonMods)
                
                // Conflict detection
                for otherType in ShortcutType.allCases where otherType != activeType {
                    let existing = self.hotkeyManager.shortcut(for: otherType)
                    if existing == candidate {
                        self.shortcutErrorMessage = "该快捷键与「\(otherType.title)」冲突"
                        NSSound.beep()
                        return nil
                    }
                }
                
                // Save and apply
                self.hotkeyManager.saveShortcut(candidate, for: activeType)
                self.stopShortcutRecording()
                return nil
            }
            
            return event
        }
    }
    
    private func stopShortcutRecording() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        recordingType = nil
        currentPressedModifiers = 0
    }
    
    // MARK: - Bottom Action Bar
    private var bottomBar: some View {
        HStack {
            Spacer()
            Button(action: { dismiss() }) {
                Text("完成")
                    .font(.system(size: 12.5, weight: .medium))
                    .padding(.horizontal, 18)
                    .padding(.vertical, 5)
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(6)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.defaultAction)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(Color.primary.opacity(0.02))
    }
    
    // MARK: - Actions & Persistence
    private func saveCurrentProviderState() {
        if !providerName.isEmpty {
            UserDefaults.standard.set(apiKey, forKey: "apiKey_\(providerName)")
            UserDefaults.standard.set(modelName, forKey: "modelName_\(providerName)")
            UserDefaults.standard.set(baseURL, forKey: "baseURL_\(providerName)")
        }
    }
    
    private func switchProvider(from oldProvider: String, to newProvider: String) {
        // 1. 保存旧服务商配置
        if !oldProvider.isEmpty {
            UserDefaults.standard.set(apiKey, forKey: "apiKey_\(oldProvider)")
            UserDefaults.standard.set(modelName, forKey: "modelName_\(oldProvider)")
            UserDefaults.standard.set(baseURL, forKey: "baseURL_\(oldProvider)")
        }
        
        fetchedModels.removeAll()
        fetchStatusMessage = nil
        
        // 2. 加载新服务商配置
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

// MARK: - Reusable Settings Components

struct TabButton: View {
    let index: Int
    let title: String
    let icon: String
    @Binding var selectedTab: Int
    
    var body: some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.18)) {
                selectedTab = index
            }
        }) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11.5))
                Text(title)
                    .font(.system(size: 12, weight: selectedTab == index ? .semibold : .regular))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 6)
                    .fill(selectedTab == index ? Color(NSColor.controlBackgroundColor) : Color.clear)
                    .shadow(color: Color.black.opacity(selectedTab == index ? 0.06 : 0), radius: 2, y: 1)
            )
            .foregroundColor(selectedTab == index ? .primary : .secondary)
        }
        .buttonStyle(.plain)
    }
}

struct SettingsRow<Content: View>: View {
    let label: String
    @ViewBuilder let content: () -> Content
    
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Text(label)
                .font(.system(size: 12, weight: .regular))
                .foregroundColor(.secondary)
                .frame(width: 140, alignment: .leading)
            
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
