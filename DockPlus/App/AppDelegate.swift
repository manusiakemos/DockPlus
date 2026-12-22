import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    private var dockManager: DockManager?
    private let viewModel = DockViewModel()
    private let preferencesManager = PreferencesManager()
    private let screenManager = ScreenManager()
    private let updater = AppUpdater()
    private let accessibilityAccess = AccessibilityAccess()
    private var preferencesWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Theme.registerFonts()

        let dockManager = DockManager(
            viewModel: viewModel,
            screenManager: screenManager,
            preferencesManager: preferencesManager,
            accessibilityAccess: accessibilityAccess
        )
        self.dockManager = dockManager
        screenManager.onScreensChanged = { [weak dockManager] in dockManager?.refresh() }
        preferencesManager.onChange = { [weak dockManager] in dockManager?.refresh() }
        dockManager.refresh()

        statusBarController = StatusBarController(
            updater: updater,
            onPreferences: { [weak self] in self?.showPreferences(nil) }
        )
        updater.start()
    }

    /// Opening DockPlus again from Finder or Spotlight shows Preferences, which also helps when the
    /// menu bar icon is hidden behind the notch.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showPreferences(nil)
        return false
    }

    @objc func showPreferences(_ sender: Any?) {
        let window = preferencesWindow ?? makePreferencesWindow()
        preferencesWindow = window
        moveToPointerScreen(window)
        // macOS often declines the newer `activate()` for a menu bar app, which would leave the
        // window behind the current app.
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    /// Centres the window on the display where it was asked for. On another one it is easy to miss.
    private func moveToPointerScreen(_ window: NSWindow) {
        let pointer = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(pointer, $0.frame, false) }),
            !window.isVisible || window.screen != screen
        else { return }
        // The window has no size until SwiftUI lays it out. The second pass adds the title bar inset.
        for _ in 0..<2 {
            window.updateConstraintsIfNeeded()
            window.layoutIfNeeded()
        }
        let area = screen.visibleFrame
        window.setFrameOrigin(
            NSPoint(x: area.midX - window.frame.width / 2, y: area.midY - window.frame.height / 2))
    }

    private func makePreferencesWindow() -> NSWindow {
        let view = PreferencesView(
            preferencesManager: preferencesManager,
            screenManager: screenManager,
            updater: updater,
            accessibilityAccess: accessibilityAccess
        )

        // The hosting controller keeps the window as tall as the view, e.g. when a display is added.
        let hosting = NSHostingController(rootView: view)
        hosting.sizingOptions = .preferredContentSize
        let window = NSWindow(contentViewController: hosting)
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.title = "DockPlus Preferences"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isReleasedWhenClosed = false
        return window
    }
}
