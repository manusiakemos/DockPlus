import AppKit

/// Hides each display's dock when the pointer leaves it and reveals it at that display's edge.
final class AutoHideController {
    private let preferencesManager: PreferencesManager
    private var panels: [DockPanelController] = []
    private var hideTimers: [ObjectIdentifier: Timer] = [:]
    private var globalMonitor: Any?

    init(preferencesManager: PreferencesManager) {
        self.preferencesManager = preferencesManager
    }

    func update(panels: [DockPanelController]) {
        self.panels = panels

        let current = Set(panels.map(ObjectIdentifier.init))
        for id in hideTimers.keys where !current.contains(id) {
            cancelHide(id)
        }

        if preferencesManager.autoHideEnabled {
            start()
        } else {
            stop()
        }
    }

    private func start() {
        guard globalMonitor == nil else { return }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.handleMouseMoved()
            }
        }
    }

    private func stop() {
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
        }
        globalMonitor = nil
        hideTimers.keys.forEach(cancelHide)
        panels.forEach { $0.reveal() }
    }

    private func handleMouseMoved() {
        let pointer = NSEvent.mouseLocation
        for panel in panels {
            if panel.isRevealed {
                if keepsOpen(panel, pointer: pointer) {
                    cancelHide(ObjectIdentifier(panel))
                } else {
                    scheduleHide(panel)
                }
            } else if isAtEdge(of: panel, pointer: pointer) {
                panel.reveal()
            }
        }
    }

    private func isAtEdge(of panel: DockPanelController, pointer: NSPoint) -> Bool {
        DockGeometry.isAtEdge(
            pointer, screenFrame: panel.screen.frame, allScreenFrames: NSScreen.screens.map(\.frame),
            isVertical: preferencesManager.dockPosition.isVertical)
    }

    /// The edge counts even away from the panel; otherwise the dock would hide and reveal in a loop there.
    private func keepsOpen(_ panel: DockPanelController, pointer: NSPoint) -> Bool {
        isAtEdge(of: panel, pointer: pointer)
            || DockGeometry.isNear(
                pointer, panelFrame: panel.frame, screenFrame: panel.screen.frame,
                isVertical: preferencesManager.dockPosition.isVertical)
    }

    private func scheduleHide(_ panel: DockPanelController) {
        let id = ObjectIdentifier(panel)
        guard hideTimers[id] == nil else { return }
        hideTimers[id] = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self, weak panel] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.hideTimers[id] = nil
                // Global monitors do not report movement over our own panel, so check again.
                guard let panel, !self.keepsOpen(panel, pointer: NSEvent.mouseLocation) else { return }
                panel.hide()
            }
        }
    }

    private func cancelHide(_ id: ObjectIdentifier) {
        hideTimers.removeValue(forKey: id)?.invalidate()
    }
}
