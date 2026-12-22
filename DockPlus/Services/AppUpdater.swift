import AppKit
import Sparkle

/// Checks GitHub Releases for new versions and installs them with Sparkle.
@Observable
final class AppUpdater: NSObject {
    /// A version found in the background that the user has not been shown yet.
    private(set) var availableVersion: String? {
        didSet { onAvailableVersionChange?() }
    }

    @ObservationIgnored var onAvailableVersionChange: (() -> Void)?

    // Copies of Sparkle's settings, which its own update window can change too.
    private(set) var checksAutomatically = false
    private(set) var installsAutomatically = false
    private(set) var canCheckForUpdates = false

    @ObservationIgnored private var controller: SPUStandardUpdaterController!
    @ObservationIgnored private var observations: [NSKeyValueObservation] = []

    override init() {
        super.init()
        controller = SPUStandardUpdaterController(
            startingUpdater: false, updaterDelegate: nil, userDriverDelegate: self)
    }

    func start() {
        let updater = controller.updater
        observations = [
            observe(\.automaticallyChecksForUpdates, of: updater),
            observe(\.automaticallyDownloadsUpdates, of: updater),
            observe(\.canCheckForUpdates, of: updater),
        ]
        controller.startUpdater()
        syncSettings()
        if checksAutomatically {
            updater.checkForUpdatesInBackground()
        }
    }

    func setChecksAutomatically(_ enabled: Bool) {
        controller.updater.automaticallyChecksForUpdates = enabled
        syncSettings()
    }

    func setInstallsAutomatically(_ enabled: Bool) {
        controller.updater.automaticallyDownloadsUpdates = enabled
        syncSettings()
    }

    private func observe(_ keyPath: KeyPath<SPUUpdater, Bool>, of updater: SPUUpdater) -> NSKeyValueObservation {
        updater.observe(keyPath) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.syncSettings() }
        }
    }

    private func syncSettings() {
        checksAutomatically = controller.updater.automaticallyChecksForUpdates
        installsAutomatically = controller.updater.automaticallyDownloadsUpdates
        canCheckForUpdates = controller.updater.canCheckForUpdates
    }

    /// Shows the update window, or brings a pending update to the front.
    func checkForUpdates() {
        controller.checkForUpdates(nil)
    }
}

extension AppUpdater: SPUStandardUserDriverDelegate {
    var supportsGentleScheduledUpdateReminders: Bool { true }

    /// DockPlus has no window to come back to, so an update found while the user works in
    /// another app is announced in the menu bar instead of in a window behind their work.
    func standardUserDriverShouldHandleShowingScheduledUpdate(
        _ update: SUAppcastItem, andInImmediateFocus immediateFocus: Bool
    ) -> Bool {
        immediateFocus
    }

    func standardUserDriverWillHandleShowingUpdate(
        _ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state: SPUUserUpdateState
    ) {
        availableVersion = handleShowingUpdate ? nil : update.displayVersionString
    }

    func standardUserDriverDidReceiveUserAttention(forUpdate update: SUAppcastItem) {
        availableVersion = nil
    }

    func standardUserDriverWillFinishUpdateSession() {
        availableVersion = nil
    }
}
