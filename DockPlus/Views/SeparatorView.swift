import SwiftUI

struct SeparatorView: View {
    let isVertical: Bool
    let iconSize: CGFloat

    var body: some View {
        let length = DockGeometry.separatorLength(iconSize: iconSize)
        let width = DockGeometry.separatorWidth(iconSize: iconSize)
        Rectangle()
            .fill(GlassMark(opacity: 0.24))
            .frame(width: isVertical ? width : 1, height: isVertical ? 1 : width)
            .frame(width: isVertical ? nil : length, height: isVertical ? length : nil)
    }
}

/// Darkens the glass, or lightens it in dark mode, like the marks in the native Dock.
struct GlassMark: ShapeStyle {
    let opacity: Double

    func resolve(in environment: EnvironmentValues) -> some ShapeStyle {
        environment.colorScheme == .dark
            ? Color.white.opacity(opacity).blendMode(.plusLighter)
            : Color.black.opacity(opacity).blendMode(.plusDarker)
    }
}
