import AppKit

/// Keeps one dock panel on every enabled display.
final class DockManager {
    private var panels: [CGDirectDisplayID: DockPanelController] = [:]
    private let viewModel: DockViewModel
    private let screenManager: ScreenManager
    private let preferencesManager: PreferencesManager
    private let autoHideController: AutoHideController

    init(viewModel: DockViewModel, screenManager: ScreenManager, preferencesManager: PreferencesManager) {
        self.viewModel = viewModel
        self.screenManager = screenManager
        self.preferencesManager = preferencesManager
        autoHideController = AutoHideController(preferencesManager: preferencesManager)
    }

    /// Call after displays or preferences change.
    func refresh() {
        let enabled = screenManager.screens.filter { preferencesManager.isDockEnabled(on: $0) }
        let enabledIDs = Set(enabled.map(\.displayID))

        for (id, panel) in panels where !enabledIDs.contains(id) {
            panel.close()
            panels[id] = nil
        }

        for screen in enabled {
            if let panel = panels[screen.displayID] {
                panel.update(screen: screen)
            } else {
                panels[screen.displayID] = DockPanelController(
                    screen: screen, viewModel: viewModel, preferencesManager: preferencesManager)
            }
        }

        autoHideController.update(panels: Array(panels.values))
    }
}
