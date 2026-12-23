import AppKit
import ApplicationServices

/// A window of another app, as the window server reports it.
struct AppWindow {
    let id: CGWindowID
    let processID: pid_t
    /// In the coordinates of the window server, whose origin is the top-left corner of the main display.
    let frame: CGRect
    let alpha: Double
    let isOnScreen: Bool

    /// The windows from the normal level up to `level`, front to back if `options` limits them to those
    /// on screen.
    static func list(_ options: CGWindowListOption, upTo level: CGWindowLevelKey = .normalWindow) -> [AppWindow] {
        let levels = CGWindowLevelForKey(.normalWindow)...CGWindowLevelForKey(level)
        let list = CGWindowListCopyWindowInfo([options, .excludeDesktopElements], kCGNullWindowID)
        let ownProcessID = ProcessInfo.processInfo.processIdentifier
        return (list as? [[CFString: Any]] ?? []).compactMap { info in
            guard let windowLevel = info[kCGWindowLayer] as? CGWindowLevel, levels.contains(windowLevel),
                let id = info[kCGWindowNumber] as? CGWindowID,
                let processID = info[kCGWindowOwnerPID] as? pid_t, processID != ownProcessID,
                let bounds = info[kCGWindowBounds] as? NSDictionary,
                let frame = CGRect(dictionaryRepresentation: bounds)
            else { return nil }
            return AppWindow(
                id: id, processID: processID, frame: frame, alpha: info[kCGWindowAlpha] as? Double ?? 1,
                isOnScreen: info[kCGWindowIsOnscreen] as? Bool ?? false)
        }
    }
}

extension CGRect {
    /// Converts between AppKit's screen coordinates and those of the window server.
    var flipped: CGRect {
        let height = NSScreen.screens.first?.frame.height ?? 0
        return CGRect(x: minX, y: height - maxY, width: width, height: height)
    }
}

/// These need the Accessibility permission. Without it, an app has no windows here.
extension AXUIElement {
    static func windows(of processID: pid_t) -> [AXUIElement] {
        AXUIElementCreateApplication(processID).value(of: kAXWindowsAttribute) ?? []
    }

    /// Whether this is a standard window that is not in full screen.
    var isMovable: Bool {
        value(of: kAXSubroleAttribute) == kAXStandardWindowSubrole && value(of: "AXFullScreen") != true
    }

    func isAt(_ frame: CGRect) -> Bool {
        guard let ownFrame = self.frame else { return false }
        return abs(ownFrame.minX - frame.minX) <= 1 && abs(ownFrame.minY - frame.minY) <= 1
            && abs(ownFrame.width - frame.width) <= 1 && abs(ownFrame.height - frame.height) <= 1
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
    func setFrame(_ frame: CGRect) {
        var frame = frame
        guard let size = AXValueCreate(.cgSize, &frame.size),
            let position = AXValueCreate(.cgPoint, &frame.origin)
        else { return }
        AXUIElementSetAttributeValue(self, kAXSizeAttribute as CFString, size)
        AXUIElementSetAttributeValue(self, kAXPositionAttribute as CFString, position)
        AXUIElementSetAttributeValue(self, kAXSizeAttribute as CFString, size)
    }

    /// Puts the window in front of the app's other windows. Activating the app brings its main window
    /// forward, so this has to be that one.
    func raise() {
        AXUIElementSetAttributeValue(self, kAXMainAttribute as CFString, kCFBooleanTrue)
        AXUIElementPerformAction(self, kAXRaiseAction as CFString)
    }

    private func value<Value>(of attribute: String) -> Value? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(self, attribute as CFString, &value) == .success else { return nil }
        return value as? Value
    }
}
