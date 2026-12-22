import SwiftUI

struct DockItemView: View {
    let item: DockItem
    let icon: Image
    let iconSize: Double
    let position: DockPosition
    let action: () -> Void

    @State private var isHovering = false
    @State private var bounceCount = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let length = DockGeometry.itemLength(iconSize: iconSize)
        let thickness = DockGeometry.thickness(iconSize: iconSize)

        icon
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: iconSize, height: iconSize)
            .scaleEffect(isHovering && !reduceMotion ? 1.08 : 1)
            .keyframeAnimator(initialValue: 0, trigger: bounceCount) { content, lift in
                content.offset(position.offset(awayFromEdge: lift))
            } keyframes: { _ in
                KeyframeTrack {
                    CubicKeyframe(8, duration: 0.18)
                    CubicKeyframe(0, duration: 0.18)
                    CubicKeyframe(5, duration: 0.15)
                    CubicKeyframe(0, duration: 0.15)
                }
            }
            .frame(
                width: position.isVertical ? thickness : length,
                height: position.isVertical ? length : thickness
            )
            .overlay(alignment: position.edgeAlignment) { indicator }
            .contentShape(Rectangle())
            .animation(Theme.hover, value: isHovering)
            .onHover { isHovering = $0 }
            .onTapGesture(perform: action)
            .help(item.name)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(item.name)
            .accessibilityValue(item.isRunning ? "Running" : "")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, action)
            .onChange(of: item.isLaunching) { _, isLaunching in
                if isLaunching && !reduceMotion {
                    bounceCount += 1
                }
            }
    }

    /// A dot for running apps, on the screen-edge side of the icon.
    private var indicator: some View {
        Circle()
            .fill(GlassMark(opacity: 0.5))
            .frame(width: DockGeometry.indicatorSize, height: DockGeometry.indicatorSize)
            .padding(DockGeometry.indicatorInset)
            .opacity(item.isRunning ? 1 : 0)
    }
}

extension DockPosition {
    /// The side of an item that faces the screen edge.
    fileprivate var edgeAlignment: Alignment {
        switch self {
        case .left: .leading
        case .right: .trailing
        case .bottom: .bottom
        }
    }
}
