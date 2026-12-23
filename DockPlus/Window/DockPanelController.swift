import AppKit
import SwiftUI

/// Per-display values the dock view needs to lay itself out.
@Observable
final class DockPanelLayout {
    private(set) var screen: NSScreen
    private(set) var position: DockPosition
    private(set) var availableLength: CGFloat

    init(screen: NSScreen, position: DockPosition) {
        self.screen = screen
        self.position = position
        availableLength = DockGeometry.availableLength(in: screen.visibleFrame, position: position)
    }

    func update(screen: NSScreen, position: DockPosition) {
        self.screen = screen
        self.position = position
        availableLength = DockGeometry.availableLength(in: screen.visibleFrame, position: position)
    }
}

/// The dock panel of a single display.
final class DockPanelController {
    private(set) var isRevealed = true
    /// Whether the dock is only shown while the pointer is at it.
    var hidesAutomatically = false
    var onSizeChange: (() -> Void)?

    private let panel: DockPanel
    private let backdrop = makeDockBackdrop()
    private let layout: DockPanelLayout
    /// Zero while the dock has no items.
    private var contentSize: CGSize = .zero

    var screen: NSScreen { layout.screen }
    var position: DockPosition { layout.position }
    var frame: NSRect { panel.frame }
    var isEmpty: Bool { contentSize == .zero }

    /// The space that maximized windows leave free for the dock. The native Dock also adds 1 pt.
    var reservedThickness: CGFloat {
        guard !hidesAutomatically, !isEmpty else { return 0 }
        let thickness = position.isVertical ? contentSize.width : contentSize.height
        return DockGeometry.screenMargin + thickness + 1
    }

    init(
        screen: NSScreen, position: DockPosition, viewModel: DockViewModel,
        preferencesManager: PreferencesManager
    ) {
        layout = DockPanelLayout(screen: screen, position: position)
        panel = DockPanel(
            contentRect: NSRect(x: 0, y: 0, width: 70, height: 70),
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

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
        backdrop.embed(hosting)
        panel.contentView = backdrop
    }

    func update(screen: NSScreen, position: DockPosition) {
        layout.update(screen: screen, position: position)
        reposition()
    }

    func close() {
        panel.close()
    }

    func reveal() {
        guard !isRevealed else { return }
        isRevealed = true
        // An empty dock appears once it has items.
        guard !isEmpty else { return }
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
        guard !isEmpty else {
            panel.orderOut(nil)
            return
        }
        backdrop.cornerRadius = DockGeometry.cornerRadius(for: size, position: position)
        reposition()
        panel.invalidateShadow()
        onSizeChange?()
    }

    private func reposition() {
        guard isRevealed, !isEmpty else { return }
        panel.setFrame(targetFrame, display: true)
        if !panel.isVisible {
            // It can have become empty while it was hidden.
            panel.alphaValue = 1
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
