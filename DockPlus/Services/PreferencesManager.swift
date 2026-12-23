import AppKit
import ServiceManagement

@Observable
final class PreferencesManager {
    /// Chosen positions by display UUID. Displays without an entry use the default.
    private var screenPositions: [String: String]
    /// UUIDs of the displays whose dock only shows the apps open there.
    private var openAppsOnlyScreens: Set<String>
    private(set) var autoHideEnabled: Bool
    private(set) var launchAtLogin: Bool
    /// The user's own icon size, or nil to follow the native Dock.
    private(set) var customIconSize: Double?
    private var nativeIconSize: Double

    var iconSize: Double { customIconSize ?? nativeIconSize }

    /// Called after a preference that affects the dock panels changes.
    @ObservationIgnored var onChange: (() -> Void)?

    @ObservationIgnored private let nativeDock = UserDefaults(suiteName: "com.apple.dock")
    @ObservationIgnored private var nativeDockObservation: NSKeyValueObservation?

    init() {
        let defaults = UserDefaults.standard
        screenPositions = defaults.dictionary(forKey: "screenPositions") as? [String: String] ?? [:]
        openAppsOnlyScreens = Set(defaults.stringArray(forKey: "openAppsOnlyScreens") ?? [])
        autoHideEnabled = defaults.bool(forKey: "autoHideEnabled")
        customIconSize = defaults.object(forKey: "customIconSize") as? Double
        nativeIconSize = nativeDock?.tilesize ?? UserDefaults.defaultTileSize
        launchAtLogin = SMAppService.mainApp.status == .enabled

        // Also reports changes made in System Settings.
        nativeDockObservation = nativeDock?.observe(\.tilesize) { [weak self] dock, _ in
            let size = dock.tilesize
            DispatchQueue.main.async { self?.nativeIconSize = size }
        }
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

    func showsOnlyOpenApps(on screen: NSScreen) -> Bool {
        openAppsOnlyScreens.contains(screen.displayUUID)
    }

    func setShowsOnlyOpenApps(_ enabled: Bool, on screen: NSScreen) {
        if enabled {
            openAppsOnlyScreens.insert(screen.displayUUID)
        } else {
            openAppsOnlyScreens.remove(screen.displayUUID)
        }
        save(openAppsOnlyScreens.sorted(), forKey: "openAppsOnlyScreens")
    }

    func setCustomIconSize(_ size: Double?) {
        customIconSize = size
        save(size, forKey: "customIconSize")
    }

    func setAutoHide(_ enabled: Bool) {
        autoHideEnabled = enabled
        save(enabled, forKey: "autoHideEnabled")
    }

    private func save(_ value: Any?, forKey key: String) {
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

nonisolated extension UserDefaults {
    fileprivate static let defaultTileSize = 52.0

    /// The native Dock's icon size. Key-value observing needs the name of the saved key.
    @objc fileprivate dynamic var tilesize: Double {
        let size = double(forKey: "tilesize").rounded()
        guard size > 0 else { return Self.defaultTileSize }
        return min(max(size, DockGeometry.iconSizes.lowerBound), DockGeometry.iconSizes.upperBound)
    }
}
