import AppKit

/// Keeps one dock panel on every display that has a dock position.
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
        var remaining = panels
        panels = [:]

        for screen in screenManager.screens {
            guard let position = preferencesManager.dockPosition(on: screen) else { continue }
            if let panel = remaining.removeValue(forKey: screen.displayID) {
                panel.update(screen: screen, position: position)
                panels[screen.displayID] = panel
            } else {
                panels[screen.displayID] = DockPanelController(
                    screen: screen, position: position, viewModel: viewModel,
                    preferencesManager: preferencesManager)
            }
        }
        remaining.values.forEach { $0.close() }

        autoHideController.update(panels: Array(panels.values))
    }
}
