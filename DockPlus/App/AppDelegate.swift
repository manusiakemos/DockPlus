import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    private var dockManager: DockManager?
    private let viewModel = DockViewModel()
    private let preferencesManager = PreferencesManager()
    private let screenManager = ScreenManager()
    private let updater = AppUpdater()
    private var preferencesWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Theme.registerFonts()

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
        if let window = preferencesWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate()
            return
        }

        let view = PreferencesView(
            preferencesManager: preferencesManager,
            screenManager: screenManager,
            updater: updater
        )

        // The hosting controller keeps the window as tall as the view, e.g. when a display is added.
        let hosting = NSHostingController(rootView: view)
        hosting.sizingOptions = .preferredContentSize
        let window = NSWindow(contentViewController: hosting)
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.title = "DockPlus Preferences"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.center()
        window.isReleasedWhenClosed = false
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        preferencesWindow = window
    }
}
