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

    /// Identifies the physical display across reconnects and restarts, unlike `displayID`.
    var displayUUID: String {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(displayID)?.takeRetainedValue() else {
            return String(displayID)
        }
        return CFUUIDCreateString(nil, uuid) as String
    }
}
