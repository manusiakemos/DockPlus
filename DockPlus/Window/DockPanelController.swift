import AppKit
import SwiftUI

/// Per-display values the dock view needs to lay itself out.
@Observable
final class DockPanelLayout {
    private(set) var position: DockPosition
    private(set) var availableLength: CGFloat

    init(screen: NSScreen, position: DockPosition) {
        self.position = position
        availableLength = DockGeometry.availableLength(in: screen.visibleFrame, position: position)
    }

    func update(screen: NSScreen, position: DockPosition) {
        self.position = position
        availableLength = DockGeometry.availableLength(in: screen.visibleFrame, position: position)
    }
}

/// The dock panel of a single display.
final class DockPanelController {
    private(set) var screen: NSScreen
    private(set) var isRevealed = true

    private let panel: DockPanel
    private let backdrop = NSVisualEffectView()
    private let layout: DockPanelLayout
    private var contentSize: CGSize = .zero

    var position: DockPosition { layout.position }
    var frame: NSRect { panel.frame }

    init(
        screen: NSScreen, position: DockPosition, viewModel: DockViewModel,
        preferencesManager: PreferencesManager
    ) {
        self.screen = screen
        layout = DockPanelLayout(screen: screen, position: position)
        panel = DockPanel(
            contentRect: NSRect(x: 0, y: 0, width: 70, height: 70),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        backdrop.material = .popover
        backdrop.state = .active
        backdrop.blendingMode = .behindWindow

        let hosting = NSHostingView(
            rootView: DockContainerView(
                viewModel: viewModel,
                preferencesManager: preferencesManager,
                layout: layout,
                onSizeChange: { [weak self] size in
                    // Resizing the window inside SwiftUI's layout pass is not allowed.
                    DispatchQueue.main.async { self?.contentSizeDidChange(size) }
                }
            ))
        // The panel follows the size reported by the view, not Auto Layout.
        hosting.sizingOptions = []
        hosting.frame = backdrop.bounds
        hosting.autoresizingMask = [.width, .height]
        backdrop.addSubview(hosting)
        panel.contentView = backdrop
    }

    func update(screen: NSScreen, position: DockPosition) {
        self.screen = screen
        layout.update(screen: screen, position: position)
        reposition()
    }

    func close() {
        panel.close()
    }

    func reveal() {
        guard !isRevealed else { return }
        isRevealed = true
        let target = targetFrame
        if !panel.isVisible {
            panel.alphaValue = 0
            panel.setFrame(DockGeometry.hiddenFrame(for: target, position: position), display: false)
        }
        panel.orderFrontRegardless()
        animate(to: target, alpha: 1, timing: .easeOut) { [weak self] in
            // The animation overrides any resize that happened while it ran.
            self?.reposition()
        }
    }

    func hide() {
        guard isRevealed else { return }
        isRevealed = false
        let target = DockGeometry.hiddenFrame(for: targetFrame, position: position)
        animate(to: target, alpha: 0, timing: .easeIn) { [weak self] in
            guard let self, !self.isRevealed else { return }
            self.panel.orderOut(nil)
        }
    }

    private var targetFrame: NSRect {
        DockGeometry.panelFrame(
            contentSize: contentSize, visibleFrame: screen.visibleFrame, position: position)
    }

    private func contentSizeDidChange(_ size: CGSize) {
        contentSize = size
        backdrop.maskImage = .roundedMask(radius: DockGeometry.cornerRadius(for: size))
        reposition()
        panel.invalidateShadow()
    }

    private func reposition() {
        guard isRevealed, contentSize != .zero else { return }
        panel.setFrame(targetFrame, display: true)
        if !panel.isVisible {
            panel.orderFrontRegardless()
        }
    }

    private func animate(
        to frame: NSRect, alpha: CGFloat, timing: CAMediaTimingFunctionName,
        completion: (@MainActor () -> Void)? = nil
    ) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            context.timingFunction = CAMediaTimingFunction(name: timing)
            panel.animator().setFrame(frame, display: true)
            panel.animator().alphaValue = alpha
        } completionHandler: {
            MainActor.assumeIsolated { completion?() }
        }
    }
}

extension NSImage {
    /// A stretchable mask that also shapes the window shadow, which a layer corner radius does not.
    fileprivate static func roundedMask(radius: CGFloat) -> NSImage {
        let side = radius * 2 + 1
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}
