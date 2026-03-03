import AppKit

final class StatusBarController: NSObject {
    private let statusItem: NSStatusItem
    private let onPreferences: () -> Void

    init(onPreferences: @escaping () -> Void) {
        self.onPreferences = onPreferences
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        super.init()

        if let button = statusItem.button {
            button.image = NSImage(
                systemSymbolName: "dock.rectangle",
                accessibilityDescription: "DockPlus"
            )
        }

        setupMenu()
    }

    private func setupMenu() {
        let menu = NSMenu()

        let prefsItem = NSMenuItem(
            title: "Preferences...",
            action: #selector(openPreferences),
            keyEquivalent: ","
        )
        prefsItem.target = self
        menu.addItem(prefsItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(
            title: "Quit DockPlus",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        quitItem.target = NSApp
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func openPreferences() {
        onPreferences()
    }
}
