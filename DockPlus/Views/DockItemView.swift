import SwiftUI

struct DockItemView: View {
    let item: DockItem
    let icon: NSImage
    let iconSize: Double
    let action: () -> Void

    @State private var isHovering = false
    @State private var bounceOffset: CGFloat = 0

    private var itemWidth: CGFloat { iconSize + 10 }
    private var itemHeight: CGFloat { iconSize + 18 }
    private var dotSize: CGFloat { item.isActive ? 5 : 3 }

    var body: some View {
        VStack(spacing: 2) {
            Image(nsImage: icon)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: iconSize, height: iconSize)
                .scaleEffect(isHovering ? 1.15 : 1.0)
                .offset(y: bounceOffset)
                .animation(.spring(response: 0.3, dampingFraction: 0.6), value: bounceOffset)
                .animation(.easeInOut(duration: 0.15), value: isHovering)

            Circle()
                .fill(Color.white)
                .frame(width: dotSize, height: dotSize)
                .opacity(item.isRunning ? 1 : 0)
        }
        .frame(width: itemWidth, height: itemHeight)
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
