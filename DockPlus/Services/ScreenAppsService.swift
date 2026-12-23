import AppKit

/// Knows which apps have a window on each display. macOS does not tell when a window moves, so this
/// looks every second, but only while a dock needs it.
@Observable
final class ScreenAppsService {
    /// The apps with a visible window on each display.
    private(set) var openApps: [CGDirectDisplayID: Set<pid_t>] = [:]

    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var activity: (any NSObjectProtocol)?

    init() {
        let names = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.didActivateApplicationNotification,
            NSWorkspace.didHideApplicationNotification,
            NSWorkspace.didUnhideApplicationNotification,
            NSWorkspace.activeSpaceDidChangeNotification,
        ]
        for name in names {
            NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) {
                [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
        }
    }

    /// Call after displays or preferences change.
    func update(isNeeded: Bool) {
        if isNeeded, timer == nil {
            // macOS slows down the timers of an app without visible windows, which is the case while
            // every dock is empty.
            activity = ProcessInfo.processInfo.beginActivity(
                options: .userInitiatedAllowingIdleSystemSleep, reason: "Following windows across displays")
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
            timer?.tolerance = 0.2
        } else if !isNeeded, let activity {
            ProcessInfo.processInfo.endActivity(activity)
            self.activity = nil
            timer?.invalidate()
            timer = nil
        }
        refresh()
    }

    /// Does nothing while no dock needs it.
    func refresh() {
        guard timer != nil else { return }
        // Windows that stay on top of others count too.
        let openApps = visibleWindows(upTo: .floatingWindow).mapValues { Set($0.map(\.processID)) }
        // Every assignment redraws the docks.
        if openApps != self.openApps {
            self.openApps = openApps
        }
    }

    /// Puts the app's front window on a display in front of its windows on other displays.
    func raiseWindow(of processID: pid_t, on displayID: CGDirectDisplayID) {
        let windows = visibleWindows(upTo: .normalWindow)[displayID, default: []].filter { $0.processID == processID }
        let elements = AXUIElement.windows(of: processID)
        // Popovers are windows too, but cannot be raised.
        for window in windows {
            guard let element = elements.first(where: { $0.isAt(window.frame) }) else { continue }
            element.raise()
            return
        }
    }

    /// The windows on each display, front to back.
    private func visibleWindows(upTo level: CGWindowLevelKey) -> [CGDirectDisplayID: [AppWindow]] {
        let screens = NSScreen.screens
        let frames = screens.map(\.frame)
        var windows: [CGDirectDisplayID: [AppWindow]] = [:]
        for window in AppWindow.list(.optionOnScreenOnly, upTo: level) where window.alpha > 0 {
            guard let index = DockGeometry.screenIndex(of: window.frame.flipped, in: frames) else { continue }
            windows[screens[index].displayID, default: []].append(window)
        }
        return windows
    }
}
