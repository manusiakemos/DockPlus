import AppKit

@Observable
final class RunningAppsService {
    private(set) var runningApps: [NSRunningApplication] = []
    /// Tracked separately: switching apps leaves `runningApps` equal, so views would not update.
    private(set) var activeBundleID: String?

    private let ownBundleId = Bundle.main.bundleIdentifier

    init() {
        refreshRunningApps()
        setupObservers()
    }

    private func refreshRunningApps() {
        activeBundleID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        runningApps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && $0.bundleIdentifier != ownBundleId
        }
    }

    private func setupObservers() {
        let center = NSWorkspace.shared.notificationCenter
        let names: [NSNotification.Name] = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.didActivateApplicationNotification,
        ]
        for name in names {
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.refreshRunningApps()
                }
            }
        }
    }
}
