import SwiftUI

struct SeparatorView: View {
    var isVertical: Bool = false

    var body: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(Color.white.opacity(0.3))
            .frame(width: isVertical ? 40 : 2, height: isVertical ? 2 : 40)
            .padding(isVertical ? .vertical : .horizontal, 4)
    }
}
