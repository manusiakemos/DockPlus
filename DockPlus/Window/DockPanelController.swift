import AppKit
import SwiftUI

final class DockPanelController {
    private var panel: DockPanel?
    private var hostingView: NSHostingView<DockContainerView>?
    private var frameObserver: NSObjectProtocol?
    private var screenObserver: NSObjectProtocol?
    private let viewModel: DockViewModel
    private let screenManager: ScreenManager
    private let preferencesManager: PreferencesManager

    var targetScreen: NSScreen {
        screenManager.screen(for: preferencesManager.targetScreenID)
            ?? NSScreen.main
            ?? NSScreen.screens[0]
    }

    var panelFrame: NSRect? {
        panel?.frame
    }

    init(viewModel: DockViewModel, screenManager: ScreenManager, preferencesManager: PreferencesManager) {
        self.viewModel = viewModel
        self.screenManager = screenManager
        self.preferencesManager = preferencesManager
    }

    func showDock() {
        guard panel == nil else { return }

        let panel = DockPanel(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 70),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        let visualEffect = NSVisualEffectView()
        visualEffect.material = .hudWindow
        visualEffect.state = .active
        visualEffect.blendingMode = .behindWindow
        visualEffect.wantsLayer = true
        visualEffect.layer?.cornerRadius = 16
        visualEffect.layer?.masksToBounds = true
        visualEffect.autoresizingMask = [.width, .height]

        let hosting = NSHostingView(rootView: DockContainerView(viewModel: viewModel, preferencesManager: preferencesManager))
        hosting.translatesAutoresizingMaskIntoConstraints = false

        visualEffect.addSubview(hosting)
        NSLayoutConstraint.activate([
            hosting.topAnchor.constraint(equalTo: visualEffect.topAnchor),
            hosting.bottomAnchor.constraint(equalTo: visualEffect.bottomAnchor),
            hosting.leadingAnchor.constraint(equalTo: visualEffect.leadingAnchor),
            hosting.trailingAnchor.constraint(equalTo: visualEffect.trailingAnchor),
        ])

        panel.contentView = visualEffect
        self.panel = panel
        self.hostingView = hosting

        hosting.postsFrameChangedNotifications = true
        frameObserver = NotificationCenter.default.addObserver(
            forName: NSView.frameDidChangeNotification,
            object: hosting,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.repositionPanel()
            }
        }

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.repositionPanel()
            }
        }

        repositionPanel()
        panel.orderFrontRegardless()
    }

    func showPanel(animated: Bool = false) {
        guard let panel else { return }
        repositionPanel()

        if animated {
            let targetFrame = panel.frame
            let hiddenFrame = hiddenFrame(for: targetFrame)
            panel.setFrame(hiddenFrame, display: false)
            panel.orderFrontRegardless()
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.2
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                panel.animator().setFrame(targetFrame, display: true)
            }
        } else {
            panel.orderFrontRegardless()
        }
    }

    func hidePanel(animated: Bool = false) {
        guard let panel else { return }
        if animated {
            let currentFrame = panel.frame
            let target = hiddenFrame(for: currentFrame)
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.2
                context.timingFunction = CAMediaTimingFunction(name: .easeIn)
                panel.animator().setFrame(target, display: true)
            } completionHandler: { [weak panel] in
                panel?.orderOut(nil)
            }
        } else {
            panel.orderOut(nil)
        }
    }

    func repositionPanel() {
        guard let panel, let hostingView else { return }
        let screen = targetScreen
        let position = preferencesManager.dockPosition

        hostingView.layoutSubtreeIfNeeded()
        let contentSize = hostingView.fittingSize

        let visibleFrame = screen.visibleFrame
        let frame: NSRect

        switch position {
        case .bottom:
            let width = max(contentSize.width, 200)
            let height = max(contentSize.height, 70)
            let x = visibleFrame.origin.x + (visibleFrame.width - width) / 2
            let y = visibleFrame.origin.y + 4
            frame = NSRect(x: x, y: y, width: width, height: height)

        case .left:
            let width = max(contentSize.width, 70)
            let height = max(contentSize.height, 200)
            let x = visibleFrame.origin.x + 4
            let y = visibleFrame.origin.y + (visibleFrame.height - height) / 2
            frame = NSRect(x: x, y: y, width: width, height: height)
        }

        panel.setFrame(frame, display: true)
    }

    private func hiddenFrame(for visibleFrame: NSRect) -> NSRect {
        switch preferencesManager.dockPosition {
        case .bottom:
            return NSRect(
                x: visibleFrame.origin.x,
                y: visibleFrame.origin.y - visibleFrame.height,
                width: visibleFrame.width,
                height: visibleFrame.height
            )
        case .left:
            return NSRect(
                x: visibleFrame.origin.x - visibleFrame.width,
                y: visibleFrame.origin.y,
                width: visibleFrame.width,
                height: visibleFrame.height
            )
        }
    }
}
