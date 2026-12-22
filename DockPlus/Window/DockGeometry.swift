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

    static func availableLength(in visibleFrame: CGRect, isVertical: Bool) -> CGFloat {
        (isVertical ? visibleFrame.height : visibleFrame.width) - 2 * screenMargin
    }

    static func panelFrame(contentSize: CGSize, visibleFrame: CGRect, isVertical: Bool) -> CGRect {
        let origin =
            isVertical
            ? CGPoint(x: visibleFrame.minX + screenMargin, y: visibleFrame.midY - contentSize.height / 2)
            : CGPoint(x: visibleFrame.midX - contentSize.width / 2, y: visibleFrame.minY + screenMargin)
        return CGRect(origin: origin, size: contentSize)
    }

    /// Where the panel fades out to. It moves no further than the margin, so it never
    /// slides onto a neighbouring display.
    static func hiddenFrame(for frame: CGRect, isVertical: Bool) -> CGRect {
        frame.offsetBy(dx: isVertical ? -screenMargin : 0, dy: isVertical ? 0 : -screenMargin)
    }

    /// Whether the pointer is close enough to keep the dock open. The area reaches the screen edge,
    /// because the native Dock can sit between that edge and the panel.
    static func isNear(_ point: CGPoint, panelFrame: CGRect, screenFrame: CGRect, isVertical: Bool) -> Bool {
        var area = panelFrame.insetBy(dx: -20, dy: -20)
        if isVertical {
            area.size.width = area.maxX - screenFrame.minX
            area.origin.x = screenFrame.minX
        } else {
            area.size.height = area.maxY - screenFrame.minY
            area.origin.y = screenFrame.minY
        }
        return screenFrame.contains(point) && area.contains(point)
    }

    /// Whether the pointer touches the dock's edge of `screenFrame`. The pointer passes straight
    /// through an edge shared with another display, so that edge gets a wider band.
    static func isAtEdge(
        _ point: CGPoint, screenFrame: CGRect, allScreenFrames: [CGRect], isVertical: Bool
    ) -> Bool {
        let distance = isVertical ? point.x - screenFrame.minX : point.y - screenFrame.minY
        let isAlongEdge =
            isVertical
            ? (screenFrame.minY..<screenFrame.maxY).contains(point.y)
            : (screenFrame.minX..<screenFrame.maxX).contains(point.x)
        guard isAlongEdge, distance >= 0 else { return false }

        let beyond =
            isVertical
            ? CGPoint(x: screenFrame.minX - 1, y: point.y)
            : CGPoint(x: point.x, y: screenFrame.minY - 1)
        let isShared = allScreenFrames.contains { $0.contains(beyond) }
        return distance <= (isShared ? 8 : 2)
    }
}
