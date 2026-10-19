//
//  HotkeyManager.swift
//  KTranslator
//

import AppKit
import Carbon
import Combine

// MARK: - Shortcut Model

struct AppShortcut: Codable, Equatable, Hashable {
    var keyCode: UInt32
    var modifiers: UInt32 // Carbon modifiers (cmdKey, optionKey, controlKey, shiftKey)
    
    // Default shortcuts
    static let defaultOCR = AppShortcut(keyCode: UInt32(kVK_ANSI_S), modifiers: UInt32(optionKey))
    static let defaultAppendOCR = AppShortcut(keyCode: UInt32(kVK_ANSI_A), modifiers: UInt32(optionKey))
    static let defaultClipboard = AppShortcut(keyCode: UInt32(kVK_ANSI_X), modifiers: UInt32(optionKey))
    static let defaultInput = AppShortcut(keyCode: UInt32(kVK_ANSI_Z), modifiers: UInt32(optionKey))
    
    var isValid: Bool {
        return keyCode != 0xFFFFFFFF
    }
    
    static func isFunctionKey(_ keyCode: UInt32) -> Bool {
        switch Int(keyCode) {
        case kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
             kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20:
            return true
        default:
            return false
        }
    }
    
    var modifierBadges: [String] {
        var badges: [String] = []
        if (modifiers & UInt32(controlKey)) != 0 {
            badges.append("⌃ Control")
        }
        if (modifiers & UInt32(optionKey)) != 0 {
            badges.append("⌥ Option")
        }
        if (modifiers & UInt32(shiftKey)) != 0 {
            badges.append("⇧ Shift")
        }
        if (modifiers & UInt32(cmdKey)) != 0 {
            badges.append("⌘ Command")
        }
        return badges
    }
    
    var keyDisplayString: String {
        return AppShortcut.stringForKeyCode(keyCode)
    }
    
    var allBadges: [String] {
        return modifierBadges + [keyDisplayString]
    }
    
    var shortBadges: [String] {
        var badges: [String] = []
        if (modifiers & UInt32(controlKey)) != 0 {
            badges.append("⌃")
        }
        if (modifiers & UInt32(optionKey)) != 0 {
            badges.append("⌥")
        }
        if (modifiers & UInt32(shiftKey)) != 0 {
            badges.append("⇧")
        }
        if (modifiers & UInt32(cmdKey)) != 0 {
            badges.append("⌘")
        }
        badges.append(keyDisplayString)
        return badges
    }
    
    var displayString: String {
        return shortBadges.joined(separator: " + ")
    }
    
    static func modifierBadges(from modifiers: UInt32) -> [String] {
        var badges: [String] = []
        if (modifiers & UInt32(controlKey)) != 0 {
            badges.append("⌃ Control")
        }
        if (modifiers & UInt32(optionKey)) != 0 {
            badges.append("⌥ Option")
        }
        if (modifiers & UInt32(shiftKey)) != 0 {
            badges.append("⇧ Shift")
        }
        if (modifiers & UInt32(cmdKey)) != 0 {
            badges.append("⌘ Command")
        }
        return badges
    }
    
    static func stringForKeyCode(_ keyCode: UInt32) -> String {
        switch Int(keyCode) {
        case kVK_Return: return "Return"
        case kVK_Tab: return "Tab"
        case kVK_Space: return "Space"
        case kVK_Delete: return "Delete"
        case kVK_Escape: return "Esc"
        case kVK_ForwardDelete: return "⌦"
        case kVK_Home: return "Home"
        case kVK_End: return "End"
        case kVK_PageUp: return "Page Up"
        case kVK_PageDown: return "Page Down"
        case kVK_LeftArrow: return "←"
        case kVK_RightArrow: return "→"
        case kVK_DownArrow: return "↓"
        case kVK_UpArrow: return "↑"
        case kVK_F1: return "F1"
        case kVK_F2: return "F2"
        case kVK_F3: return "F3"
        case kVK_F4: return "F4"
        case kVK_F5: return "F5"
        case kVK_F6: return "F6"
        case kVK_F7: return "F7"
        case kVK_F8: return "F8"
        case kVK_F9: return "F9"
        case kVK_F10: return "F10"
        case kVK_F11: return "F11"
        case kVK_F12: return "F12"
        case kVK_F13: return "F13"
        case kVK_F14: return "F14"
        case kVK_F15: return "F15"
        case kVK_F16: return "F16"
        case kVK_F17: return "F17"
        case kVK_F18: return "F18"
        case kVK_F19: return "F19"
        case kVK_F20: return "F20"
        case kVK_ANSI_A: return "A"
        case kVK_ANSI_B: return "B"
        case kVK_ANSI_C: return "C"
        case kVK_ANSI_D: return "D"
        case kVK_ANSI_E: return "E"
        case kVK_ANSI_F: return "F"
        case kVK_ANSI_G: return "G"
        case kVK_ANSI_H: return "H"
        case kVK_ANSI_I: return "I"
        case kVK_ANSI_J: return "J"
        case kVK_ANSI_K: return "K"
        case kVK_ANSI_L: return "L"
        case kVK_ANSI_M: return "M"
        case kVK_ANSI_N: return "N"
        case kVK_ANSI_O: return "O"
        case kVK_ANSI_P: return "P"
        case kVK_ANSI_Q: return "Q"
        case kVK_ANSI_R: return "R"
        case kVK_ANSI_S: return "S"
        case kVK_ANSI_T: return "T"
        case kVK_ANSI_U: return "U"
        case kVK_ANSI_V: return "V"
        case kVK_ANSI_W: return "W"
        case kVK_ANSI_X: return "X"
        case kVK_ANSI_Y: return "Y"
        case kVK_ANSI_Z: return "Z"
        case kVK_ANSI_0: return "0"
        case kVK_ANSI_1: return "1"
        case kVK_ANSI_2: return "2"
        case kVK_ANSI_3: return "3"
        case kVK_ANSI_4: return "4"
        case kVK_ANSI_5: return "5"
        case kVK_ANSI_6: return "6"
        case kVK_ANSI_7: return "7"
        case kVK_ANSI_8: return "8"
        case kVK_ANSI_9: return "9"
        case kVK_ANSI_Equal: return "="
        case kVK_ANSI_Minus: return "-"
        case kVK_ANSI_RightBracket: return "]"
        case kVK_ANSI_LeftBracket: return "["
        case kVK_ANSI_Quote: return "'"
        case kVK_ANSI_Semicolon: return ";"
        case kVK_ANSI_Backslash: return "\\"
        case kVK_ANSI_Comma: return ","
        case kVK_ANSI_Slash: return "/"
        case kVK_ANSI_Period: return "."
        case kVK_ANSI_Grave: return "`"
        case kVK_ANSI_Keypad0: return "Num 0"
        case kVK_ANSI_Keypad1: return "Num 1"
        case kVK_ANSI_Keypad2: return "Num 2"
        case kVK_ANSI_Keypad3: return "Num 3"
        case kVK_ANSI_Keypad4: return "Num 4"
        case kVK_ANSI_Keypad5: return "Num 5"
        case kVK_ANSI_Keypad6: return "Num 6"
        case kVK_ANSI_Keypad7: return "Num 7"
        case kVK_ANSI_Keypad8: return "Num 8"
        case kVK_ANSI_Keypad9: return "Num 9"
        case kVK_ANSI_KeypadClear: return "Clear"
        case kVK_ANSI_KeypadEquals: return "Num ="
        case kVK_ANSI_KeypadDivide: return "Num /"
        case kVK_ANSI_KeypadMultiply: return "Num *"
        case kVK_ANSI_KeypadMinus: return "Num -"
        case kVK_ANSI_KeypadPlus: return "Num +"
        case kVK_ANSI_KeypadEnter: return "Num ↵"
        case kVK_ANSI_KeypadDecimal: return "Num ."
        default:
            return "Key(\(keyCode))"
        }
    }
}

// MARK: - Shortcut Types

enum ShortcutType: String, CaseIterable, Identifiable {
    case ocr = "ocr"
    case appendOCR = "append_ocr"
    case clipboard = "clipboard"
    case input = "input"
    
    var id: String { rawValue }
    
    var title: String {
        L10n.tr("hotkey_action.\(rawValue).title")
    }
    
    var description: String {
        L10n.tr("hotkey_action.\(rawValue).desc")
    }
    
    var hotKeyID: UInt32 {
        switch self {
        case .ocr: return 2
        case .appendOCR: return 4
        case .clipboard: return 5
        case .input: return 3
        }
    }
    
    var defaultShortcut: AppShortcut {
        switch self {
        case .ocr: return .defaultOCR
        case .appendOCR: return .defaultAppendOCR
        case .clipboard: return .defaultClipboard
        case .input: return .defaultInput
        }
    }
    
    var userDefaultsKey: String {
        return "custom_shortcut_\(rawValue)"
    }
}

// MARK: - ModifierFlags Helper

extension NSEvent.ModifierFlags {
    var carbonModifiers: UInt32 {
        var carbon: UInt32 = 0
        if contains(.command) { carbon |= UInt32(cmdKey) }
        if contains(.option) { carbon |= UInt32(optionKey) }
        if contains(.control) { carbon |= UInt32(controlKey) }
        if contains(.shift) { carbon |= UInt32(shiftKey) }
        return carbon
    }
}

// MARK: - HotkeyManager

class HotkeyManager: ObservableObject {
    static let shared = HotkeyManager()
    
    @Published var ocrShortcut: AppShortcut = .defaultOCR
    @Published var appendOCRShortcut: AppShortcut = .defaultAppendOCR
    @Published var clipboardShortcut: AppShortcut = .defaultClipboard
    @Published var inputShortcut: AppShortcut = .defaultInput
    
    private var hotKeyRefs: [EventHotKeyRef?] = []
    private var eventHandler: EventHandlerRef?
    
    var onOCRTranslate: (() -> Void)?
    var onAppendOCRTranslate: (() -> Void)?
    var onClipboardTranslate: (() -> Void)?
    var onInputTranslate: (() -> Void)?
    
    private init() {
        loadShortcuts()
    }
    
    func loadShortcuts() {
        if let data = UserDefaults.standard.data(forKey: ShortcutType.ocr.userDefaultsKey),
           let shortcut = try? JSONDecoder().decode(AppShortcut.self, from: data) {
            ocrShortcut = shortcut
        } else {
            ocrShortcut = .defaultOCR
        }
        
        if let data = UserDefaults.standard.data(forKey: ShortcutType.appendOCR.userDefaultsKey),
           let shortcut = try? JSONDecoder().decode(AppShortcut.self, from: data) {
            appendOCRShortcut = shortcut
        } else {
            appendOCRShortcut = .defaultAppendOCR
        }
        
        if let data = UserDefaults.standard.data(forKey: ShortcutType.clipboard.userDefaultsKey),
           let shortcut = try? JSONDecoder().decode(AppShortcut.self, from: data) {
            clipboardShortcut = shortcut
        } else {
            clipboardShortcut = .defaultClipboard
        }
        
        if let data = UserDefaults.standard.data(forKey: ShortcutType.input.userDefaultsKey),
           let shortcut = try? JSONDecoder().decode(AppShortcut.self, from: data) {
            inputShortcut = shortcut
        } else {
            inputShortcut = .defaultInput
        }
    }
    
    func shortcut(for type: ShortcutType) -> AppShortcut {
        switch type {
        case .ocr: return ocrShortcut
        case .appendOCR: return appendOCRShortcut
        case .clipboard: return clipboardShortcut
        case .input: return inputShortcut
        }
    }
    
    func saveShortcut(_ shortcut: AppShortcut, for type: ShortcutType) {
        if let data = try? JSONEncoder().encode(shortcut) {
            UserDefaults.standard.set(data, forKey: type.userDefaultsKey)
        }
        DispatchQueue.main.async {
            switch type {
            case .ocr: self.ocrShortcut = shortcut
            case .appendOCR: self.appendOCRShortcut = shortcut
            case .clipboard: self.clipboardShortcut = shortcut
            case .input: self.inputShortcut = shortcut
            }
            self.registerGlobalHotkeys()
        }
    }
    
    func resetShortcut(for type: ShortcutType) {
        saveShortcut(type.defaultShortcut, for: type)
    }
    
    func resetToDefaults() {
        saveShortcut(.defaultOCR, for: .ocr)
        saveShortcut(.defaultAppendOCR, for: .appendOCR)
        saveShortcut(.defaultClipboard, for: .clipboard)
        saveShortcut(.defaultInput, for: .input)
    }
    
    func isDefault(for type: ShortcutType) -> Bool {
        return shortcut(for: type) == type.defaultShortcut
    }
    
    var isAllDefault: Bool {
        return isDefault(for: .ocr) && isDefault(for: .appendOCR) && isDefault(for: .clipboard) && isDefault(for: .input)
    }
    
    /// Registers all global hotkeys
    func registerGlobalHotkeys() {
        unregisterGlobalHotkeys()
        
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        
        let selfPointer = Unmanaged.passUnretained(self).toOpaque()
        
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { (_, eventRef, userData) -> OSStatus in
                guard let eventRef = eventRef, let userData = userData else {
                    return noErr
                }
                
                let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
                var hotKeyID = EventHotKeyID()
                
                let err = GetEventParameter(
                    eventRef,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                
                if err == noErr {
                    DispatchQueue.main.async {
                        switch hotKeyID.id {
                        case ShortcutType.ocr.hotKeyID:
                            manager.onOCRTranslate?()
                        case ShortcutType.appendOCR.hotKeyID:
                            manager.onAppendOCRTranslate?()
                        case ShortcutType.clipboard.hotKeyID:
                            manager.onClipboardTranslate?()
                        case ShortcutType.input.hotKeyID:
                            manager.onInputTranslate?()
                        default:
                            break
                        }
                    }
                }
                
                return noErr
            },
            1,
            &eventType,
            selfPointer,
            &eventHandler
        )
        
        if status != noErr {
            print("Failed to install Carbon event handler: \(status)")
        }
        
        // Register configured shortcuts
        registerHotKey(id: ShortcutType.ocr.hotKeyID, shortcut: ocrShortcut)
        registerHotKey(id: ShortcutType.appendOCR.hotKeyID, shortcut: appendOCRShortcut)
        registerHotKey(id: ShortcutType.clipboard.hotKeyID, shortcut: clipboardShortcut)
        registerHotKey(id: ShortcutType.input.hotKeyID, shortcut: inputShortcut)
    }
    
    private func registerHotKey(id: UInt32, shortcut: AppShortcut) {
        guard shortcut.isValid else { return }
        let hotKeyID = EventHotKeyID(signature: OSType(0x4B544C53), id: id) // 'KTLS'
        var hotKeyRef: EventHotKeyRef?
        
        let status = RegisterEventHotKey(
            shortcut.keyCode,
            shortcut.modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        
        if status == noErr {
            hotKeyRefs.append(hotKeyRef)
        } else {
            print("Failed to register hotkey \(id): status \(status)")
        }
    }
    
    func unregisterGlobalHotkeys() {
        for ref in hotKeyRefs {
            if let ref = ref {
                UnregisterEventHotKey(ref)
            }
        }
        hotKeyRefs.removeAll()
        
        if let handler = eventHandler {
            RemoveEventHandler(handler)
            eventHandler = nil
        }
    }
}

