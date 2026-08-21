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
    
    var body: some Scene {
        MenuBarExtra("KTranslator", systemImage: "character.bubble") {
            Button(L10n.menuShowWindow(hotkeyManager.inputShortcut.displayString)) {
                activateAndShowMainWindow()
            }
            
            Divider()
            
            Button(L10n.menuSelectionTranslate(hotkeyManager.selectionShortcut.displayString)) {
                WindowManager.shared.recordPreviousApp()
                activateAndShowMainWindow()
                SelectionManager.shared.getSelectedText { text in
                    if let text = text, !text.isEmpty {
                        NotificationCenter.default.post(name: .updateSourceTextNotification, object: text, userInfo: ["autoTranslate": true])
                    }
                }
            }
            Button(L10n.menuOCRTranslate(hotkeyManager.ocrShortcut.displayString)) {
                WindowManager.shared.recordPreviousApp()
                WindowManager.shared.hideMainWindow()
                ScreenCaptureManager.shared.startCropAndOCR { result in
                    activateAndShowMainWindow()
                    if case .success(let text) = result, !text.isEmpty {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            NotificationCenter.default.post(name: .updateSourceTextNotification, object: text, userInfo: ["autoTranslate": true])
                        }
                    }
                }
            }
            
            Divider()
            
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
        HotkeyManager.shared.onSelectionTranslate = {
            WindowManager.shared.recordPreviousApp()
            SelectionManager.shared.getSelectedText { text in
                activateAndShowMainWindow()
                if let text = text, !text.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                        NotificationCenter.default.post(name: .updateSourceTextNotification, object: text, userInfo: ["autoTranslate": true])
                    }
                }
            }
        }
        
        HotkeyManager.shared.onOCRTranslate = {
            WindowManager.shared.recordPreviousApp()
            WindowManager.shared.hideMainWindow()
            ScreenCaptureManager.shared.startCropAndOCR { result in
                activateAndShowMainWindow()
                if case .success(let text) = result, !text.isEmpty {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                        NotificationCenter.default.post(name: .updateSourceTextNotification, object: text, userInfo: ["autoTranslate": true])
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
