import CoreGraphics

/// Layout maths for one dock panel. Coordinates are AppKit screen coordinates (origin bottom-left).
nonisolated enum DockGeometry {
    static let screenMargin: CGFloat = 8
    static let itemSpacing: CGFloat = 2
    static let itemPadding: CGFloat = 10
    static let itemThicknessPadding: CGFloat = 18
    static let endPadding: CGFloat = 10
    static let sidePadding: CGFloat = 4
    static let separatorLength: CGFloat = 13
    static let minimumIconSize: CGFloat = 16

    static func dockLength(iconSize: CGFloat, itemCount: Int, hasSeparator: Bool) -> CGFloat {
        CGFloat(itemCount) * (iconSize + itemPadding) + fixedLength(itemCount: itemCount, hasSeparator: hasSeparator)
    }

    /// The preferred icon size, reduced when the dock would not fit in `availableLength`.
    static func fittedIconSize(
        preferred: CGFloat, itemCount: Int, hasSeparator: Bool, availableLength: CGFloat
    ) -> CGFloat {
        guard itemCount > 0 else { return preferred }
        let room = availableLength - fixedLength(itemCount: itemCount, hasSeparator: hasSeparator)
        let largest = (room / CGFloat(itemCount) - itemPadding).rounded(.down)
        return min(preferred, max(minimumIconSize, largest))
    }

    private static func fixedLength(itemCount: Int, hasSeparator: Bool) -> CGFloat {
        let children = itemCount + (hasSeparator ? 1 : 0)
        return CGFloat(max(children - 1, 0)) * itemSpacing
            + (hasSeparator ? separatorLength : 0)
            + 2 * endPadding
    }

    /// Half the panel's thickness at most, so docks with small icons become a pill.
    static func cornerRadius(for size: CGSize) -> CGFloat {
        min(24, min(size.width, size.height) / 2)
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
