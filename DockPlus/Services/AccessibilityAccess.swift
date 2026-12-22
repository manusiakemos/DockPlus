import AppKit
import ApplicationServices

/// The permission to move other apps' windows, which the user grants in System Settings.
@Observable
final class AccessibilityAccess {
    private(set) var isGranted = AXIsProcessTrusted()
    @ObservationIgnored var onChange: (() -> Void)?

    init() {
        // Posted when the permission of any app changes, slightly before the new value is readable.
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.apple.accessibility.api"), object: nil, queue: .main
        ) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self?.refresh() }
        }
    }

    func refresh() {
        let isGranted = AXIsProcessTrusted()
        guard isGranted != self.isGranted else { return }
        self.isGranted = isGranted
        onChange?()
    }

    /// Shows the macOS request the first time only. After that it is available in Preferences.
    func requestOnce() {
        let key = "didRequestAccessibility"
        guard !isGranted, !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    func openSettings() {
        let url = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        NSWorkspace.shared.open(URL(string: url)!)
    }
}
