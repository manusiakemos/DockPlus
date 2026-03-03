import AppKit

@Observable
final class ScreenManager {
    private(set) var screens: [NSScreen] = NSScreen.screens
    var onScreensChanged: (() -> Void)?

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

    func screen(for displayID: CGDirectDisplayID) -> NSScreen? {
        screens.first { $0.displayID == displayID }
    }

    var secondaryScreen: NSScreen? {
        screens.first { $0.displayID != CGMainDisplayID() }
    }

    var hasSecondaryScreen: Bool {
        screens.count > 1
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
}
