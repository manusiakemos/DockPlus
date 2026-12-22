import AppKit

final class StatusBarController: NSObject, NSMenuItemValidation {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let updateItem = NSMenuItem(title: "", action: #selector(checkForUpdates), keyEquivalent: "")
    private let updater: AppUpdater
    private let onPreferences: () -> Void

    init(updater: AppUpdater, onPreferences: @escaping () -> Void) {
        self.updater = updater
        self.onPreferences = onPreferences
        super.init()

        setupMenu()
        showAvailableVersion()
        updater.onAvailableVersionChange = { [weak self] in self?.showAvailableVersion() }
    }

    private func setupMenu() {
        let menu = NSMenu()

        let prefsItem = NSMenuItem(title: "Preferences…", action: #selector(openPreferences), keyEquivalent: ",")
        prefsItem.target = self
        menu.addItem(prefsItem)

        updateItem.target = self
        menu.addItem(updateItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "Quit DockPlus", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quitItem.target = NSApp
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func showAvailableVersion() {
        let version = updater.availableVersion
        updateItem.title = version.map { "Update to DockPlus \($0)…" } ?? "Check for Updates…"
        statusItem.button?.image = NSImage(
            systemSymbolName: version == nil ? "dock.rectangle" : "arrow.down.circle",
            accessibilityDescription: version == nil ? "DockPlus" : "DockPlus, update available"
        )
    }

    /// Sparkle ignores a request while a background check is running.
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        menuItem !== updateItem || updater.canCheckForUpdates
    }

    @objc private func openPreferences() {
        onPreferences()
    }

    @objc private func checkForUpdates() {
        updater.checkForUpdates()
    }
}
