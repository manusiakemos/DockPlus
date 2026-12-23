import AppKit

/// Keeps one dock panel on every display that has a dock position.
final class DockManager {
    private var panels: [CGDirectDisplayID: DockPanelController] = [:]
    private let viewModel: DockViewModel
    private let screenManager: ScreenManager
    private let preferencesManager: PreferencesManager
    private let autoHideController = AutoHideController()
    private let windowFitter: WindowFitter

    init(
        viewModel: DockViewModel, screenManager: ScreenManager, preferencesManager: PreferencesManager,
        accessibilityAccess: AccessibilityAccess
    ) {
        self.viewModel = viewModel
        self.screenManager = screenManager
        self.preferencesManager = preferencesManager
        windowFitter = WindowFitter(access: accessibilityAccess)

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.spaceDidChange() }
            // The previous space can still be on screen when macOS reports the change.
            for delay in [0.2, 0.6, 1.5] {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { self?.spaceDidChange() }
            }
        }
    }

    /// Call after displays or preferences change.
    func refresh() {
        viewModel.screenAppsService.update(
            isNeeded: screenManager.screens.contains {
                preferencesManager.dockPosition(on: $0) != nil && preferencesManager.showsOnlyOpenApps(on: $0)
            })

        var remaining = panels
        panels = [:]

        for screen in screenManager.screens {
            guard let position = preferencesManager.dockPosition(on: screen) else { continue }
            if let panel = remaining.removeValue(forKey: screen.displayID) {
                panel.update(screen: screen, position: position)
                panels[screen.displayID] = panel
            } else {
                let panel = DockPanelController(
                    screen: screen, position: position, viewModel: viewModel,
                    preferencesManager: preferencesManager)
                panel.onSizeChange = { [weak self] in self?.windowFitter.scheduleCheck() }
                panels[screen.displayID] = panel
            }
        }
        remaining.values.forEach { $0.close() }

        updateHiding()
        windowFitter.update(docks: Array(panels.values))
    }

    private func spaceDidChange() {
        guard updateHiding() else { return }
        windowFitter.update(docks: Array(panels.values))
    }

    /// Like the native Dock, a dock also hides while its display shows an app in full screen.
    /// Returns whether that changed for any dock.
    @discardableResult
    private func updateHiding() -> Bool {
        var didChange = false
        for panel in panels.values {
            let hides = preferencesManager.autoHideEnabled || panel.screen.showsFullScreenSpace
            didChange = didChange || hides != panel.hidesAutomatically
            panel.hidesAutomatically = hides
        }
        autoHideController.update(panels: Array(panels.values))
        return didChange
    }
}
