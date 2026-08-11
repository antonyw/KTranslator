//
//  HotkeyManager.swift
//  KTranslator
//

import AppKit
import Carbon

class HotkeyManager {
    static let shared = HotkeyManager()
    
    private var hotKeyRefs: [EventHotKeyRef?] = []
    private var eventHandler: EventHandlerRef?
    
    var onSelectionTranslate: (() -> Void)?
    var onOCRTranslate: (() -> Void)?
    var onInputTranslate: (() -> Void)?
    
    private init() {}
    
    /// Registers all global hotkeys: Option+A (Selection), Option+S (OCR), Option+Z (Input)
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
                        case 1: // Option + A: Selection Translate
                            manager.onSelectionTranslate?()
                        case 2: // Option + S: Screen OCR
                            manager.onOCRTranslate?()
                        case 3: // Option + Z: Input Box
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
        
        // Register Option + A (id: 1)
        registerHotKey(id: 1, keyCode: UInt32(kVK_ANSI_A), modifiers: UInt32(optionKey))
        // Register Option + S (id: 2)
        registerHotKey(id: 2, keyCode: UInt32(kVK_ANSI_S), modifiers: UInt32(optionKey))
        // Register Option + Z (id: 3)
        registerHotKey(id: 3, keyCode: UInt32(kVK_ANSI_Z), modifiers: UInt32(optionKey))
    }
    
    private func registerHotKey(id: UInt32, keyCode: UInt32, modifiers: UInt32) {
        let hotKeyID = EventHotKeyID(signature: OSType(0x4B544C53), id: id) // 'KTLS'
        var hotKeyRef: EventHotKeyRef?
        
        let status = RegisterEventHotKey(
            keyCode,
            modifiers,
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
