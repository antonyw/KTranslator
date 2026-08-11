//
//  SelectionManager.swift
//  KTranslator
//

import AppKit
import ApplicationServices

class SelectionManager {
    static let shared = SelectionManager()
    
    private init() {}
    
    /// Gets selected text from currently active application using Accessibility API or Clipboard simulation
    func getSelectedText(completion: @escaping (String?) -> Void) {
        // Try Accessibility API first
        if let axText = getSelectedTextViaAccessibility(), !axText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            completion(axText)
            return
        }
        
        // Fallback: Simulate Cmd+C
        getSelectedTextViaClipboard(completion: completion)
    }
    
    // MARK: - Accessibility API Method
    private func getSelectedTextViaAccessibility() -> String? {
        let systemWideElement = AXUIElementCreateSystemWide()
        var focusedElement: CFTypeRef?
        
        let result = AXUIElementCopyAttributeValue(systemWideElement, kAXFocusedUIElementAttribute as CFString, &focusedElement)
        guard result == .success, let element = focusedElement else {
            return nil
        }
        
        var selectedTextValue: CFTypeRef?
        let selectedTextResult = AXUIElementCopyAttributeValue(element as! AXUIElement, kAXSelectedTextAttribute as CFString, &selectedTextValue)
        
        if selectedTextResult == .success, let selectedText = selectedTextValue as? String {
            return selectedText
        }
        
        return nil
    }
    
    // MARK: - Clipboard Backup Method (Simulates Cmd+C)
    private func getSelectedTextViaClipboard(completion: @escaping (String?) -> Void) {
        let pasteboard = NSPasteboard.general
        let previousChangeCount = pasteboard.changeCount
        
        // Simulate Command + C
        let source = CGEventSource(stateID: .combinedSessionState)
        let cKeyCode: CGKeyCode = 0x08 // 'c' key
        
        let keyDown = CGEvent(keyboardEventSource: source, virtualKey: cKeyCode, keyDown: true)
        keyDown?.flags = .maskCommand
        
        let keyUp = CGEvent(keyboardEventSource: source, virtualKey: cKeyCode, keyDown: false)
        keyUp?.flags = .maskCommand
        
        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
        
        // Check clipboard after slight delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if pasteboard.changeCount != previousChangeCount, let newText = pasteboard.string(forType: .string) {
                // Restore previous clipboard if needed, or return new text
                completion(newText)
            } else {
                completion(nil)
            }
        }
    }
}
