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

    var checksAutomatically = true {
        didSet { controller.updater.automaticallyChecksForUpdates = checksAutomatically }
    }

    var installsAutomatically = false {
        didSet { controller.updater.automaticallyDownloadsUpdates = installsAutomatically }
    }

    @ObservationIgnored private var controller: SPUStandardUpdaterController!

    override init() {
        super.init()
        controller = SPUStandardUpdaterController(
            startingUpdater: false, updaterDelegate: nil, userDriverDelegate: self)
    }

    func start() {
        controller.startUpdater()
        checksAutomatically = controller.updater.automaticallyChecksForUpdates
        installsAutomatically = controller.updater.automaticallyDownloadsUpdates
        if checksAutomatically {
            controller.updater.checkForUpdatesInBackground()
        }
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
