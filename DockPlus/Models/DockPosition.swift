import CoreGraphics

/// The screen edge a dock sits on.
nonisolated enum DockPosition: String, CaseIterable, Sendable {
    case left
    case bottom
    case right

    var label: String {
        switch self {
        case .left: "Left"
        case .bottom: "Bottom"
        case .right: "Right"
        }
    }

    var isVertical: Bool { self != .bottom }

    func offset(awayFromEdge distance: CGFloat) -> CGSize {
        switch self {
        case .left: CGSize(width: distance, height: 0)
        case .right: CGSize(width: -distance, height: 0)
        case .bottom: CGSize(width: 0, height: -distance)
        }
    }
}
