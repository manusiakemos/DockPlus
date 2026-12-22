import SwiftUI

struct DockItemView: View {
    let item: DockItem
    let icon: NSImage
    let iconSize: Double
    let position: DockPosition
    let action: () -> Void

    @State private var isHovering = false
    @State private var bounceCount = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isVertical: Bool { position.isVertical }
    private var length: CGFloat { iconSize + DockGeometry.itemPadding }
    private var thickness: CGFloat { iconSize + DockGeometry.itemThicknessPadding }

    var body: some View {
        // The running indicator sits on the screen-edge side of the icon.
        let stack = isVertical
            ? AnyLayout(HStackLayout(spacing: 3))
            : AnyLayout(VStackLayout(spacing: 3))

        stack {
            if position == .left { indicator }

            Image(nsImage: icon)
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

            if position != .left { indicator }
        }
        .frame(width: isVertical ? thickness : length, height: isVertical ? length : thickness)
        .background(isHovering ? Theme.stateHover : .clear, in: .rect(cornerRadius: Theme.radiusSM))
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

    /// A dot for running apps, stretched to a pill for the active one.
    private var indicator: some View {
        let pillLength: CGFloat = item.isActive ? 12 : 3
        return Capsule()
            .fill(item.isActive ? Theme.onSurface : Theme.onSurfaceVariant)
            .frame(width: isVertical ? 3 : pillLength, height: isVertical ? pillLength : 3)
            .opacity(item.isRunning ? 1 : 0)
            .animation(reduceMotion ? nil : Theme.move, value: item.isActive)
    }
}
