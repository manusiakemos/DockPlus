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

    /// The dock's edge on `screen`, or nil when it is off there.
    func dockPosition(on screen: NSScreen) -> DockPosition? {
        guard let saved = screenPositions[screen.displayUUID] else { return defaultPosition(on: screen) }
        return DockPosition(rawValue: saved)
    }

    /// Choosing the default clears the saved value, so the display keeps following the default
    /// when another display becomes the main one.
    func setDockPosition(_ position: DockPosition?, on screen: NSScreen) {
        screenPositions[screen.displayUUID] =
            position == defaultPosition(on: screen) ? nil : position?.rawValue ?? "off"
        save(screenPositions, forKey: "screenPositions")
    }

    /// The main display has the native Dock, so it is off by default. Every other display uses
    /// the single position saved by DockPlus 1.0, or the left edge.
    private func defaultPosition(on screen: NSScreen) -> DockPosition? {
        guard !screen.isMainDisplay else { return nil }
        let saved = UserDefaults.standard.string(forKey: "dockPosition")
        return saved.flatMap(DockPosition.init(rawValue:)) ?? .left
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
