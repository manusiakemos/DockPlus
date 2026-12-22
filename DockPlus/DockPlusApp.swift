import AppKit

/// Plain AppKit entry point. A SwiftUI `App` needs a scene, and macOS would open that scene as an
/// empty window when the app is reopened or its Settings command is used.
@main
enum DockPlusApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.mainMenu = makeMainMenu()
        // NSApplication does not retain its delegate.
        withExtendedLifetime(delegate) { app.run() }
    }

    /// Never visible in a menu bar app, but it provides the keyboard shortcuts for its windows.
    private static func makeMainMenu() -> NSMenu {
        let appMenu = NSMenu()
        appMenu.addItem(
            withTitle: "Preferences…", action: #selector(AppDelegate.showPreferences), keyEquivalent: ",")
        appMenu.addItem(
            withTitle: "Quit DockPlus", action: #selector(NSApplication.terminate), keyEquivalent: "q")

        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose), keyEquivalent: "w")

        let mainMenu = NSMenu()
        for submenu in [appMenu, windowMenu] {
            let item = NSMenuItem()
            item.submenu = submenu
            mainMenu.addItem(item)
        }
        return mainMenu
    }
}
