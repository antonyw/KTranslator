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
    @AppStorage(TranslationStyle.storageKey) private var translationStyleRaw: String = TranslationStyle.balanced.rawValue
    
    private var currentTranslationStyle: TranslationStyle {
        TranslationStyle.fromStorage(translationStyleRaw)
    }
    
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
    
    // Contextual English Word & Phrase Lookup State
    @State private var detectedPhrases: [DetectedPhrase] = []
    @State private var phrasesSourceSnapshot: String = ""
    @State private var pendingSelection: WordSelectionContext? = nil
    @State private var selectedWordContext: WordSelectionContext? = nil
    @State private var wordLookupResult: WordLookupResult? = nil
    @State private var wordLookupUsage: TokenUsage? = nil
    @State private var wordLookupFromCache: Bool = false
    @State private var wordLookupCache: [String: WordLookupResult] = [:]
    @State private var isLookingUpWord: Bool = false
    @State private var wordLookupError: String? = nil
    @State private var activeWordTask: URLSessionDataTask? = nil
    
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
                    
                    // Contextual Word Lookup Card (appears when an English word in sentence is selected)
                    if let wordContext = selectedWordContext {
                        wordLookupCard(for: wordContext)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                    
                    // Action / Translate Bar
                    translateButton
                    
                    // Result Card
                    resultCard
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .animation(.easeInOut(duration: 0.18), value: selectedWordContext != nil)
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
            if newValue != self.phrasesSourceSnapshot {
                self.detectedPhrases = []
                self.phrasesSourceSnapshot = ""
            }
            if let pending = self.pendingSelection, pending.sentence != newValue {
                self.pendingSelection = nil
            }
            if let currentWordCtx = self.selectedWordContext, currentWordCtx.sentence != newValue {
                self.clearWordLookup()
            }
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
            HStack(spacing: 6) {
                Text(L10n.source)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.secondary)
                
                if EnglishWordAnalyzer.hasEnglishSentenceContext(sourceText) {
                    let hasPhrases = !detectedPhrases.isEmpty
                    HStack(spacing: 3) {
                        Image(systemName: hasPhrases ? "sparkles.rectangle.stack" : "text.book.closed")
                            .font(.system(size: 9))
                        Text(hasPhrases ? L10n.wordLookupHintWithPhrases : L10n.wordLookupHint)
                            .font(.system(size: 9.5))
                            .lineLimit(1)
                    }
                    .foregroundColor(hasPhrases ? Color.teal : .secondary.opacity(0.75))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(hasPhrases ? Color.teal.opacity(0.10) : Color.primary.opacity(0.04))
                    .cornerRadius(4)
                }
                
                Spacer(minLength: 4)
                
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
                            action: {
                                sourceText = ""
                                detectedPhrases = []
                                phrasesSourceSnapshot = ""
                                pendingSelection = nil
                                clearWordLookup()
                            }
                        )
                    }
                }
            }
            
            ZStack(alignment: .topLeading) {
                SourceTextView(
                    text: $sourceText,
                    highlightedRange: pendingSelection?.range ?? selectedWordContext?.range,
                    detectedPhrases: detectedPhrases,
                    onCommit: triggerTranslate,
                    onSelectionChanged: { ctx in
                        withAnimation(.easeInOut(duration: 0.14)) {
                            self.pendingSelection = ctx
                        }
                    },
                    onConfirmPendingLookup: {
                        if let pending = self.pendingSelection {
                            self.confirmWordLookup(pending)
                        }
                    }
                )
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
            
            if let pending = pendingSelection {
                pendingLookupBar(for: pending)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(11)
        .background(Color(NSColor.controlBackgroundColor).opacity(0.45))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.primary.opacity(0.06), lineWidth: 1)
        )
        .animation(.easeInOut(duration: 0.15), value: pendingSelection != nil)
    }
    
    // MARK: - Plan B Inline Pending Lookup Confirmation Bar
    private func pendingLookupBar(for pending: WordSelectionContext) -> some View {
        let isCached = wordLookupCache[wordLookupCacheKey(for: pending)] != nil
        let badgeColor: Color = pending.isPhrase ? .teal : .accentColor
        
        return HStack(spacing: 6) {
            Text(pending.isPhrase ? L10n.wordLookupPhraseBadge : L10n.wordLookupWordBadge)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundColor(badgeColor)
                .padding(.horizontal, 5)
                .padding(.vertical, 1.5)
                .background(badgeColor.opacity(0.14))
                .cornerRadius(4)
            
            Text("“\(pending.word)”")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundColor(.primary)
                .lineLimit(1)
                .truncationMode(.tail)
            
            if pending.isPhrase,
               let clickedWord = pending.clickedWord,
               let clickedRange = pending.clickedWordRange {
                Button(action: {
                    if let singleCtx = EnglishWordAnalyzer.extractSelection(
                        in: pending.sentence,
                        selectedRange: clickedRange,
                        allowZeroLengthAtCursor: false,
                        detectedPhrases: [],
                        preferDetectedPhrase: false
                    ) {
                        withAnimation(.easeInOut(duration: 0.14)) {
                            self.pendingSelection = singleCtx
                        }
                    }
                }) {
                    Text(L10n.wordLookupOnlyWord(clickedWord))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .padding(.horizontal, 5.5)
                        .padding(.vertical, 2)
                        .background(Color.primary.opacity(0.06))
                        .cornerRadius(4)
                }
                .buttonStyle(.plain)
            }
            
            Spacer(minLength: 4)
            
            Button(action: {
                confirmWordLookup(pending)
            }) {
                HStack(spacing: 3.5) {
                    Image(systemName: isCached ? "bolt.fill" : "sparkles")
                        .font(.system(size: 9.5, weight: .semibold))
                    Text(isCached ? L10n.wordLookupCachedAction : L10n.wordLookupAction)
                        .font(.system(size: 10.5, weight: .semibold))
                        .lineLimit(1)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(badgeColor)
                .cornerRadius(5)
            }
            .buttonStyle(.plain)
            
            CardIconButton(
                icon: "xmark.circle.fill",
                tooltip: L10n.wordLookupClose,
                action: {
                    withAnimation(.easeInOut(duration: 0.14)) {
                        pendingSelection = nil
                    }
                }
            )
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(badgeColor.opacity(0.06))
        .cornerRadius(7)
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(badgeColor.opacity(0.22), lineWidth: 1)
        )
    }
    
    // MARK: - Contextual Word Lookup Card
    private func wordLookupCard(for context: WordSelectionContext) -> some View {
        let displayPOS = wordLookupResult?.contextPOS ?? context.localPOS ?? ""
        let displayPOSLabel = wordLookupResult?.contextPOSLabel ?? context.localPOSLabel ?? ""
        let displayLemma = wordLookupResult?.lemma ?? context.localLemma ?? context.word.lowercased()
        let showLemmaBadge = !displayLemma.isEmpty && displayLemma.lowercased() != context.word.lowercased()
        
        return VStack(alignment: .leading, spacing: 9) {
            // 1. Header: Word + Lemma + Phonetic + Context POS Badge + Actions
            HStack(alignment: .center, spacing: 7) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(context.word)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.primary)
                    
                    if showLemmaBadge {
                        Text("\(L10n.wordLookupLemmaPrefix) \(displayLemma)")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(Color.primary.opacity(0.06))
                            .cornerRadius(4)
                    }
                    
                    if let phonetic = wordLookupResult?.phonetic, !phonetic.isEmpty {
                        Text(phonetic)
                            .font(.system(size: 11.5, design: .monospaced))
                            .foregroundColor(.secondary)
                    }
                }
                
                if !displayPOS.isEmpty {
                    HStack(spacing: 3.5) {
                        Image(systemName: "scope")
                            .font(.system(size: 9.5, weight: .bold))
                        Text("\(L10n.wordLookupContextBadge): \(displayPOS) \(displayPOSLabel)")
                            .font(.system(size: 10.5, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(posAccentColor(for: displayPOS))
                    .cornerRadius(5)
                }
                
                Spacer(minLength: 4)
                
                HStack(spacing: 4) {
                    CardIconButton(
                        icon: "arrow.clockwise",
                        tooltip: L10n.wordLookupRetry,
                        action: { triggerWordLookup(context, forceRefresh: true) }
                    )
                    
                    CardIconButton(
                        icon: "xmark.circle.fill",
                        tooltip: L10n.wordLookupClose,
                        action: clearWordLookup
                    )
                }
            }
            
            // 2. Body: Loading / Error / Contextual Meaning + Full POS Comparison
            if let err = wordLookupError {
                Text(err)
                    .font(.system(size: 12))
                    .foregroundColor(.red.opacity(0.9))
                    .padding(.vertical, 4)
            } else if isLookingUpWord && wordLookupResult == nil {
                HStack(spacing: 8) {
                    ProgressView()
                        .controlSize(.small)
                    Text(L10n.wordLookupAnalyzing)
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .padding(.vertical, 6)
            } else if let result = wordLookupResult {
                // Contextual Meaning Banner
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundColor(posAccentColor(for: result.contextPOS))
                        Text("\(L10n.wordLookupContextMeaningLabel)：")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundColor(.secondary)
                        Text(result.contextMeaning)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.primary)
                            .textSelection(.enabled)
                    }
                    
                    if !result.contextExplanation.isEmpty {
                        Text(result.contextExplanation)
                            .font(.system(size: 11))
                            .foregroundColor(.secondary.opacity(0.9))
                            .padding(.leading, 16)
                    }
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(posAccentColor(for: result.contextPOS).opacity(0.10))
                .cornerRadius(7)
                .overlay(
                    RoundedRectangle(cornerRadius: 7)
                        .stroke(posAccentColor(for: result.contextPOS).opacity(0.28), lineWidth: 1)
                )
                
                // All Meanings Grouped by Part of Speech (Highlighting Noun vs Verb, etc.) or Common Phrase Meanings
                VStack(alignment: .leading, spacing: 5) {
                    Text(context.isPhrase ? L10n.wordLookupPhraseMeaningsLabel : L10n.wordLookupAllMeaningsLabel)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(.secondary)
                        .padding(.top, 2)
                    
                    ForEach(result.groups) { group in
                        meaningGroupRow(group)
                    }
                }
                
                if wordLookupFromCache || wordLookupUsage != nil {
                    Divider()
                        .opacity(0.12)
                    
                    HStack {
                        Spacer()
                        if wordLookupFromCache {
                            HStack(spacing: 3.5) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 9))
                                Text(L10n.wordLookupCacheHitBadge)
                                    .font(.system(size: 10))
                            }
                            .foregroundColor(.teal.opacity(0.85))
                        } else if let usage = wordLookupUsage {
                            HStack(spacing: 3.5) {
                                Image(systemName: "cpu")
                                    .font(.system(size: 9))
                                Text(L10n.totalTokens(usage.totalTokens))
                                    .font(.system(size: 10))
                            }
                            .foregroundColor(.secondary.opacity(0.75))
                        }
                    }
                }
            }
        }
        .padding(11)
        .background(Color(NSColor.controlBackgroundColor).opacity(0.65))
        .cornerRadius(10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.accentColor.opacity(0.25), lineWidth: 1)
        )
    }
    
    private func meaningGroupRow(_ group: WordLookupResult.MeaningGroup) -> some View {
        let isCurrentPOS = group.isContextPOS
        let accent = posAccentColor(for: group.pos)
        
        return HStack(alignment: .top, spacing: 8) {
            // POS Badge Column
            HStack(spacing: 3) {
                if isCurrentPOS {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 9.5))
                }
                Text("\(group.pos) \(group.posLabel)")
                    .font(.system(size: 11, weight: isCurrentPOS ? .bold : .semibold))
            }
            .foregroundColor(isCurrentPOS ? .white : .secondary)
            .padding(.horizontal, 6.5)
            .padding(.vertical, 3)
            .frame(minWidth: 68, alignment: .center)
            .background(isCurrentPOS ? accent : Color.primary.opacity(0.06))
            .cornerRadius(5)
            
            // Senses List Column
            VStack(alignment: .leading, spacing: 4) {
                ForEach(group.senses) { sense in
                    let isHighlightedSense = isCurrentPOS && sense.isContextSense
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(isHighlightedSense ? "★" : "•")
                            .font(.system(size: isHighlightedSense ? 10.5 : 11, weight: .bold))
                            .foregroundColor(isHighlightedSense ? accent : .secondary.opacity(0.6))
                        
                        Text(sense.meaning)
                            .font(.system(size: 12, weight: isHighlightedSense ? .semibold : .regular))
                            .foregroundColor(isHighlightedSense ? .primary : .secondary)
                            .textSelection(.enabled)
                        
                        if isHighlightedSense {
                            Text(L10n.wordLookupCurrentSenseBadge)
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundColor(accent)
                                .padding(.horizontal, 4.5)
                                .padding(.vertical, 1)
                                .background(accent.opacity(0.14))
                                .cornerRadius(3.5)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(isCurrentPOS ? accent.opacity(0.07) : Color.primary.opacity(0.025))
        .cornerRadius(7)
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(isCurrentPOS ? accent.opacity(0.32) : Color.primary.opacity(0.04), lineWidth: 1)
        )
    }
    
    /// Distinct visual color coding for Phrase (phr./idiom), Verb (v.), Noun (n.), and other POS
    private func posAccentColor(for pos: String) -> Color {
        let lower = pos.lowercased()
        if lower.contains("phr") || lower.contains("idiom") {
            return Color.teal
        } else if lower.hasPrefix("v") {
            return Color.blue
        } else if lower.hasPrefix("n") {
            return Color.teal
        } else if lower.hasPrefix("adj") {
            return Color.purple
        } else if lower.hasPrefix("adv") {
            return Color.orange
        }
        return Color.accentColor
    }
    
    // MARK: - Action / Translate Button
    private var translateButton: some View {
        HStack(spacing: 8) {
            if currentMode == .translate {
                translationStyleSwitcher
                Spacer(minLength: 6)
            } else {
                Spacer()
            }
            
            Button(action: triggerTranslate) {
                HStack(spacing: 5) {
                    if isTranslating {
                        ProgressView()
                            .controlSize(.small)
                        Text(L10n.translating)
                            .font(.system(size: 12, weight: .medium))
                            .lineLimit(1)
                    } else {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11, weight: .medium))
                        Text(L10n.translate)
                            .font(.system(size: 12, weight: .medium))
                            .lineLimit(1)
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
            
            if currentMode != .translate {
                Spacer()
            }
        }
    }
    
    private var translationStyleSwitcher: some View {
        HStack(spacing: 6) {
            Text(L10n.translationStyleLabel)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundColor(.secondary)
                .lineLimit(1)
            
            HStack(spacing: 2) {
                ForEach(TranslationStyle.allCases) { style in
                    StyleSegmentButton(
                        title: style.shortTitle,
                        tooltip: style.description,
                        isSelected: currentTranslationStyle == style,
                        action: { selectTranslationStyle(style) }
                    )
                }
            }
            .padding(2.5)
            .background(Color.primary.opacity(0.05))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.primary.opacity(0.06), lineWidth: 1)
            )
        }
    }
    
    private func selectTranslationStyle(_ style: TranslationStyle) {
        guard currentTranslationStyle != style else { return }
        withAnimation(.easeInOut(duration: 0.15)) {
            translationStyleRaw = style.rawValue
        }
        let hasSource = !sourceText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if hasSource && (!translatedText.isEmpty || isTranslating) {
            triggerTranslate()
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
        detectedPhrases = []
        phrasesSourceSnapshot = ""
        
        let config = APIConfig(
            providerName: providerName,
            baseURL: baseURL,
            apiKey: apiKey,
            modelName: modelName,
            temperature: temperature
        )
        
        let effectiveSourceLanguage = (sourceLanguage == .auto && detectedLanguage != nil) ? detectedLanguage! : sourceLanguage
        let shouldExtractPhrases = (currentMode == .translate) && EnglishWordAnalyzer.hasEnglishSentenceContext(trimmed)
        let sourceSnapshot = sourceText
        
        let task = LLMService.shared.translateStream(
            text: trimmed,
            sourceLanguage: effectiveSourceLanguage,
            targetLanguage: targetLanguage,
            mode: currentMode,
            translationStyle: currentTranslationStyle,
            config: config,
            customPrompt: customPrompt,
            extractEnglishPhrases: shouldExtractPhrases,
            onDelta: { delta in
                self.translatedText += delta
            },
            onPhrasesExtracted: { rawPhrases in
                guard self.sourceText.trimmingCharacters(in: .whitespacesAndNewlines) == trimmed else { return }
                let targetText = self.sourceText.isEmpty ? sourceSnapshot : self.sourceText
                let matched = EnglishWordAnalyzer.matchPhrasesInSource(phrases: rawPhrases, sourceText: targetText)
                self.detectedPhrases = matched
                self.phrasesSourceSnapshot = targetText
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
        WindowManager.shared.hideMainWindowForCapture()
        ScreenCaptureManager.shared.startCropAndOCR(
            onCaptureSuccess: {
                WindowManager.shared.activateAndShowMainWindow()
            },
            onCancel: {
                WindowManager.shared.activateAndShowMainWindow()
            },
            completion: { result in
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
        )
    }
    
    private func triggerAppendOCR() {
        WindowManager.shared.recordPreviousApp()
        WindowManager.shared.hideMainWindowForCapture()
        ScreenCaptureManager.shared.startCropAndOCR(
            onCaptureSuccess: {
                WindowManager.shared.activateAndShowMainWindow()
            },
            onCancel: {
                WindowManager.shared.activateAndShowMainWindow()
            },
            completion: { result in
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
        )
    }
    
    private func appendSourceText(_ newText: String) {
        let trimmedNew = newText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedNew.isEmpty else { return }
        
        let trimmedExisting = self.sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedExisting.isEmpty {
            self.sourceText = trimmedNew
        } else {
            self.sourceText = SmartTextProcessor.smartMerge(previousText: trimmedExisting, nextText: trimmedNew)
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
    
    // MARK: - Contextual Word & Phrase Lookup Actions
    private func wordLookupCacheKey(for context: WordSelectionContext) -> String {
        "\(context.sentence)|\(context.range.location)|\(context.range.length)|\(context.word.lowercased())"
    }
    
    private func confirmWordLookup(_ context: WordSelectionContext) {
        let key = wordLookupCacheKey(for: context)
        if let cached = wordLookupCache[key] {
            activeWordTask?.cancel()
            activeWordTask = nil
            pendingSelection = nil
            selectedWordContext = context
            wordLookupResult = cached
            wordLookupUsage = nil
            wordLookupFromCache = true
            wordLookupError = nil
            isLookingUpWord = false
            return
        }
        
        pendingSelection = nil
        triggerWordLookup(context, forceRefresh: false)
    }
    
    private func triggerWordLookup(_ context: WordSelectionContext, forceRefresh: Bool = false) {
        let key = wordLookupCacheKey(for: context)
        if !forceRefresh, let cached = wordLookupCache[key] {
            activeWordTask?.cancel()
            activeWordTask = nil
            selectedWordContext = context
            wordLookupResult = cached
            wordLookupUsage = nil
            wordLookupFromCache = true
            wordLookupError = nil
            isLookingUpWord = false
            return
        }
        
        activeWordTask?.cancel()
        activeWordTask = nil
        
        selectedWordContext = context
        wordLookupResult = nil
        wordLookupUsage = nil
        wordLookupFromCache = false
        wordLookupError = nil
        isLookingUpWord = true
        
        let config = APIConfig(
            providerName: providerName,
            baseURL: baseURL,
            apiKey: apiKey,
            modelName: modelName,
            temperature: temperature
        )
        
        let task = LLMService.shared.lookupWordInContext(
            context: context,
            config: config,
            onCompletion: { result in
                self.isLookingUpWord = false
                self.activeWordTask = nil
                switch result {
                case .success(let payload):
                    self.wordLookupResult = payload.result
                    self.wordLookupUsage = payload.usage
                    self.wordLookupFromCache = false
                    if self.wordLookupCache.count >= 50 {
                        self.wordLookupCache.removeAll()
                    }
                    self.wordLookupCache[key] = payload.result
                case .failure(let error):
                    let nsErr = error as NSError
                    if nsErr.code != NSURLErrorCancelled {
                        self.wordLookupError = L10n.translationError(error.localizedDescription)
                    }
                }
            }
        )
        
        if task == nil {
            self.isLookingUpWord = false
            self.wordLookupError = L10n.invalidBaseURLError
        } else {
            self.activeWordTask = task
        }
    }
    
    private func clearWordLookup() {
        activeWordTask?.cancel()
        activeWordTask = nil
        isLookingUpWord = false
        wordLookupError = nil
        wordLookupResult = nil
        wordLookupUsage = nil
        wordLookupFromCache = false
        selectedWordContext = nil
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

struct StyleSegmentButton: View {
    let title: String
    let tooltip: String
    let isSelected: Bool
    let action: () -> Void
    
    @State private var isHovered: Bool = false
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                .lineLimit(1)
                .foregroundColor(isSelected ? .accentColor : (isHovered ? .primary : .secondary))
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isSelected ? Color.accentColor.opacity(0.15) : (isHovered ? Color.primary.opacity(0.05) : Color.clear))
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

// MARK: - Custom Source Text View (Supports Enter to Submit, Shift/Option+Enter for Newline, Hover Phrase Boxes, and Contextual Selection)
struct SourceTextView: NSViewRepresentable {
    @Binding var text: String
    var highlightedRange: NSRange? = nil
    var detectedPhrases: [DetectedPhrase] = []
    var onCommit: () -> Void
    var onSelectionChanged: ((WordSelectionContext?) -> Void)? = nil
    var onConfirmPendingLookup: (() -> Void)? = nil
    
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
        textView.onSelectionChanged = onSelectionChanged
        textView.onConfirmPendingLookup = onConfirmPendingLookup
        textView.detectedPhrases = detectedPhrases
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
            textView.clearHoverState()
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
        if textView.detectedPhrases != detectedPhrases {
            textView.detectedPhrases = detectedPhrases
            textView.needsDisplay = true
        }
        textView.onCommit = onCommit
        textView.onSelectionChanged = onSelectionChanged
        textView.onConfirmPendingLookup = onConfirmPendingLookup
        textView.applyWordHighlight(range: highlightedRange)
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
    var onSelectionChanged: ((WordSelectionContext?) -> Void)?
    var onConfirmPendingLookup: (() -> Void)?
    var detectedPhrases: [DetectedPhrase] = []
    
    private var lastHighlightedRange: NSRange?
    private var hoverTrackingArea: NSTrackingArea?
    private var hoveredRange: NSRange?
    private var hoveredIsPhrase: Bool = false
    
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = hoverTrackingArea {
            removeTrackingArea(existing)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseMoved, .mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        hoverTrackingArea = area
    }
    
    func clearHoverState() {
        if hoveredRange != nil || hoveredIsPhrase {
            hoveredRange = nil
            hoveredIsPhrase = false
            needsDisplay = true
        }
    }
    
    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        guard let layoutManager = self.layoutManager,
              let textContainer = self.textContainer,
              !self.string.isEmpty else {
            clearHoverState()
            return
        }
        
        let windowPoint = event.locationInWindow
        let localPoint = convert(windowPoint, from: nil)
        let origin = textContainerOrigin
        let containerPoint = NSPoint(x: localPoint.x - origin.x, y: localPoint.y - origin.y)
        
        var fraction: CGFloat = 0
        let glyphIndex = layoutManager.glyphIndex(for: containerPoint, in: textContainer, fractionOfDistanceThroughGlyph: &fraction)
        guard glyphIndex < layoutManager.numberOfGlyphs else {
            clearHoverState()
            return
        }
        
        let glyphRect = layoutManager.boundingRect(forGlyphRange: NSRange(location: glyphIndex, length: 1), in: textContainer)
        guard glyphRect.insetBy(dx: -2, dy: -2).contains(containerPoint) else {
            clearHoverState()
            return
        }
        
        let charIndex = layoutManager.characterIndexForGlyph(at: glyphIndex)
        if let target = EnglishWordAnalyzer.hoveredTarget(at: charIndex, in: self.string, detectedPhrases: detectedPhrases) {
            if hoveredRange != target.range || hoveredIsPhrase != target.isPhrase {
                hoveredRange = target.range
                hoveredIsPhrase = target.isPhrase
                needsDisplay = true
            }
        } else {
            clearHoverState()
        }
    }
    
    override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        clearHoverState()
    }
    
    override func drawBackground(in rect: NSRect) {
        super.drawBackground(in: rect)
        
        guard let hRange = hoveredRange,
              let layoutManager = self.layoutManager,
              let textContainer = self.textContainer else {
            return
        }
        
        let textLength = (self.string as NSString).length
        guard hRange.location != NSNotFound,
              hRange.length > 0,
              NSMaxRange(hRange) <= textLength else {
            return
        }
        
        let glyphRange = layoutManager.glyphRange(forCharacterRange: hRange, actualCharacterRange: nil)
        guard glyphRange.length > 0 else { return }
        
        let origin = textContainerOrigin
        let fillColor: NSColor = hoveredIsPhrase
            ? NSColor.systemTeal.withAlphaComponent(0.15)
            : NSColor.controlAccentColor.withAlphaComponent(0.08)
        let strokeColor: NSColor = hoveredIsPhrase
            ? NSColor.systemTeal.withAlphaComponent(0.70)
            : NSColor.controlAccentColor.withAlphaComponent(0.32)
        let lineWidth: CGFloat = hoveredIsPhrase ? 1.1 : 0.8
        
        layoutManager.enumerateEnclosingRects(
            forGlyphRange: glyphRange,
            withinSelectedGlyphRange: NSRange(location: NSNotFound, length: 0),
            in: textContainer
        ) { enclosingRect, _ in
            var drawRect = enclosingRect.offsetBy(dx: origin.x, dy: origin.y)
            drawRect = drawRect.insetBy(dx: -2, dy: 0.5)
            let path = NSBezierPath(roundedRect: drawRect, xRadius: 4, yRadius: 4)
            fillColor.setFill()
            path.fill()
            strokeColor.setStroke()
            path.lineWidth = lineWidth
            path.stroke()
        }
    }
    
    func applyWordHighlight(range: NSRange?) {
        guard lastHighlightedRange != range else { return }
        lastHighlightedRange = range
        
        guard let layoutManager = self.layoutManager else { return }
        let fullRange = NSRange(location: 0, length: (self.string as NSString).length)
        layoutManager.removeTemporaryAttribute(.backgroundColor, forCharacterRange: fullRange)
        layoutManager.removeTemporaryAttribute(.underlineStyle, forCharacterRange: fullRange)
        layoutManager.removeTemporaryAttribute(.underlineColor, forCharacterRange: fullRange)
        
        if let targetRange = range,
           targetRange.location != NSNotFound,
           targetRange.location + targetRange.length <= fullRange.length {
            layoutManager.addTemporaryAttributes([
                .backgroundColor: NSColor.controlAccentColor.withAlphaComponent(0.18),
                .underlineStyle: NSUnderlineStyle.single.rawValue,
                .underlineColor: NSColor.controlAccentColor
            ], forCharacterRange: targetRange)
        }
    }
    
    override func mouseDown(with event: NSEvent) {
        let isOptionClick = event.modifierFlags.contains(.option)
        let clickCount = event.clickCount
        
        // Standard NSTextView mouseDown tracks double-click and drag-selection synchronously until mouseUp
        super.mouseDown(with: event)
        
        let currentRange = self.selectedRange()
        
        // Never trigger LLM automatically. Update pending inline selection bar on:
        // 1. Double-click or Option+click (snaps to containing detected phrase if present)
        // 2. Manual drag-selection of 1...6 words (respects exact manual range)
        // Plain single-click clears pending selection and remains normal cursor placement for editing.
        if clickCount == 2 || isOptionClick {
            if let ctx = EnglishWordAnalyzer.extractSelection(
                in: self.string,
                selectedRange: currentRange,
                allowZeroLengthAtCursor: isOptionClick,
                detectedPhrases: detectedPhrases,
                preferDetectedPhrase: true
            ) {
                if self.selectedRange() != ctx.range {
                    self.setSelectedRange(ctx.range)
                }
                self.onSelectionChanged?(ctx)
            } else {
                self.onSelectionChanged?(nil)
            }
        } else if clickCount == 1 && currentRange.length > 0 {
            if let ctx = EnglishWordAnalyzer.extractSelection(
                in: self.string,
                selectedRange: currentRange,
                allowZeroLengthAtCursor: false,
                detectedPhrases: detectedPhrases,
                preferDetectedPhrase: false
            ) {
                if self.selectedRange() != ctx.range {
                    self.setSelectedRange(ctx.range)
                }
                self.onSelectionChanged?(ctx)
            } else {
                self.onSelectionChanged?(nil)
            }
        } else {
            self.onSelectionChanged?(nil)
        }
    }
    
    override func keyDown(with event: NSEvent) {
        // Cmd+D confirms the pending inline lookup if active
        if event.modifierFlags.contains(.command),
           event.charactersIgnoringModifiers?.lowercased() == "d" {
            onConfirmPendingLookup?()
            return
        }
        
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
