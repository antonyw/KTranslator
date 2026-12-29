//
//  KTranslatorApp.swift
//  KTranslator
//

import SwiftUI

@main
struct KTranslatorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @ObservedObject private var langManager = LanguageManager.shared
    @ObservedObject private var hotkeyManager = HotkeyManager.shared
    @ObservedObject private var providerManager = LLMProviderManager.shared
    @AppStorage(TranslationStyle.storageKey) private var translationStyleRaw: String = TranslationStyle.balanced.rawValue
    
    var body: some Scene {
        MenuBarExtra("KTranslator", systemImage: "character.bubble") {
            Button(L10n.menuShowWindow(hotkeyManager.inputShortcut.displayString)) {
                activateAndShowMainWindow()
            }
            
            Button(L10n.menuClipboardTranslate(hotkeyManager.clipboardShortcut.displayString)) {
                triggerClipboardTranslate()
            }
            
            Button(L10n.menuOCRTranslate(hotkeyManager.ocrShortcut.displayString)) {
                triggerOCRTranslate(append: false)
            }
            
            Button(L10n.menuAppendOCRTranslate(hotkeyManager.appendOCRShortcut.displayString)) {
                triggerOCRTranslate(append: true)
            }
            
            Divider()
            
            if !providerManager.availableProviders.isEmpty {
                Menu(L10n.menuModelWithCurrent(providerManager.currentDisplayModelTitle)) {
                    ForEach(providerManager.availableProviders) { item in
                        Button(action: {
                            providerManager.switchToProvider(id: item.id)
                        }) {
                            if item.id == providerManager.activeProviderName {
                                Label(item.displayTitle, systemImage: "checkmark")
                            } else {
                                Text(item.displayTitle)
                            }
                        }
                    }
                }
            }
            
            let currentStyle = TranslationStyle.fromStorage(translationStyleRaw)
            Menu(L10n.menuTranslationStyleWithCurrent(currentStyle.shortTitle)) {
                ForEach(TranslationStyle.allCases) { style in
                    Button(action: {
                        translationStyleRaw = style.rawValue
                    }) {
                        if style == currentStyle {
                            Label(style.title, systemImage: "checkmark")
                        } else {
                            Text(style.title)
                        }
                    }
                }
            }
            
            Divider()
            
            Button(L10n.menuPreferences) {
                activateAndShowMainWindow()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    NotificationCenter.default.post(name: .openSettingsNotification, object: nil)
                }
            }
            
            Button(L10n.menuQuit) {
                NSApplication.shared.terminate(nil)
            }
        }
    }
}

/// Activates the app and brings the main window to front
@MainActor
func activateAndShowMainWindow() {
    WindowManager.shared.activateAndShowMainWindow()
}

/// Activates the main window, reads text from clipboard, and triggers translation
@MainActor
func triggerClipboardTranslate() {
    WindowManager.shared.recordPreviousApp()
    activateAndShowMainWindow()
    if let clipboardText = NSPasteboard.general.string(forType: .string) {
        let trimmed = clipboardText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                NotificationCenter.default.post(
                    name: .updateSourceTextNotification,
                    object: trimmed,
                    userInfo: ["autoTranslate": true, "append": false]
                )
            }
        }
    }
}

/// Captures a screen region, immediately pulls up the translation window, and translates recognized OCR text
@MainActor
func triggerOCRTranslate(append: Bool) {
    WindowManager.shared.recordPreviousApp()
    WindowManager.shared.hideMainWindowForCapture()
    ScreenCaptureManager.shared.startCropAndOCR(
        onCaptureSuccess: {
            activateAndShowMainWindow()
        },
        completion: { result in
            activateAndShowMainWindow()
            if case .success(let text) = result, !text.isEmpty {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    NotificationCenter.default.post(
                        name: .updateSourceTextNotification,
                        object: text,
                        userInfo: ["autoTranslate": true, "append": append]
                    )
                }
            }
        }
    )
}

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Setup persistent NSPanel window synchronously so it is immediately ready for global hotkeys
        WindowManager.shared.setupMainWindow(rootView: ContentView())
        activateAndShowMainWindow()
        
        // Pre-warm Vision / ANE OCR models in the background to avoid cold-start lag on first screenshot
        OCRService.shared.warmup()
        
        // Register Carbon Global System Hotkeys
        HotkeyManager.shared.onOCRTranslate = {
            triggerOCRTranslate(append: false)
        }
        
        HotkeyManager.shared.onAppendOCRTranslate = {
            triggerOCRTranslate(append: true)
        }
        
        HotkeyManager.shared.onClipboardTranslate = {
            triggerClipboardTranslate()
        }
        
        HotkeyManager.shared.onInputTranslate = {
            WindowManager.shared.toggleMainWindow()
        }
        
        HotkeyManager.shared.registerGlobalHotkeys()
    }
    
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        sender.orderOut(nil)
        return false
    }
}
