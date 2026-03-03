import AppKit

final class AutoHideController {
    private var globalMonitor: Any?
    private var isVisible = true
    private let panelController: DockPanelController
    private let preferencesManager: PreferencesManager
    private var hideTimer: Timer?

    init(panelController: DockPanelController, preferencesManager: PreferencesManager) {
        self.panelController = panelController
        self.preferencesManager = preferencesManager
    }

    func start() {
        guard globalMonitor == nil else { return }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.handleMouseMoved()
            }
        }
    }

    func stop() {
        if let monitor = globalMonitor {
            NSEvent.removeMonitor(monitor)
            globalMonitor = nil
        }
        hideTimer?.invalidate()
        hideTimer = nil
    }

    func updateState() {
        if preferencesManager.autoHideEnabled {
            start()
        } else {
            stop()
            if !isVisible {
                isVisible = true
                panelController.showPanel(animated: true)
            }
        }
    }

    private func handleMouseMoved() {
        guard preferencesManager.autoHideEnabled else { return }

        let mouseLocation = NSEvent.mouseLocation

        if isVisible {
            if let panelFrame = panelController.panelFrame {
                let expandedFrame = panelFrame.insetBy(dx: -20, dy: -10)
                if expandedFrame.contains(mouseLocation) {
                    hideTimer?.invalidate()
                    hideTimer = nil
                    return
                }
            }
            scheduleHide()
        } else {
            let screen = panelController.targetScreen
            let screenFrame = screen.frame

            let isAtEdge: Bool
            switch preferencesManager.dockPosition {
            case .bottom:
                isAtEdge = mouseLocation.y <= screenFrame.origin.y + 2
                    && mouseLocation.x >= screenFrame.origin.x
                    && mouseLocation.x <= screenFrame.origin.x + screenFrame.width
            case .left:
                isAtEdge = mouseLocation.x <= screenFrame.origin.x + 2
                    && mouseLocation.y >= screenFrame.origin.y
                    && mouseLocation.y <= screenFrame.origin.y + screenFrame.height
            }

            if isAtEdge {
                showDock()
            }
        }
    }

    private func showDock() {
        hideTimer?.invalidate()
        hideTimer = nil
        isVisible = true
        panelController.showPanel(animated: true)
    }

    private func scheduleHide() {
        guard hideTimer == nil else { return }
        hideTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.isVisible = false
                self?.panelController.hidePanel(animated: true)
                self?.hideTimer = nil
            }
        }
    }
}
