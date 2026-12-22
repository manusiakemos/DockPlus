import AppKit
import ServiceManagement

@Observable
final class PreferencesManager {
    /// Chosen positions by display UUID. Displays without an entry use the default.
    private var screenPositions: [String: String]
    private(set) var autoHideEnabled: Bool
    private(set) var launchAtLogin: Bool
    private(set) var iconSize: Double

    /// Called after a preference that affects the dock panels changes.
    @ObservationIgnored var onChange: (() -> Void)?

    init() {
        let defaults = UserDefaults.standard
        screenPositions = defaults.dictionary(forKey: "screenPositions") as? [String: String] ?? [:]
        autoHideEnabled = defaults.bool(forKey: "autoHideEnabled")
        let savedIconSize = defaults.double(forKey: "iconSize")
        iconSize = savedIconSize > 0 ? savedIconSize : 48
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    /// The dock's edge on `screen`, or nil when it is off there. The main display has the native
    /// Dock, so it is off by default; every other display, including a new one, starts on the left.
    func dockPosition(on screen: NSScreen) -> DockPosition? {
        if let saved = screenPositions[screen.displayUUID] {
            return DockPosition(rawValue: saved)
        }
        return screen.isMainDisplay ? nil : .left
    }

    func setDockPosition(_ position: DockPosition?, on screen: NSScreen) {
        screenPositions[screen.displayUUID] = position?.rawValue ?? "off"
        save(screenPositions, forKey: "screenPositions")
    }

    func setIconSize(_ size: Double) {
        iconSize = size
        save(size, forKey: "iconSize")
    }

    func setAutoHide(_ enabled: Bool) {
        autoHideEnabled = enabled
        save(enabled, forKey: "autoHideEnabled")
    }

    private func save(_ value: Any, forKey key: String) {
        UserDefaults.standard.set(value, forKey: key)
        onChange?()
    }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLogin = enabled
        } catch {
            print("Failed to update launch at login: \(error)")
        }
    }
}
