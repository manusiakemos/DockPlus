import SwiftUI

struct Card<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spaceMD) {
            Text(title)
                .textStyle(Theme.heading)
                .foregroundStyle(Theme.onSurface)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .padding(Theme.spaceLG)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surfaceContainer, in: .rect(cornerRadius: Theme.radiusLG))
    }
}

/// A label with optional detail text on the left and a control on the right.
struct SettingRow<Control: View>: View {
    let title: String
    var detail: String?
    @ViewBuilder let control: Control

    var body: some View {
        HStack(spacing: Theme.spaceMD) {
            SettingLabel(title: title, detail: detail)
            Spacer(minLength: 0)
            control
        }
    }
}

struct SettingLabel: View {
    let title: String
    var detail: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .textStyle(Theme.body)
                .foregroundStyle(Theme.onSurface)
            if let detail {
                Text(detail)
                    .textStyle(Theme.caption)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
        }
    }
}

struct SettingToggle: View {
    let title: String
    var detail: String?
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            SettingLabel(title: title, detail: detail)
        }
        .toggleStyle(PillToggleStyle())
    }
}

private struct PillToggleStyle: ToggleStyle {
    @FocusState private var isFocused: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: Theme.spaceMD) {
                configuration.label
                Spacer(minLength: 0)
                Capsule()
                    .fill(configuration.isOn ? Theme.primary : Theme.surface)
                    .strokeBorder(configuration.isOn ? Theme.primary : Theme.onSurfaceVariant, lineWidth: 1.5)
                    .frame(width: 40, height: 24)
                    .overlay(alignment: configuration.isOn ? .trailing : .leading) {
                        Circle()
                            .fill(configuration.isOn ? Theme.onPrimary : Theme.onSurfaceVariant)
                            .padding(5)
                    }
                    .focusRing(isFocused, in: Capsule())
                    .animation(reduceMotion ? nil : Theme.move, value: configuration.isOn)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.5)
        .focused($isFocused)
        .focusEffectDisabled()
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) { configuration.label }
        }
    }
}

/// Full-width segmented control: the selected segment is a raised pill.
struct SegmentedPills<Value: Hashable>: View {
    let label: String
    let options: [(value: Value, title: String)]
    @Binding var selection: Value

    @FocusState private var focusedTitle: String?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: Theme.spaceXS) {
            ForEach(options, id: \.title) { option in
                let isSelected = option.value == selection
                Button {
                    selection = option.value
                } label: {
                    Text(option.title)
                        .textStyle(Theme.body)
                        .foregroundStyle(isSelected ? Theme.onSurface : Theme.onSurfaceVariant)
                        .frame(maxWidth: .infinity)
                        .frame(height: 28)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(Theme.surface)
                                    .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .focused($focusedTitle, equals: option.title)
                .focusEffectDisabled()
                .focusRing(focusedTitle == option.title, in: Capsule())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(Theme.spaceXS)
        .background(Theme.secondary, in: .capsule)
        .overlay(Capsule().strokeBorder(Theme.outlineVariant))
        .animation(reduceMotion ? nil : Theme.move, value: selection)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label)
    }
}

extension View {
    func focusRing(_ isVisible: Bool, in shape: some InsettableShape) -> some View {
        overlay(shape.inset(by: -3).stroke(Theme.accentBlue, lineWidth: 2).opacity(isVisible ? 1 : 0))
    }
}

struct SecondaryPillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SecondaryPill(configuration: configuration)
    }

    private struct SecondaryPill: View {
        let configuration: Configuration
        @State private var isHovering = false
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .textStyle(Theme.body)
                .foregroundStyle(Theme.onSurface)
                .padding(.horizontal, Theme.spaceMD)
                .frame(height: 36)
                .background(isHovering ? Theme.stateHover : .clear, in: .capsule)
                .background(Theme.secondary, in: .capsule)
                .overlay(Capsule().strokeBorder(Theme.outlineVariant))
                .contentShape(Capsule())
                .opacity(isEnabled ? 1 : 0.5)
                .scaleEffect(configuration.isPressed ? 0.98 : 1)
                .animation(Theme.hover, value: isHovering)
                .onHover { isHovering = $0 }
        }
    }
}
