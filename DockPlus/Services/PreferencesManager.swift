import AppKit
import ServiceManagement

enum DockPosition: String, CaseIterable, Identifiable {
    case bottom
    case left

    var id: String { rawValue }

    var label: String {
        switch self {
        case .bottom: "Bottom"
        case .left: "Left"
        }
    }

    var isVertical: Bool { self == .left }
}

@Observable
final class PreferencesManager {
    private(set) var disabledScreens: Set<String>
    private(set) var autoHideEnabled: Bool
    private(set) var launchAtLogin: Bool
    private(set) var iconSize: Double
    private(set) var dockPosition: DockPosition

    /// Called after a preference that affects the dock panels changes.
    @ObservationIgnored var onChange: (() -> Void)?

    init() {
        let defaults = UserDefaults.standard
        disabledScreens = Set(defaults.stringArray(forKey: "disabledScreens") ?? [])
        autoHideEnabled = defaults.bool(forKey: "autoHideEnabled")
        let savedIconSize = defaults.double(forKey: "iconSize")
        iconSize = savedIconSize > 0 ? savedIconSize : 48
        let savedPosition = defaults.string(forKey: "dockPosition") ?? "left"
        dockPosition = DockPosition(rawValue: savedPosition) ?? .left
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    /// Displays show the dock unless turned off, so newly connected ones get it automatically.
    func isDockEnabled(on screen: NSScreen) -> Bool {
        !disabledScreens.contains(screen.displayUUID)
    }

    func setDockEnabled(_ enabled: Bool, on screen: NSScreen) {
        if enabled {
            disabledScreens.remove(screen.displayUUID)
        } else {
            disabledScreens.insert(screen.displayUUID)
        }
        save(disabledScreens.sorted(), forKey: "disabledScreens")
    }

    func setIconSize(_ size: Double) {
        iconSize = size
        save(size, forKey: "iconSize")
    }

    func setAutoHide(_ enabled: Bool) {
        autoHideEnabled = enabled
        save(enabled, forKey: "autoHideEnabled")
    }

    func setDockPosition(_ position: DockPosition) {
        dockPosition = position
        save(position.rawValue, forKey: "dockPosition")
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
