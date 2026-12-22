import AppKit
import CoreText
import SwiftUI

/// Antigravity design tokens. Views take every colour, size and curve from here.
enum Theme {
    // MARK: Colour

    static let surface = dynamic(light: 0xFFFFFF, dark: 0x121317)
    static let surfaceContainer = dynamic(light: 0xF8F9FC, dark: 0x18191D)
    static let onSurface = dynamic(light: 0x121317, dark: 0xF8F9FC)
    static let onSurfaceVariant = dynamic(light: 0x45474D, dark: 0xB2BBC5)
    static let outline = dynamic(light: 0x212226, dark: 0xE6EAF0, lightAlpha: 0.12, darkAlpha: 0.12)
    static let outlineVariant = dynamic(light: 0x212226, dark: 0xE6EAF0, lightAlpha: 0.06, darkAlpha: 0.06)
    static let primary = dynamic(light: 0x121317, dark: 0xFFFFFF)
    static let onPrimary = dynamic(light: 0xFFFFFF, dark: 0x121317)
    static let primaryHover = dynamic(light: 0x2F3034, dark: 0xE6EAF0)
    static let secondary = dynamic(light: 0xB7BFD9, dark: 0xB7BFD9, lightAlpha: 0.1, darkAlpha: 0.2)
    static let stateHover = dynamic(light: 0x212226, dark: 0xE6EAF0, lightAlpha: 0.04, darkAlpha: 0.06)
    static let trackOff = dynamic(light: 0xCDD4DC, dark: 0x45474D)
    static let overlay = dynamic(light: 0xFFFFFF, dark: 0x121317, lightAlpha: 0.72, darkAlpha: 0.72)
    static let accentBlue = Color(nsColor: rgb(0x3279F9))

    private static func dynamic(
        light: UInt32, dark: UInt32, lightAlpha: CGFloat = 1, darkAlpha: CGFloat = 1
    ) -> Color {
        let lightColor = rgb(light, alpha: lightAlpha)
        let darkColor = rgb(dark, alpha: darkAlpha)
        return Color(
            nsColor: NSColor(name: nil) { appearance in
                appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? darkColor : lightColor
            })
    }

    private static func rgb(_ hex: UInt32, alpha: CGFloat = 1) -> NSColor {
        NSColor(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }

    // MARK: Spacing and radius

    static let spaceXS: CGFloat = 4
    static let spaceSM: CGFloat = 8
    static let spaceMD: CGFloat = 16
    static let spaceLG: CGFloat = 24
    static let radiusSM: CGFloat = 8
    static let radiusLG: CGFloat = 24

    // MARK: Motion

    static let hover = Animation.timingCurve(0.25, 0.46, 0.45, 0.94, duration: 0.15)
    static let move = Animation.timingCurve(0.23, 1, 0.32, 1, duration: 0.3)

    // MARK: Type

    struct TextStyle {
        let font: Font
        let tracking: CGFloat
    }

    static let title = style(size: 24, weight: 450, tracking: -0.07)
    static let heading = style(size: 14.5, weight: 500, tracking: 0.16)
    static let body = style(size: 14.5, weight: 400, tracking: 0.16)
    static let caption = style(size: 12.5, weight: 400, tracking: 0.11)

    private static func style(size: CGFloat, weight: CGFloat, tracking: CGFloat) -> TextStyle {
        let weightAxis = 0x7767_6874  // 'wght'
        let attributes: [CFString: Any] = [
            kCTFontFamilyNameAttribute: "Google Sans Flex",
            kCTFontVariationAttribute: [weightAxis: weight],
        ]
        let descriptor = CTFontDescriptorCreateWithAttributes(attributes as CFDictionary)
        return TextStyle(font: Font(CTFontCreateWithFontDescriptor(descriptor, size, nil)), tracking: tracking)
    }

    /// Makes the bundled font available. Call before any view is created.
    static func registerFonts() {
        guard let url = Bundle.main.url(forResource: "GoogleSansFlex", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

extension View {
    func textStyle(_ style: Theme.TextStyle) -> some View {
        font(style.font).tracking(style.tracking)
    }
}
