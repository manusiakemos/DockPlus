import CoreGraphics

/// Layout maths for one dock panel, measured from the native Dock in macOS 26.
/// Coordinates are AppKit screen coordinates (origin bottom-left).
nonisolated enum DockGeometry {
    static let screenMargin: CGFloat = 5
    static let indicatorSize: CGFloat = 4
    static let indicatorInset: CGFloat = 4
    /// The range of the native Dock.
    static let iconSizes: ClosedRange<Double> = 16...128

    /// The length of one item along the dock.
    static func itemLength(iconSize: CGFloat) -> CGFloat {
        iconSize + (iconSize < 48 ? 2 : 4)
    }

    static func thickness(iconSize: CGFloat) -> CGFloat {
        iconSize + (iconSize < 48 ? 14 : 20)
    }

    /// The space before the first and after the last item.
    static func endPadding(iconSize: CGFloat) -> CGFloat {
        switch iconSize {
        case ..<32: 6
        case ..<48: 3
        default: 8
        }
    }

    /// The space a separator takes along the dock.
    static func separatorLength(iconSize: CGFloat) -> CGFloat {
        (itemLength(iconSize: iconSize) * 0.45).rounded(.up)
    }

    /// The length of the separator line across the dock.
    static func separatorWidth(iconSize: CGFloat) -> CGFloat {
        thickness(iconSize: iconSize) * 0.75 - 1
    }

    static func cornerRadius(for size: CGSize, position: DockPosition) -> CGFloat {
        let thickness = position.isVertical ? size.width : size.height
        return min(thickness * 0.34, min(size.width, size.height) / 2)
    }

    static func dockLength(iconSize: CGFloat, itemCount: Int, hasSeparator: Bool) -> CGFloat {
        CGFloat(itemCount) * itemLength(iconSize: iconSize)
            + (hasSeparator ? separatorLength(iconSize: iconSize) : 0)
            + 2 * endPadding(iconSize: iconSize)
    }

    /// The preferred icon size, reduced when the dock would not fit in `availableLength`.
    static func fittedIconSize(
        preferred: CGFloat, itemCount: Int, hasSeparator: Bool, availableLength: CGFloat
    ) -> CGFloat {
        var size = preferred
        while size > iconSizes.lowerBound,
            dockLength(iconSize: size, itemCount: itemCount, hasSeparator: hasSeparator) > availableLength
        {
            size -= 1
        }
        return size
    }

    static func availableLength(in visibleFrame: CGRect, position: DockPosition) -> CGFloat {
        (position.isVertical ? visibleFrame.height : visibleFrame.width) - 2 * screenMargin
    }

    static func panelFrame(contentSize: CGSize, visibleFrame: CGRect, position: DockPosition) -> CGRect {
        let centred = CGPoint(
            x: visibleFrame.midX - contentSize.width / 2, y: visibleFrame.midY - contentSize.height / 2)
        let origin =
            switch position {
            case .left: CGPoint(x: visibleFrame.minX + screenMargin, y: centred.y)
            case .right: CGPoint(x: visibleFrame.maxX - screenMargin - contentSize.width, y: centred.y)
            case .bottom: CGPoint(x: centred.x, y: visibleFrame.minY + screenMargin)
            }
        return CGRect(origin: origin, size: contentSize)
    }

    /// The screen edges that a window reaches. macOS can leave 8 pt around tiled windows, give or take
    /// a point. Terminal windows are a whole number of characters wide and high, so they can also end
    /// short of the right and bottom edges.
    private struct TouchedEdges {
        let left, right, top, bottom: Bool

        init(of window: CGRect, in visibleFrame: CGRect) {
            left = window.minX - visibleFrame.minX < 10
            right = visibleFrame.maxX - window.maxX < 20
            top = visibleFrame.maxY - window.maxY < 10
            bottom = window.minY - visibleFrame.minY < 30
        }
    }

    private static func isHalf(_ length: CGFloat, of total: CGFloat) -> Bool {
        abs(length - total / 2) < 30
    }

    /// Whether a window that reaches under the dock is in a half or quarter of the screen.
    static func isTile(_ window: CGRect, in visibleFrame: CGRect) -> Bool {
        let edges = TouchedEdges(of: window, in: visibleFrame)
        // An app can also zoom a window to about half the width, but then it is away from the sides.
        return (edges.left || edges.right) && isHalf(window.width, of: visibleFrame.width)
            || isHalf(window.height, of: visibleFrame.height)
    }

    /// The frame of a maximized or tiled window once it leaves `reserved` points free for the dock.
    /// Returns nil for a window that does not reach under the dock, was placed there by hand, or
    /// reaches past the visible frame.
    static func frameClearOfDock(
        _ window: CGRect, visibleFrame: CGRect, position: DockPosition, reserved: CGFloat
    ) -> CGRect? {
        // macOS centres a Terminal window that ends up slightly wider than the screen.
        guard reserved > 0, visibleFrame.insetBy(dx: -10, dy: -0.5).contains(window),
            window.width > visibleFrame.width * 0.3, window.height > visibleFrame.height * 0.3
        else { return nil }

        let edges = TouchedEdges(of: window, in: visibleFrame)
        let spansScreen = (edges.left && edges.right) || (edges.top && edges.bottom)
        let isQuarter =
            (edges.left || edges.right) && (edges.top || edges.bottom)
            && isHalf(window.width, of: visibleFrame.width) && isHalf(window.height, of: visibleFrame.height)
        guard spansScreen || isQuarter else { return nil }

        var frame = window.intersection(visibleFrame)
        switch position {
        case .left where edges.left:
            frame.origin.x += reserved
            frame.size.width -= reserved
        case .right where edges.right:
            frame.size.width -= reserved
        case .bottom where edges.bottom:
            frame.origin.y += reserved
            frame.size.height -= reserved
        default:
            return nil
        }
        return frame
    }

    /// Converts a frame between AppKit's screen coordinates and those of the window server, which
    /// measure from the bottom and from the top of the main display.
    static func flipped(_ frame: CGRect, mainScreenHeight: CGFloat) -> CGRect {
        CGRect(x: frame.minX, y: mainScreenHeight - frame.maxY, width: frame.width, height: frame.height)
    }

    /// The screen that shows most of a window, as its index in `screenFrames`. Returns nil for a window
    /// outside all of them, and for the tiny ones that apps keep for their own use.
    static func screenIndex(of window: CGRect, in screenFrames: [CGRect]) -> Int? {
        guard window.width >= 50, window.height >= 50 else { return nil }
        let areas = screenFrames.map { frame in
            let visible = frame.intersection(window)
            return visible.width * visible.height
        }
        guard let largest = areas.max(), largest > 0 else { return nil }
        return areas.firstIndex(of: largest)
    }

    /// Where the panel fades out to. It moves no further than the margin, so it never
    /// slides onto a neighbouring display.
    static func hiddenFrame(for frame: CGRect, position: DockPosition) -> CGRect {
        switch position {
        case .left: frame.offsetBy(dx: -screenMargin, dy: 0)
        case .right: frame.offsetBy(dx: screenMargin, dy: 0)
        case .bottom: frame.offsetBy(dx: 0, dy: -screenMargin)
        }
    }

    /// Whether the pointer is close enough to keep the dock open. The area reaches the screen edge,
    /// because the native Dock can sit between that edge and the panel.
    static func isNear(
        _ point: CGPoint, panelFrame: CGRect, screenFrame: CGRect, position: DockPosition
    ) -> Bool {
        let area = panelFrame.insetBy(dx: -20, dy: -20)
        guard screenFrame.contains(point) else { return false }
        switch position {
        case .left: return point.x <= area.maxX && (area.minY...area.maxY).contains(point.y)
        case .right: return point.x >= area.minX && (area.minY...area.maxY).contains(point.y)
        case .bottom: return point.y <= area.maxY && (area.minX...area.maxX).contains(point.x)
        }
    }

    /// Whether the pointer touches the dock's edge of `screenFrame`. The pointer passes straight
    /// through an edge shared with another display, so that edge gets a wider band.
    static func isAtEdge(
        _ point: CGPoint, screenFrame: CGRect, allScreenFrames: [CGRect], position: DockPosition
    ) -> Bool {
        guard screenFrame.contains(point) else { return false }
        let distance: CGFloat
        let beyond: CGPoint
        switch position {
        case .left:
            distance = point.x - screenFrame.minX
            beyond = CGPoint(x: screenFrame.minX - 1, y: point.y)
        case .right:
            distance = screenFrame.maxX - point.x
            beyond = CGPoint(x: screenFrame.maxX + 1, y: point.y)
        case .bottom:
            distance = point.y - screenFrame.minY
            beyond = CGPoint(x: point.x, y: screenFrame.minY - 1)
        }
        let isShared = allScreenFrames.contains { $0.contains(beyond) }
        return distance <= (isShared ? 8 : 2)
    }
}
