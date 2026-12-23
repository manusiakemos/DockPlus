import AppKit
import ApplicationServices

/// Keeps maximized and tiled windows clear of the docks. macOS only reserves space for the native
/// Dock, so this moves other apps' windows itself, which needs the Accessibility permission.
final class WindowFitter {
    private let access: AccessibilityAccess
    private var docks: [DockPanelController] = []
    private var observers: [pid_t: AXObserver] = [:]
    /// Apps that refused to be observed and are tried again later.
    private var pendingApps: Set<pid_t> = []
    private var histories: [CGWindowID: WindowHistory] = [:]
    private var checkTimer: Timer?
    private var checkDeadline = Date.distantPast

    init(access: AccessibilityAccess) {
        self.access = access
        access.onChange = { [weak self] in self?.start() }
        // An app that does not answer must not block the dock for the default 6 seconds.
        AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.5)

        let names = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didActivateApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.activeSpaceDidChangeNotification,
        ]
        for name in names {
            NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) {
                [weak self] _ in
                MainActor.assumeIsolated {
                    self?.access.refresh()
                    self?.start()
                }
            }
        }
    }

    /// Call after displays or preferences change.
    func update(docks: [DockPanelController]) {
        self.docks = docks
        if docks.contains(where: { !$0.hidesAutomatically }) {
            access.requestOnce()
        }
        start()
    }

    private func start() {
        guard access.isGranted else {
            observers = [:]
            histories = [:]
            return
        }
        let apps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && $0 != .current
        }
        let running = Set(apps.map(\.processIdentifier))
        observers = observers.filter { running.contains($0.key) }
        for processID in running where observers[processID] == nil && !pendingApps.contains(processID) {
            observe(processID)
        }
        scheduleCheck()
    }

    // MARK: Watching

    /// An app refuses while it is launching, so this tries again after 1, 2, 4, 8 and 16 seconds.
    private func observe(_ processID: pid_t, attempt: Int = 0) {
        pendingApps.remove(processID)
        if let observer = makeObserver(for: processID) {
            observers[processID] = observer
            scheduleCheck()
        } else if attempt < 5 {
            pendingApps.insert(processID)
            DispatchQueue.main.asyncAfter(deadline: .now() + pow(2, Double(attempt))) { [weak self] in
                self?.observe(processID, attempt: attempt + 1)
            }
        }
    }

    private func makeObserver(for processID: pid_t) -> AXObserver? {
        var newObserver: AXObserver?
        let callback: AXObserverCallback = { _, _, _, context in
            guard let context else { return }
            let fitter = Unmanaged<WindowFitter>.fromOpaque(context).takeUnretainedValue()
            MainActor.assumeIsolated { fitter.scheduleCheck() }
        }
        guard AXObserverCreate(processID, callback, &newObserver) == .success, let observer = newObserver
        else { return nil }

        let app = AXUIElementCreateApplication(processID)
        let context = Unmanaged.passUnretained(self).toOpaque()
        let events = [
            kAXWindowCreatedNotification, kAXWindowMovedNotification,
            kAXWindowResizedNotification, kAXWindowDeminiaturizedNotification,
        ]
        for event in events {
            let result = AXObserverAddNotification(observer, app, event as CFString, context)
            guard result == .success || result == .notificationUnsupported else { return nil }
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode)
        return observer
    }

    /// Checks the windows once they stop moving. macOS sets the final frame of a tiled window about
    /// 0.2 seconds after its animation seems to be over. A window that never stops does not hold up
    /// the others for more than 2 seconds.
    func scheduleCheck() {
        if checkTimer == nil {
            checkDeadline = .now + 2
        }
        checkTimer?.invalidate()
        let delay = min(0.3, checkDeadline.timeIntervalSinceNow)
        checkTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.check() }
        }
    }

    // MARK: Moving

    private func check() {
        checkTimer = nil
        guard access.isGranted else { return }
        guard NSEvent.pressedMouseButtons == 0 else {
            scheduleCheck()
            return
        }

        let windows = AppWindow.list(.optionAll)
        let ids = Set(windows.map(\.id))
        histories = histories.filter { ids.contains($0.key) }
        let fullScreenDisplays = Set(NSScreen.screens.filter(\.showsFullScreenSpace).map(\.displayID))

        // An app that refuses to be observed does not let its windows be moved either.
        for window in windows where window.isOnScreen && observers[window.processID] != nil {
            guard let target = nextFrame(for: window, fullScreenDisplays: fullScreenDisplays) else { continue }
            AXUIElement.windows(of: window.processID)
                .first { $0.isAt(window.frame) && $0.isMovable }?
                .setFrame(target)
            scheduleCheck()
        }
    }

    private func nextFrame(for window: AppWindow, fullScreenDisplays: Set<CGDirectDisplayID>) -> CGRect? {
        let frame = window.frame.flipped
        let centre = CGPoint(x: frame.midX, y: frame.midY)
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(centre) }) else { return nil }
        guard !fullScreenDisplays.contains(screen.displayID) else {
            histories[window.id]?.enterFullScreen()
            return nil
        }
        let dock = docks.first { $0.screen.displayID == screen.displayID }
        // An empty dock appears shortly after the first window, which starts another check. Until then
        // the window would be taken for one without a dock.
        guard dock?.isEmpty != true else { return nil }

        let next = histories[window.id, default: WindowHistory()].nextFrame(
            from: frame, in: screen.visibleFrame
        ) { frame in
            guard let dock else { return nil }
            return DockGeometry.frameClearOfDock(
                frame, visibleFrame: screen.visibleFrame, position: dock.position,
                reserved: dock.reservedThickness)
        }
        return next?.flipped
    }
}
