import AppKit

/// Hides docks when the pointer leaves them and reveals them at their screen edge.
final class AutoHideController {
    /// Only the docks that hide automatically.
    private var panels: [DockPanelController] = []
    private var hideTimers: [ObjectIdentifier: Timer] = [:]
    private var globalMonitor: Any?

    func update(panels allPanels: [DockPanelController]) {
        panels = allPanels.filter(\.hidesAutomatically)

        let current = Set(panels.map(ObjectIdentifier.init))
        for id in hideTimers.keys where !current.contains(id) {
            cancelHide(id)
        }
        for panel in allPanels where !panel.hidesAutomatically {
            panel.reveal()
        }
        let pointer = NSEvent.mouseLocation
        for panel in panels where panel.isRevealed && !keepsOpen(panel, pointer: pointer) {
            panel.hide()
        }

        if panels.isEmpty {
            stopMonitoring()
        } else {
            startMonitoring()
        }
    }

    private func startMonitoring() {
        guard globalMonitor == nil else { return }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.handleMouseMoved()
            }
        }
    }

    private func stopMonitoring() {
        if let globalMonitor {
            NSEvent.removeMonitor(globalMonitor)
        }
        globalMonitor = nil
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
            position: panel.position)
    }

    /// The edge counts even away from the panel; otherwise the dock would hide and reveal in a loop there.
    private func keepsOpen(_ panel: DockPanelController, pointer: NSPoint) -> Bool {
        isAtEdge(of: panel, pointer: pointer)
            || DockGeometry.isNear(
                pointer, panelFrame: panel.frame, screenFrame: panel.screen.frame,
                position: panel.position)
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
