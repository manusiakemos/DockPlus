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
    private(set) var targetScreenID: CGDirectDisplayID
    private(set) var autoHideEnabled: Bool
    private(set) var launchAtLogin: Bool
    private(set) var iconSize: Double
    private(set) var dockPosition: DockPosition

    init() {
        let savedScreenID = UserDefaults.standard.integer(forKey: "targetScreenID")
        if savedScreenID != 0 {
            targetScreenID = CGDirectDisplayID(savedScreenID)
        } else {
            // Default to secondary screen if available, otherwise primary
            let secondaryScreen = NSScreen.screens.first(where: { $0.displayID != CGMainDisplayID() })
            targetScreenID = secondaryScreen?.displayID ?? CGMainDisplayID()
        }
        autoHideEnabled = UserDefaults.standard.bool(forKey: "autoHideEnabled")
        let savedIconSize = UserDefaults.standard.double(forKey: "iconSize")
        iconSize = savedIconSize > 0 ? savedIconSize : 48
        let savedPosition = UserDefaults.standard.string(forKey: "dockPosition") ?? "left"
        dockPosition = DockPosition(rawValue: savedPosition) ?? .left
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func setIconSize(_ size: Double) {
        iconSize = size
        UserDefaults.standard.set(size, forKey: "iconSize")
    }

    func setTargetScreen(_ id: CGDirectDisplayID) {
        targetScreenID = id
        UserDefaults.standard.set(Int(id), forKey: "targetScreenID")
    }

    func setAutoHide(_ enabled: Bool) {
        autoHideEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "autoHideEnabled")
    }

    func setDockPosition(_ position: DockPosition) {
        dockPosition = position
        UserDefaults.standard.set(position.rawValue, forKey: "dockPosition")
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
