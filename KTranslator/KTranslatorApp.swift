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
    
    var body: some Scene {
        MenuBarExtra("KTranslator", systemImage: "character.bubble") {
            Button(L10n.menuShowWindow(hotkeyManager.inputShortcut.displayString)) {
                activateAndShowMainWindow()
            }
            
            Button(L10n.menuOCRTranslate(hotkeyManager.ocrShortcut.displayString)) {
                WindowManager.shared.recordPreviousApp()
                WindowManager.shared.hideMainWindow()
                ScreenCaptureManager.shared.startCropAndOCR { result in
                    activateAndShowMainWindow()
                    if case .success(let text) = result, !text.isEmpty {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            NotificationCenter.default.post(name: .updateSourceTextNotification, object: text, userInfo: ["autoTranslate": true, "append": false])
                        }
                    }
                }
            }
            
            Button(L10n.menuAppendOCRTranslate(hotkeyManager.appendOCRShortcut.displayString)) {
                WindowManager.shared.recordPreviousApp()
                WindowManager.shared.hideMainWindow()
                ScreenCaptureManager.shared.startCropAndOCR { result in
                    activateAndShowMainWindow()
                    if case .success(let text) = result, !text.isEmpty {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            NotificationCenter.default.post(name: .updateSourceTextNotification, object: text, userInfo: ["autoTranslate": true, "append": true])
                        }
                    }
                }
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

class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Setup persistent NSPanel window
        DispatchQueue.main.async {
            WindowManager.shared.setupMainWindow(rootView: ContentView())
            activateAndShowMainWindow()
        }
        
        // Register Carbon Global System Hotkeys
        HotkeyManager.shared.onOCRTranslate = {
            WindowManager.shared.recordPreviousApp()
            WindowManager.shared.hideMainWindow()
            ScreenCaptureManager.shared.startCropAndOCR { result in
                activateAndShowMainWindow()
                if case .success(let text) = result, !text.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                        NotificationCenter.default.post(name: .updateSourceTextNotification, object: text, userInfo: ["autoTranslate": true, "append": false])
                    }
                }
            }
        }
        
        HotkeyManager.shared.onAppendOCRTranslate = {
            WindowManager.shared.recordPreviousApp()
            WindowManager.shared.hideMainWindow()
            ScreenCaptureManager.shared.startCropAndOCR { result in
                activateAndShowMainWindow()
                if case .success(let text) = result, !text.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                        NotificationCenter.default.post(name: .updateSourceTextNotification, object: text, userInfo: ["autoTranslate": true, "append": true])
                    }
                }
            }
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
