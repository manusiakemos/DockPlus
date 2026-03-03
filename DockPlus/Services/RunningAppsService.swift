import AppKit

@Observable
final class RunningAppsService {
    private(set) var runningApps: [NSRunningApplication] = []

    private let ownBundleId = Bundle.main.bundleIdentifier

    init() {
        refreshRunningApps()
        setupObservers()
    }

    private func refreshRunningApps() {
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
