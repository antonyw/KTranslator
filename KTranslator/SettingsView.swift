//
//  SettingsView.swift
//  KTranslator
//

import SwiftUI
import Carbon

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    
    @ObservedObject private var langManager = LanguageManager.shared
    @ObservedObject private var hotkeyManager = HotkeyManager.shared
    
    @AppStorage("providerName") private var providerName: String = "DeepSeek"
    @AppStorage("baseURL") private var baseURL: String = "https://api.deepseek.com"
    @AppStorage("apiKey") private var apiKey: String = ""
    @AppStorage("modelName") private var modelName: String = ""
    @AppStorage("temperature") private var temperature: Double = 0.3
    @AppStorage("customPrompt") private var customPrompt: String = ""
    @AppStorage(TranslationStyle.storageKey) private var translationStyleRaw: String = TranslationStyle.balanced.rawValue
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
        .environment(\.locale, langManager.locale)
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
                Text(L10n.preferencesTitle)
                    .font(.headline)
                    .fontWeight(.semibold)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            
            // Modern Segmented Tab Bar
            HStack(spacing: 4) {
                TabButton(index: 0, title: L10n.tabService, icon: "cpu", selectedTab: $selectedTab)
                TabButton(index: 1, title: L10n.tabOCR, icon: "text.viewfinder", selectedTab: $selectedTab)
                TabButton(index: 2, title: L10n.tabPrompts, icon: "text.bubble", selectedTab: $selectedTab)
                TabButton(index: 3, title: L10n.tabShortcuts, icon: "keyboard", selectedTab: $selectedTab)
                TabButton(index: 4, title: L10n.tabGeneral, icon: "gearshape", selectedTab: $selectedTab)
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
                case 4:
                    generalSettingsTab
                default:
                    EmptyView()
                }
            }
            .padding(20)
        }
    }
    
    // MARK: - Tab 0: General Settings
    private var generalSettingsTab: some View {
        VStack(alignment: .leading, spacing: 18) {
            // UI Language Section
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.generalPreferences)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                
                VStack(spacing: 12) {
                    SettingsRow(label: L10n.uiLanguage) {
                        Picker("", selection: $langManager.selectedLanguage) {
                            Text(L10n.languageSystem).tag(AppLanguage.system)
                            Text(L10n.languageZh).tag(AppLanguage.zh)
                            Text(L10n.languageEn).tag(AppLanguage.en)
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                    }
                    
                    HStack {
                        Text(L10n.uiLanguageDesc)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                    .padding(.leading, 152)
                }
                .padding(14)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.primary.opacity(0.06), lineWidth: 1)
                )
            }
            
            // About Section
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.aboutSection)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        Image(nsImage: NSApp.applicationIconImage)
                            .resizable()
                            .frame(width: 44, height: 44)
                            .cornerRadius(10)
                        
                        VStack(alignment: .leading, spacing: 3) {
                            Text("KTranslator")
                                .font(.system(size: 14, weight: .bold))
                            
                            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
                            Text("\(L10n.versionLabel) \(version)")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Divider().opacity(0.15)
                    
                    Text(L10n.appDescription)
                        .font(.system(size: 11.5))
                        .foregroundColor(.secondary)
                        .lineSpacing(3)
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
    
    // MARK: - Tab 1: Service Settings
    private var serviceSettingsTab: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Provider & URL Group
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.llmProviderConfig)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                
                VStack(spacing: 10) {
                    // Provider Picker
                    SettingsRow(label: L10n.providerPreset) {
                        Picker("", selection: $providerName) {
                            ForEach(LLMProviderPreset.allPresets) { preset in
                                Text(preset.displayName).tag(preset.id)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .onChange(of: providerName) { oldValue, newValue in
                            switchProvider(from: oldValue, to: newValue)
                        }
                    }
                    
                    // Base URL
                    SettingsRow(label: L10n.baseURL) {
                        TextField("https://api.deepseek.com/v1", text: $baseURL)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: baseURL) { _, newValue in
                                UserDefaults.standard.set(newValue, forKey: "baseURL_\(providerName)")
                                LLMProviderManager.shared.refresh()
                            }
                    }
                    
                    // API Key
                    SettingsRow(label: L10n.apiKey) {
                        SecureField("sk-...", text: $apiKey)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: apiKey) { _, newValue in
                                UserDefaults.standard.set(newValue, forKey: "apiKey_\(providerName)")
                                LLMProviderManager.shared.refresh()
                            }
                    }
                    
                    // Model Selection
                    SettingsRow(label: L10n.modelName) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                if fetchedModels.isEmpty {
                                    TextField(L10n.modelPlaceholder, text: $modelName)
                                        .textFieldStyle(.roundedBorder)
                                        .onChange(of: modelName) { _, newValue in
                                            UserDefaults.standard.set(newValue, forKey: "modelName_\(providerName)")
                                            LLMProviderManager.shared.refresh()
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
                                        LLMProviderManager.shared.refresh()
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
                                        Text(isFetchingModels ? L10n.fetchingModels : L10n.fetchModels)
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
                                    .foregroundColor(msg.contains("成功") || msg.contains("Successfully") ? .green : .red.opacity(0.85))
                            }
                        }
                    }
                    
                    // Temperature Slider
                    SettingsRow(label: L10n.temperature) {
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
                Text(L10n.ocrConfigTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                
                VStack(alignment: .leading, spacing: 14) {
                    // Line Break Strategy Picker
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.lineBreakStrategy)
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
                                    featureBullet(title: L10n.visualGeometryAnalysis, desc: L10n.visualGeometryDesc)
                                    featureBullet(title: L10n.hyphenRepair, desc: L10n.hyphenRepairDesc)
                                    featureBullet(title: L10n.cjkOptimization, desc: L10n.cjkOptimizationDesc)
                                    featureBullet(title: L10n.structuredProtection, desc: L10n.structuredProtectionDesc)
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
            // Translation Localization Level Section
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.translationStyleConfigTitle)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.secondary)
                
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.translationStylePickerLabel)
                            .font(.system(size: 12.5, weight: .medium))
                        
                        Picker("", selection: $translationStyleRaw) {
                            ForEach(TranslationStyle.allCases) { style in
                                Text(style.shortTitle).tag(style.rawValue)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.segmented)
                    }
                    
                    let selectedStyle = TranslationStyle.fromStorage(translationStyleRaw)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: selectedStyle.iconName)
                                .foregroundColor(.accentColor)
                                .font(.system(size: 13))
                            Text(selectedStyle.title)
                                .font(.system(size: 12.5, weight: .semibold))
                        }
                        
                        Text(selectedStyle.description)
                            .font(.system(size: 11.5))
                            .foregroundColor(.secondary)
                            .lineSpacing(3)
                        
                        Divider()
                            .opacity(0.15)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.translationStyleExampleSource)
                                .font(.system(size: 10.5))
                                .foregroundColor(.secondary)
                                .lineSpacing(2)
                            
                            Text(L10n.translationStyleExampleResult(selectedStyle.exampleOutput))
                                .font(.system(size: 11))
                                .foregroundColor(.primary.opacity(0.9))
                                .lineSpacing(2)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.accentColor.opacity(0.04))
                    .cornerRadius(8)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.accentColor.opacity(0.12), lineWidth: 1)
                    )
                }
                .padding(14)
                .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
                .cornerRadius(10)
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.primary.opacity(0.06), lineWidth: 1)
                )
            }
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(L10n.customPromptTitle)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    if !customPrompt.isEmpty {
                        Button(L10n.clearCustom) {
                            customPrompt = ""
                        }
                        .font(.system(size: 11))
                        .buttonStyle(.borderless)
                        .foregroundColor(.secondary)
                    }
                }
                
                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.promptDescription)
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
                            Text(L10n.promptPlaceholder)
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
                    Text(L10n.globalShortcuts)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    if !hotkeyManager.isAllDefault {
                        Button(L10n.resetAllDefaults) {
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
                    shortcutRow(type: .ocr)
                    Divider().opacity(0.15)
                    shortcutRow(type: .appendOCR)
                    Divider().opacity(0.15)
                    shortcutRow(type: .clipboard)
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
                    Text(L10n.shortcutTip1)
                        .font(.system(size: 11))
                        .lineSpacing(2)
                }
                .foregroundColor(.secondary.opacity(0.85))
                
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 11))
                        .padding(.top, 1)
                    Text(L10n.shortcutTip2)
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
                        Text(L10n.shortcutDefaultBadge)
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
                    .help(L10n.resetShortcutHelp(type.defaultShortcut.displayString))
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
                                Text(L10n.recordingPressKey)
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(.secondary)
                                    .padding(.leading, 2)
                            } else {
                                Image(systemName: "record.circle")
                                    .font(.system(size: 11))
                                    .foregroundColor(.accentColor)
                                Text(L10n.recordingPressShortcut)
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundColor(.accentColor)
                                
                                Text(L10n.escToCancel)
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
                .help(isRecording ? L10n.recordingHelp : L10n.clickToRecordHelp)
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
                    self.shortcutErrorMessage = L10n.shortcutModifierError
                    NSSound.beep()
                    return nil
                }
                
                let candidate = AppShortcut(keyCode: keyCode, modifiers: carbonMods)
                
                // Conflict detection
                for otherType in ShortcutType.allCases where otherType != activeType {
                    let existing = self.hotkeyManager.shortcut(for: otherType)
                    if existing == candidate {
                        self.shortcutErrorMessage = L10n.shortcutConflictError(otherType.title)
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
                Text(L10n.done)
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
        LLMProviderManager.shared.refresh()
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
        let preset = LLMProviderManager.shared.preset(for: newProvider)
        apiKey = UserDefaults.standard.string(forKey: "apiKey_\(newProvider)") ?? ""
        
        let savedModel = UserDefaults.standard.string(forKey: "modelName_\(newProvider)") ?? ""
        modelName = savedModel.isEmpty ? (preset?.defaultModel ?? "") : savedModel
        
        if let savedURL = UserDefaults.standard.string(forKey: "baseURL_\(newProvider)"), !savedURL.isEmpty {
            baseURL = savedURL
        } else {
            baseURL = preset?.defaultBaseURL ?? ""
        }
        
        LLMProviderManager.shared.refresh()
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
                    fetchStatusMessage = L10n.noModelsFound
                } else {
                    fetchStatusMessage = L10n.fetchSuccess(models.count)
                }
            case .failure(let err):
                fetchStatusMessage = L10n.fetchFailed(err.localizedDescription)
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
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                Text(title)
                    .font(.system(size: 12, weight: selectedTab == index ? .semibold : .regular))
                    .lineLimit(1)
            }
            .padding(.horizontal, 6)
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
