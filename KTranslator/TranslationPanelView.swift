//
//  TranslationPanelView.swift
//  KTranslator
//

import SwiftUI
import AppKit

struct TranslationPanelView: View {
    @ObservedObject private var langManager = LanguageManager.shared
    @ObservedObject private var hotkeyManager = HotkeyManager.shared
    
    @AppStorage("providerName") private var providerName: String = "DeepSeek"
    @AppStorage("baseURL") private var baseURL: String = "https://api.deepseek.com"
    @AppStorage("apiKey") private var apiKey: String = ""
    @AppStorage("modelName") private var modelName: String = "deepseek-chat"
    @AppStorage("temperature") private var temperature: Double = 0.3
    @AppStorage("customPrompt") private var customPrompt: String = ""
    
    @State private var sourceText: String = ""
    @State private var translatedText: String = ""
    @State private var sourceLanguage: Language = .auto
    @State private var targetLanguage: Language = .zh
    @State private var currentMode: PromptMode = .translate
    @State private var isPinned: Bool = false
    @State private var isTranslating: Bool = false
    @State private var errorMessage: String? = nil
    @State private var showSettings: Bool = false
    @State private var activeTask: URLSessionDataTask? = nil
    @State private var detectedLanguage: Language? = nil
    @State private var tokenUsage: TokenUsage? = nil
    
    var body: some View {
        VStack(spacing: 0) {
            // Header Bar
            headerBar
            
            Divider()
                .opacity(0.12)
            
            // Content Scroll Area
            ScrollView {
                VStack(spacing: 11) {
                    // Source Input Card
                    sourceCard
                    
                    // Action / Translate Bar
                    translateButton
                    
                    // Result Card
                    resultCard
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
            }
        }
        .frame(width: 460, height: 480)
        .background(.ultraThinMaterial)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .onReceive(NotificationCenter.default.publisher(for: .openSettingsNotification)) { _ in
            self.showSettings = true
        }
        .onReceive(NotificationCenter.default.publisher(for: .updateSourceTextNotification)) { notification in
            if let text = notification.object as? String {
                let isAppend = (notification.userInfo?["append"] as? Bool) == true
                if isAppend {
                    self.appendSourceText(text)
                } else {
                    self.sourceText = text
                }
                self.autoDetectAndAdjustLanguage(for: self.sourceText)
                if let autoTranslate = notification.userInfo?["autoTranslate"] as? Bool, autoTranslate {
                    self.triggerTranslate()
                }
            }
        }
        .onChange(of: sourceText) { _, newValue in
            self.autoDetectAndAdjustLanguage(for: newValue)
        }
        .onAppear {
            NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                if event.keyCode == 53 { // ESC key
                    WindowManager.shared.hideMainWindowIfUnpinned()
                }
                return event
            }
        }
    }
    
    // MARK: - Header Bar
    private var headerBar: some View {
        HStack(spacing: 8) {
            // Language Picker Capsule
            HStack(spacing: 2) {
                Picker("", selection: $sourceLanguage) {
                    ForEach(Language.allCases) { lang in
                        if lang == .auto {
                            if let detected = detectedLanguage {
                                Text(L10n.autoDetectWithLang(detected.shortName)).tag(lang)
                            } else {
                                Text(L10n.autoDetect).tag(lang)
                            }
                        } else {
                            Text(lang.displayName).tag(lang)
                        }
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(width: 136)
                .id("\(sourceLanguage.id)-\(detectedLanguage?.id ?? "none")-\(langManager.currentLanguage.rawValue)")
                
                Button(action: swapLanguages) {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(.secondary)
                        .frame(width: 20, height: 20)
                        .background(Color.primary.opacity(0.03))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .help(L10n.swapLanguages)
                
                Picker("", selection: $targetLanguage) {
                    ForEach(Language.allCases.filter { $0 != .auto }) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(width: 95)
                .id("\(targetLanguage.id)-\(langManager.currentLanguage.rawValue)")
            }
            .padding(.horizontal, 4)
            .padding(.vertical, 3)
            .background(Color.primary.opacity(0.04))
            .cornerRadius(7)
            
            Spacer(minLength: 8)
            
            // Header Action Buttons (OCR, Append OCR, Pin, Settings)
            HStack(spacing: 5) {
                // 1. OCR Button
                HeaderActionButton(
                    icon: "viewfinder",
                    tooltip: L10n.ocrTooltip(hotkeyManager.ocrShortcut.displayString),
                    action: triggerOCR
                )
                
                // 2. Append OCR Button
                HeaderActionButton(
                    icon: "plus.viewfinder",
                    tooltip: L10n.appendOCRTooltip(hotkeyManager.appendOCRShortcut.displayString),
                    action: triggerAppendOCR
                )
                
                // 3. Pin Toggle
                HeaderActionButton(
                    icon: isPinned ? "pin.fill" : "pin",
                    tooltip: isPinned ? L10n.unpinWindow : L10n.pinWindow,
                    isActive: isPinned,
                    action: {
                        isPinned.toggle()
                        WindowManager.shared.setWindowPinned(isPinned)
                    }
                )
                
                // 4. Settings Button
                HeaderActionButton(
                    icon: "gearshape",
                    tooltip: L10n.preferences,
                    action: { showSettings = true }
                )
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
    }
    
    // MARK: - Source Text Card
    private var sourceCard: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Text(L10n.source)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                
                Spacer()
                
                if !sourceText.isEmpty {
                    HStack(spacing: 4) {
                        CardIconButton(
                            icon: "doc.on.doc",
                            tooltip: L10n.copySource,
                            action: { copyToClipboard(sourceText) }
                        )
                        
                        CardIconButton(
                            icon: "xmark.circle.fill",
                            tooltip: L10n.clear,
                            action: { sourceText = "" }
                        )
                    }
                }
            }
            
            ZStack(alignment: .topLeading) {
                SourceTextView(text: $sourceText, onCommit: triggerTranslate)
                    .frame(minHeight: 80, maxHeight: 150)
                
                if sourceText.isEmpty {
                    Text(L10n.sourcePlaceholder)
                        .font(.system(size: 13))
                        .foregroundColor(Color(NSColor.placeholderTextColor))
                        .padding(.horizontal, 2)
                        .padding(.vertical, 3)
                        .allowsHitTesting(false)
                }
            }
        }
        .padding(11)
        .background(Color(NSColor.controlBackgroundColor).opacity(0.45))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }
    
    // MARK: - Action / Translate Button
    private var translateButton: some View {
        HStack {
            Spacer()
            Button(action: triggerTranslate) {
                HStack(spacing: 5) {
                    if isTranslating {
                        ProgressView()
                            .controlSize(.small)
                        Text(L10n.translating)
                            .font(.system(size: 12, weight: .medium))
                    } else {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11, weight: .medium))
                        Text(L10n.translate)
                            .font(.system(size: 12, weight: .medium))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(
                    LinearGradient(
                        colors: [Color.accentColor, Color.accentColor.opacity(0.88)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .foregroundColor(.white)
                .cornerRadius(14)
                .shadow(color: Color.accentColor.opacity(0.2), radius: 3, x: 0, y: 1.5)
            }
            .buttonStyle(.plain)
            .help(L10n.translateHelp)
            .disabled(sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isTranslating)
            .opacity(sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1.0)
            Spacer()
        }
    }
    
    // MARK: - Result Card
    private var resultCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Text(currentMode == .translate ? L10n.translation : currentMode.title)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)
                    
                    let displayModel = modelName.isEmpty ? providerName : modelName
                    Text(displayModel)
                        .font(.system(size: 9.5, weight: .regular))
                        .foregroundColor(.secondary.opacity(0.75))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Color.primary.opacity(0.04))
                        .cornerRadius(4)
                }
                
                Spacer()
                
                if !translatedText.isEmpty {
                    HStack(spacing: 4) {
                        CardIconButton(
                            icon: "doc.on.doc",
                            tooltip: L10n.copyTranslation,
                            action: { copyToClipboard(translatedText) }
                        )
                        
                        CardIconButton(
                            icon: "arrow.clockwise",
                            tooltip: L10n.retryTranslation,
                            action: triggerTranslate
                        )
                    }
                }
            }
            
            if let err = errorMessage {
                Text(err)
                    .font(.system(size: 12.5))
                    .foregroundColor(.red.opacity(0.9))
                    .padding(.vertical, 6)
            } else if isTranslating && translatedText.isEmpty {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text(L10n.aiTranslating)
                        .font(.system(size: 12.5))
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 16)
            } else if translatedText.isEmpty {
                Text(L10n.resultPlaceholder)
                    .font(.system(size: 12.5))
                    .foregroundColor(.secondary.opacity(0.5))
                    .padding(.vertical, 16)
            } else {
                Text(translatedText)
                    .font(.system(size: 13.5))
                    .textSelection(.enabled)
                    .lineSpacing(4.5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 2)
            }
            
            if let usage = tokenUsage, (!translatedText.isEmpty || isTranslating) {
                Divider()
                    .opacity(0.12)
                
                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "cpu")
                            .font(.system(size: 9.5))
                        Text(L10n.totalTokens(usage.totalTokens))
                            .font(.system(size: 10.5))
                    }
                    .foregroundColor(.secondary.opacity(0.75))
                }
            }
        }
        .padding(11)
        .background(Color.accentColor.opacity(0.035))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.accentColor.opacity(0.12), lineWidth: 1)
        )
    }
    
    // MARK: - Actions
    private func swapLanguages() {
        if sourceLanguage == .auto {
            if let detected = detectedLanguage {
                sourceLanguage = targetLanguage
                targetLanguage = detected
            }
        } else {
            let temp = sourceLanguage
            sourceLanguage = targetLanguage
            targetLanguage = temp
        }
    }
    
    private func triggerTranslate() {
        let trimmed = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        activeTask?.cancel()
        activeTask = nil
        
        isTranslating = true
        errorMessage = nil
        translatedText = ""
        tokenUsage = nil
        
        let config = APIConfig(
            providerName: providerName,
            baseURL: baseURL,
            apiKey: apiKey,
            modelName: modelName,
            temperature: temperature
        )
        
        let effectiveSourceLanguage = (sourceLanguage == .auto && detectedLanguage != nil) ? detectedLanguage! : sourceLanguage
        
        let task = LLMService.shared.translateStream(
            text: trimmed,
            sourceLanguage: effectiveSourceLanguage,
            targetLanguage: targetLanguage,
            mode: currentMode,
            config: config,
            customPrompt: customPrompt,
            onDelta: { delta in
                self.translatedText += delta
            },
            onTokenUsage: { usage in
                self.tokenUsage = usage
            },
            onCompletion: { result in
                self.isTranslating = false
                self.activeTask = nil
                switch result {
                case .success(let payload):
                    if self.translatedText.isEmpty {
                        self.translatedText = payload.fullText
                    }
                    if let serverUsage = payload.usage {
                        self.tokenUsage = serverUsage
                    }
                case .failure(let error):
                    let nsErr = error as NSError
                    if nsErr.code != NSURLErrorCancelled {
                        if self.translatedText.isEmpty {
                            self.errorMessage = L10n.translationError(error.localizedDescription)
                        }
                    }
                }
            }
        )
        
        if task == nil {
            self.isTranslating = false
            self.errorMessage = L10n.invalidBaseURLError
        } else {
            self.activeTask = task
        }
    }
    
    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
    
    private func triggerOCR() {
        WindowManager.shared.recordPreviousApp()
        WindowManager.shared.hideMainWindow()
        ScreenCaptureManager.shared.startCropAndOCR { result in
            WindowManager.shared.activateAndShowMainWindow()
            switch result {
            case .success(let recognizedText):
                let trimmed = recognizedText.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    self.sourceText = trimmed
                    self.autoDetectAndAdjustLanguage(for: trimmed)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                        self.triggerTranslate()
                    }
                }
            case .failure(let error):
                self.errorMessage = L10n.ocrError(error.localizedDescription)
            }
        }
    }
    
    private func triggerAppendOCR() {
        WindowManager.shared.recordPreviousApp()
        WindowManager.shared.hideMainWindow()
        ScreenCaptureManager.shared.startCropAndOCR { result in
            WindowManager.shared.activateAndShowMainWindow()
            switch result {
            case .success(let recognizedText):
                let trimmed = recognizedText.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    self.appendSourceText(trimmed)
                    self.autoDetectAndAdjustLanguage(for: self.sourceText)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                        self.triggerTranslate()
                    }
                }
            case .failure(let error):
                self.errorMessage = L10n.ocrError(error.localizedDescription)
            }
        }
    }
    
    private func appendSourceText(_ newText: String) {
        let trimmedNew = newText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedNew.isEmpty else { return }
        
        let trimmedExisting = self.sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedExisting.isEmpty {
            self.sourceText = trimmedNew
        } else {
            if trimmedExisting.hasSuffix("-") {
                let withoutHyphen = String(trimmedExisting.dropLast())
                self.sourceText = withoutHyphen + trimmedNew
            } else {
                self.sourceText = trimmedExisting + "\n\n" + trimmedNew
            }
        }
    }
    
    private func autoDetectAndAdjustLanguage(for text: String) {
        guard let detected = Language.detect(from: text) else {
            self.detectedLanguage = nil
            return
        }
        
        self.detectedLanguage = detected
        
        // Smart auto-switching target language when source language is .auto
        if sourceLanguage == .auto {
            if detected == .zh && targetLanguage == .zh {
                targetLanguage = .en
            } else if detected != .zh && targetLanguage != .zh {
                targetLanguage = .zh
            }
        }
    }
}

// MARK: - UI Helper Components (Pure UI Styling)

struct HeaderActionButton: View {
    let icon: String
    let tooltip: String
    var isActive: Bool = false
    let action: () -> Void
    
    @State private var isHovered: Bool = false
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(isActive ? .accentColor : (isHovered ? .primary : .secondary))
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isActive ? Color.accentColor.opacity(0.15) : (isHovered ? Color.primary.opacity(0.08) : Color.primary.opacity(0.04)))
                )
        }
        .buttonStyle(.plain)
        .help(tooltip)
        .onHover { isHovered = $0 }
    }
}

struct CardIconButton: View {
    let icon: String
    let tooltip: String
    let action: () -> Void
    
    @State private var isHovered: Bool = false
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(isHovered ? .primary : .secondary.opacity(0.8))
                .frame(width: 20, height: 20)
                .background(
                    RoundedRectangle(cornerRadius: 4)
                        .fill(isHovered ? Color.primary.opacity(0.07) : Color.clear)
                )
        }
        .buttonStyle(.plain)
        .help(tooltip)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Custom Source Text View (Supports Enter to Submit, Shift/Option+Enter for Newline)
struct SourceTextView: NSViewRepresentable {
    @Binding var text: String
    var onCommit: () -> Void
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true

        let contentSize = scrollView.contentSize
        let textView = CustomNSTextView(frame: NSRect(x: 0, y: 0, width: contentSize.width, height: contentSize.height))
        textView.minSize = NSSize(width: 0, height: contentSize.height)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]
        textView.textContainer?.containerSize = NSSize(width: contentSize.width, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true
        textView.textContainerInset = NSSize(width: 0, height: 2)
        
        textView.delegate = context.coordinator
        textView.onCommit = onCommit
        textView.font = NSFont.systemFont(ofSize: 13.5)
        textView.textColor = NSColor.labelColor
        textView.backgroundColor = .clear
        textView.drawsBackground = false
        textView.isRichText = false
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        
        context.coordinator.textView = textView
        scrollView.documentView = textView
        
        DispatchQueue.main.async {
            context.coordinator.focusAndSelectAll()
        }
        
        return scrollView
    }
    
    func updateNSView(_ nsView: NSScrollView, context: Context) {
        guard let textView = nsView.documentView as? CustomNSTextView else { return }
        context.coordinator.parent = self
        context.coordinator.textView = textView
        if textView.string != text {
            let oldRanges = textView.selectedRanges
            textView.string = text
            let nsLength = (text as NSString).length
            let safeRanges = oldRanges.map { value -> NSValue in
                let range = value.rangeValue
                let safeLocation = min(range.location, nsLength)
                let safeLength = min(range.length, max(0, nsLength - safeLocation))
                return NSValue(range: NSRange(location: safeLocation, length: safeLength))
            }
            textView.selectedRanges = safeRanges
        }
        textView.onCommit = onCommit
    }
    
    class Coordinator: NSObject, NSTextViewDelegate {
        var parent: SourceTextView
        weak var textView: CustomNSTextView?
        
        init(_ parent: SourceTextView) {
            self.parent = parent
            super.init()
            
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(handleFocusAndSelect),
                name: .focusAndSelectSourceTextNotification,
                object: nil
            )
            
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(handleWindowDidBecomeKey(_:)),
                name: NSWindow.didBecomeKeyNotification,
                object: nil
            )
        }
        
        deinit {
            NotificationCenter.default.removeObserver(self)
        }
        
        @objc private func handleFocusAndSelect() {
            focusAndSelectAll()
        }
        
        @objc private func handleWindowDidBecomeKey(_ notification: Notification) {
            guard let window = notification.object as? NSWindow,
                  let tv = textView,
                  tv.window == window else {
                return
            }
            focusAndSelectAll()
        }
        
        func focusAndSelectAll() {
            DispatchQueue.main.async { [weak self] in
                guard let self = self, let textView = self.textView else { return }
                guard let window = textView.window ?? WindowManager.shared.mainWindow ?? NSApp.mainWindow else { return }
                
                window.makeFirstResponder(textView)
                if !textView.string.isEmpty {
                    textView.selectAll(nil)
                } else {
                    textView.setSelectedRange(NSRange(location: 0, length: 0))
                }
            }
        }
        
        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            if parent.text != textView.string {
                parent.text = textView.string
            }
        }
    }
}

class CustomNSTextView: NSTextView {
    var onCommit: (() -> Void)?
    
    override func keyDown(with event: NSEvent) {
        // Return key (keyCode 36) or Keypad Enter (keyCode 76)
        if event.keyCode == 36 || event.keyCode == 76 {
            // If IME (Input Method Editor) is active (e.g. Chinese Pinyin composition), delegate to standard NSTextView handling
            if hasMarkedText() {
                super.keyDown(with: event)
                return
            }
            
            // Shift+Enter or Option+Enter inserts newline
            if event.modifierFlags.contains(.shift) || event.modifierFlags.contains(.option) {
                insertNewline(nil)
                return
            }
            
            // Plain Enter or Cmd+Enter triggers commit/translation
            onCommit?()
            return
        }
        
        super.keyDown(with: event)
    }
}

struct TranslationPanelView_Previews: PreviewProvider {
    static var previews: some View {
        TranslationPanelView()
    }
}
