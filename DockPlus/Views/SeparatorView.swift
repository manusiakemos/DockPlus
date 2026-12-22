import SwiftUI

struct SeparatorView: View {
    let isVertical: Bool
    let length: CGFloat

    var body: some View {
        Rectangle()
            .fill(Theme.outline)
            .frame(width: isVertical ? length : 1, height: isVertical ? 1 : length)
            .frame(
                width: isVertical ? nil : DockGeometry.separatorLength,
                height: isVertical ? DockGeometry.separatorLength : nil
            )
    }
}
