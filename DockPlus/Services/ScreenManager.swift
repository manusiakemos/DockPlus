import AppKit
import ColorSync

@Observable
final class ScreenManager {
    private(set) var screens: [NSScreen] = NSScreen.screens
    @ObservationIgnored var onScreensChanged: (() -> Void)?

    init() {
        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.screens = NSScreen.screens
                self?.onScreensChanged?()
            }
        }
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }

    /// The display with the menu bar in System Settings > Displays.
    var isMainDisplay: Bool {
        displayID == CGMainDisplayID()
    }

    /// Whether the display shows an app in full screen. There the native Dock covers the wallpaper
    /// with a window of its own, just above the desktop level.
    var showsFullScreenSpace: Bool {
        let bounds = CGDisplayBounds(displayID)
        let backdropLevel = Int(CGWindowLevelForKey(.desktopWindow)) + 1
        let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first
        let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[CFString: Any]] ?? []
        return windows.contains { window in
            guard window[kCGWindowLayer] as? Int == backdropLevel,
                window[kCGWindowOwnerPID] as? pid_t == dock?.processIdentifier,
                let frame = window[kCGWindowBounds] as? NSDictionary
            else { return false }
            return CGRect(dictionaryRepresentation: frame) == bounds
        }
    }

    /// Identifies the physical display across reconnects and restarts, unlike `displayID`.
    var displayUUID: String {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() else {
            return String(displayID)
        }
        return CFUUIDCreateString(nil, uuid) as String
    }
}
