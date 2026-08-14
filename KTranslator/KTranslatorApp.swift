//
//  KTranslatorApp.swift
//  KTranslator
//

import SwiftUI

@main
struct KTranslatorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @ObservedObject private var hotkeyManager = HotkeyManager.shared
    
    var body: some Scene {
        MenuBarExtra("KTranslator", systemImage: "character.bubble") {
            Button("显示翻译界面 (\(hotkeyManager.inputShortcut.displayString))") {
                activateAndShowMainWindow()
            }
            
            Divider()
            
            Button("划词翻译 (\(hotkeyManager.selectionShortcut.displayString))") {
                WindowManager.shared.recordPreviousApp()
                activateAndShowMainWindow()
                SelectionManager.shared.getSelectedText { text in
                    if let text = text, !text.isEmpty {
                        NotificationCenter.default.post(name: .updateSourceTextNotification, object: text, userInfo: ["autoTranslate": true])
                    }
                }
            }
            Button("截图 OCR 翻译 (\(hotkeyManager.ocrShortcut.displayString))") {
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
            
            Button("退出 KTranslator") {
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
