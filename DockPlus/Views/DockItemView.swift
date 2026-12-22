import SwiftUI

struct DockItemView: View {
    let item: DockItem
    let icon: NSImage
    let iconSize: Double
    let isVertical: Bool
    let action: () -> Void

    @State private var isHovering = false
    @State private var bounceOffset: CGFloat = 0

    private var length: CGFloat { iconSize + DockGeometry.itemPadding }
    private var thickness: CGFloat { iconSize + 18 }
    private var dotSize: CGFloat { item.isActive ? 5 : 3 }

    var body: some View {
        // The running indicator sits on the screen-edge side of the icon.
        let stack = isVertical
            ? AnyLayout(HStackLayout(spacing: 2))
            : AnyLayout(VStackLayout(spacing: 2))

        stack {
            if isVertical { indicator }

            Image(nsImage: icon)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: iconSize, height: iconSize)
                .scaleEffect(isHovering ? 1.15 : 1.0)
                .offset(y: bounceOffset)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: bounceOffset)
                .animation(.easeInOut(duration: 0.15), value: isHovering)

            if !isVertical { indicator }
        }
        .frame(width: isVertical ? thickness : length, height: isVertical ? length : thickness)
        .contentShape(Rectangle())
        .onHover { hovering in
            isHovering = hovering
        }
        .onTapGesture {
            action()
        }
        .help(item.name)
        .onChange(of: item.isLaunching) { _, launching in
            if launching {
                startBounce()
            }
        }
    }

    private var indicator: some View {
        Circle()
            .fill(Color.white)
            .frame(width: dotSize, height: dotSize)
            .frame(width: 5, height: 5)
            .opacity(item.isRunning ? 1 : 0)
    }

    private func startBounce() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.3).repeatCount(3)) {
            bounceOffset = -12
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            withAnimation {
                bounceOffset = 0
            }
        }
    }
}
