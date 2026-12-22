import AppKit

/// The surface behind the dock items. It gives the panel its shape.
protocol DockBackdrop: NSView {
    var cornerRadius: CGFloat { get set }
    func embed(_ content: NSView)
}

/// The native Dock's glass, or a blur before macOS 26.
func makeDockBackdrop() -> any DockBackdrop {
    if #available(macOS 26.0, *) {
        GlassBackdrop()
    } else {
        BlurBackdrop()
    }
}

@available(macOS 26.0, *)
private final class GlassBackdrop: NSGlassEffectView, DockBackdrop {
    func embed(_ content: NSView) {
        style = .clear
        contentView = content
        updateTint()

        // Glass this small turns white over a bright background and dark over a dark one, which the
        // native Dock does not do. There is no public setting for it.
        if responds(to: Selector(("set_adaptiveAppearance:"))) {
            setValue(1, forKey: "_adaptiveAppearance")
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateTint()
    }

    /// Measured from the native Dock.
    private func updateTint() {
        let isDark = effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        tintColor = isDark ? NSColor(white: 0, alpha: 0.28) : NSColor(white: 0.47, alpha: 0.39)
    }
}

private final class BlurBackdrop: NSVisualEffectView, DockBackdrop {
    var cornerRadius: CGFloat = 0 {
        didSet { maskImage = Self.roundedMask(radius: cornerRadius) }
    }

    func embed(_ content: NSView) {
        material = .popover
        state = .active
        blendingMode = .behindWindow
        content.frame = bounds
        content.autoresizingMask = [.width, .height]
        addSubview(content)
    }

    /// A stretchable mask that also shapes the window shadow, which a layer corner radius does not.
    private static func roundedMask(radius: CGFloat) -> NSImage {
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
