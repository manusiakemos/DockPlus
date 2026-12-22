import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    private var dockManager: DockManager?
    private let viewModel = DockViewModel()
    private let preferencesManager = PreferencesManager()
    private let screenManager = ScreenManager()
    private var preferencesWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let dockManager = DockManager(
            viewModel: viewModel,
            screenManager: screenManager,
            preferencesManager: preferencesManager
        )
        self.dockManager = dockManager
        screenManager.onScreensChanged = { [weak dockManager] in dockManager?.refresh() }
        preferencesManager.onChange = { [weak dockManager] in dockManager?.refresh() }
        dockManager.refresh()

        statusBarController = StatusBarController(
            onPreferences: { [weak self] in self?.showPreferences() }
        )
    }

    private func showPreferences() {
        if let window = preferencesWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate()
            return
        }

        let view = PreferencesView(
            preferencesManager: preferencesManager,
            screenManager: screenManager
        )

        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 380, height: 360),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        window.title = "DockPlus Preferences"
        window.contentView = NSHostingView(rootView: view)
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        preferencesWindow = window
    }
}
