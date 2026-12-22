import AppKit
import ApplicationServices

/// Keeps maximized and tiled windows clear of the docks. macOS only reserves space for the native
/// Dock, so this moves other apps' windows itself, which needs the Accessibility permission.
final class WindowFitter {
    private struct Window {
        let id: CGWindowID
        let processID: pid_t
        let frame: CGRect
        let isOnScreen: Bool
    }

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

        let windows = Self.allWindows()
        let ids = Set(windows.map(\.id))
        histories = histories.filter { ids.contains($0.key) }
        let fullScreenDisplays = Set(NSScreen.screens.filter(\.showsFullScreenSpace).map(\.displayID))

        // An app that refuses to be observed does not let its windows be moved either.
        for window in windows where window.isOnScreen && observers[window.processID] != nil {
            guard let target = nextFrame(for: window, fullScreenDisplays: fullScreenDisplays) else { continue }
            AXUIElement.window(of: window.processID, frame: window.frame)?.setFrame(target)
            scheduleCheck()
        }
    }

    private func nextFrame(for window: Window, fullScreenDisplays: Set<CGDirectDisplayID>) -> CGRect? {
        let frame = Self.flipped(window.frame)
        let centre = CGPoint(x: frame.midX, y: frame.midY)
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(centre) }) else { return nil }
        guard !fullScreenDisplays.contains(screen.displayID) else {
            histories[window.id]?.enterFullScreen()
            return nil
        }
        let dock = docks.first { $0.screen.displayID == screen.displayID }

        let next = histories[window.id, default: WindowHistory()].nextFrame(
            from: frame, in: screen.visibleFrame
        ) { frame in
            guard let dock else { return nil }
            return DockGeometry.frameClearOfDock(
                frame, visibleFrame: screen.visibleFrame, position: dock.position,
                reserved: dock.reservedThickness)
        }
        return next.map { Self.flipped($0) }
    }

    private static func allWindows() -> [Window] {
        let options: CGWindowListOption = [.optionAll, .excludeDesktopElements]
        let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[CFString: Any]] ?? []
        let ownProcessID = ProcessInfo.processInfo.processIdentifier
        return list.compactMap { info in
            guard info[kCGWindowLayer] as? Int == 0,
                let id = info[kCGWindowNumber] as? CGWindowID,
                let processID = info[kCGWindowOwnerPID] as? pid_t, processID != ownProcessID,
                let bounds = info[kCGWindowBounds] as? NSDictionary,
                let frame = CGRect(dictionaryRepresentation: bounds)
            else { return nil }
            let isOnScreen = info[kCGWindowIsOnscreen] as? Bool ?? false
            return Window(id: id, processID: processID, frame: frame, isOnScreen: isOnScreen)
        }
    }

    /// Converts between AppKit's screen coordinates and those of the window server, whose origin is
    /// the top-left corner of the main display.
    private static func flipped(_ rect: CGRect) -> CGRect {
        let height = NSScreen.screens.first?.frame.height ?? 0
        return CGRect(x: rect.minX, y: height - rect.maxY, width: rect.width, height: rect.height)
    }
}

extension AXUIElement {
    /// The standard window at `frame`, unless it is in full screen.
    fileprivate static func window(of processID: pid_t, frame: CGRect) -> AXUIElement? {
        let app = AXUIElementCreateApplication(processID)
        let windows: [AXUIElement] = app.value(of: kAXWindowsAttribute) ?? []
        return windows.first { window in
            guard let windowFrame = window.frame else { return false }
            return abs(windowFrame.minX - frame.minX) <= 1 && abs(windowFrame.minY - frame.minY) <= 1
                && abs(windowFrame.width - frame.width) <= 1 && abs(windowFrame.height - frame.height) <= 1
                && window.value(of: kAXSubroleAttribute) == kAXStandardWindowSubrole
                && window.value(of: "AXFullScreen") != true
        }
    }

    private var frame: CGRect? {
        guard let position: AXValue = value(of: kAXPositionAttribute),
            let size: AXValue = value(of: kAXSizeAttribute)
        else { return nil }
        var frame = CGRect.zero
        AXValueGetValue(position, .cgPoint, &frame.origin)
        AXValueGetValue(size, .cgSize, &frame.size)
        return frame
    }

    /// The size goes first, so that the window does not reach onto the next display in between. It is
    /// set again at the end, because macOS limits it to what fits on the display at the old position.
    fileprivate func setFrame(_ frame: CGRect) {
        var frame = frame
        guard let size = AXValueCreate(.cgSize, &frame.size),
            let position = AXValueCreate(.cgPoint, &frame.origin)
        else { return }
        AXUIElementSetAttributeValue(self, kAXSizeAttribute as CFString, size)
        AXUIElementSetAttributeValue(self, kAXPositionAttribute as CFString, position)
        AXUIElementSetAttributeValue(self, kAXSizeAttribute as CFString, size)
    }

    private func value<Value>(of attribute: String) -> Value? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(self, attribute as CFString, &value) == .success else { return nil }
        return value as? Value
    }
}
