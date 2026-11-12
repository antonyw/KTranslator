//
//  WindowManager.swift
//  KTranslator
//

import AppKit
import SwiftUI

@MainActor
public final class WindowManager: NSObject, NSWindowDelegate {
    public static let shared = WindowManager()
    
    private(set) public var mainWindow: NSPanel?
    private(set) public var isPinned: Bool = false
    
    /// Tracks the previously active application to restore focus when closing KTranslator window
    private var previousApp: NSRunningApplication?
    
    private override init() {
        super.init()
        setupWorkspaceObservers()
    }
    
    // MARK: - Workspace Observers
    private func setupWorkspaceObservers() {
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(handleAppActivation(_:)),
            name: NSWorkspace.didActivateApplicationNotification,
            object: nil
        )
    }
    
    @objc private func handleAppActivation(_ notification: Notification) {
        if let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
           isEligiblePreviousApp(app) {
            self.previousApp = app
        }
    }
    
    /// Records the currently frontmost application if it is eligible
    public func recordPreviousApp() {
        if let currentApp = NSWorkspace.shared.frontmostApplication,
           isEligiblePreviousApp(currentApp) {
            self.previousApp = currentApp
        }
    }
    
    /// Returns whether the specified application is eligible to be saved as the previous active application
    private func isEligiblePreviousApp(_ app: NSRunningApplication) -> Bool {
        guard let bundleID = app.bundleIdentifier else { return false }
        if bundleID == Bundle.main.bundleIdentifier { return false }
        if bundleID.contains("screencapture") { return false }
        if bundleID == "com.apple.SystemUIServer" || bundleID == "com.apple.controlcenter" { return false }
        return true
    }
    
    /// Restores focus back to the previously active application (e.g. Infuse, QuickTime, Safari)
    public func restorePreviousAppFocus() {
        guard let app = previousApp, !app.isTerminated else {
            previousApp = nil
            return
        }
        
        let targetApp = app
        previousApp = nil
        
        DispatchQueue.main.async {
            if #available(macOS 14.0, *) {
                targetApp.activate()
            } else {
                targetApp.activate(options: [.activateIgnoringOtherApps])
            }
        }
    }
    
    /// Prepares and sets up the custom NSPanel for the main translation window
    public func setupMainWindow<Content: View>(rootView: Content) {
        guard mainWindow == nil else { return }
        
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 470, height: 560),
            styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.delegate = self
        
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.level = isPinned ? .floating : .normal
        
        let hostingView = NSHostingView(rootView: rootView)
        panel.contentView = hostingView
        
        self.mainWindow = panel
    }
    
    /// Sets whether the main application window stays pinned
    public func setWindowPinned(_ isPinned: Bool) {
        self.isPinned = isPinned
        if let window = mainWindow {
            window.level = isPinned ? .floating : .normal
        }
    }
    
    /// Hides the main window and restores focus to previous app
    public func hideMainWindow() {
        mainWindow?.orderOut(nil)
        restorePreviousAppFocus()
    }
    
    /// Hides the main window temporarily before screen capture without clearing or activating previousApp
    public func hideMainWindowForCapture() {
        mainWindow?.orderOut(nil)
    }
    
    /// Hides the main window when ESC is pressed if window is not pinned
    public func hideMainWindowIfUnpinned() {
        if !isPinned {
            hideMainWindow()
        }
    }
    
    /// Toggles the main window: hides if visible & active, otherwise shows and activates it
    public func toggleMainWindow() {
        if let window = mainWindow, window.isVisible && NSApp.isActive {
            hideMainWindowIfUnpinned()
        } else {
            recordPreviousApp()
            activateAndShowMainWindow()
        }
    }
    
    /// Activates the app and brings the main translation window to front on the active screen
    public func activateAndShowMainWindow() {
        recordPreviousApp()
        
        if mainWindow == nil {
            setupMainWindow(rootView: ContentView())
        }
        
        let window: NSWindow? = mainWindow ?? getFallbackMainWindow()
        guard let targetWindow = window else { return }
        
        // 1. Configure collection behavior
        targetWindow.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        
        // 2. Temporarily elevate window level to .floating so macOS WindowServer unconditionally orders
        // the panel above the active app even when waking from background after screencapture exits
        targetWindow.level = .floating
        
        // 3. Move window to the screen containing the mouse cursor
        centerWindowOnMouseScreen(targetWindow)
        
        // 4. Deminiaturize if needed
        if targetWindow.isMiniaturized {
            targetWindow.deminiaturize(nil)
        }
        
        // 5. Force activate application and bring window to front
        NSApp.activate(ignoringOtherApps: true)
        NSRunningApplication.current.activate(options: [.activateAllWindows])
        targetWindow.makeKeyAndOrderFront(nil)
        targetWindow.orderFrontRegardless()
        
        // 6. Reinforce key window status on next runloop tick, focus input text, and restore .normal level if unpinned
        DispatchQueue.main.async { [weak self, weak targetWindow] in
            guard let self = self, let targetWindow = targetWindow else { return }
            NSApp.activate(ignoringOtherApps: true)
            targetWindow.makeKeyAndOrderFront(nil)
            NotificationCenter.default.post(name: .focusAndSelectSourceTextNotification, object: nil)
            
            if !self.isPinned {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self, weak targetWindow] in
                    guard let self = self, let targetWindow = targetWindow else { return }
                    if !self.isPinned {
                        targetWindow.level = .normal
                    }
                }
            }
        }
    }
    
    /// Centers the window on the screen containing the mouse cursor
    private func centerWindowOnMouseScreen(_ window: NSWindow) {
        let mouseLocation = NSEvent.mouseLocation
        let screens = NSScreen.screens
        let targetScreen = screens.first { NSMouseInRect(mouseLocation, $0.frame, false) } ?? NSScreen.main ?? window.screen
        
        if let screen = targetScreen {
            let screenRect = screen.visibleFrame
            let windowRect = window.frame
            let newX = screenRect.midX - (windowRect.width / 2)
            let newY = screenRect.midY - (windowRect.height / 2)
            window.setFrameOrigin(NSPoint(x: newX, y: newY))
        }
    }
    
    /// Fallback to find main window if NSPanel wasn't initialized via setupMainWindow
    private func getFallbackMainWindow() -> NSWindow? {
        return NSApp.windows.first { window in
            let className = String(describing: type(of: window))
            return !className.contains("NSStatusBar")
                && !className.contains("NSMenu")
                && !className.contains("NSToolTip")
        }
    }
    
    public func windowShouldClose(_ sender: NSWindow) -> Bool {
        hideMainWindow()
        return false
    }
}

