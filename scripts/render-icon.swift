// Draws the app icon at every size: swift scripts/render-icon.swift
import AppKit

let output = URL(fileURLWithPath: "DockPlus/Assets.xcassets/AppIcon.appiconset")

func color(_ hex: UInt32) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

func render(pixels: Int) -> Data {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let context = CGContext(
        data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // Drawn on a 1024 grid. The tile is 824 wide, as in Apple's icon template.
    context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)

    func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
        CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    context.addPath(rounded(CGRect(x: 100, y: 100, width: 824, height: 824), 186))
    context.setFillColor(color(0x121317))
    context.fillPath()

    context.setFillColor(color(0xF8F9FC))
    context.addPath(rounded(CGRect(x: 484, y: 464, width: 56, height: 280), 28))
    context.fillPath()
    context.addPath(rounded(CGRect(x: 372, y: 576, width: 280, height: 56), 28))
    context.fillPath()

    context.addPath(rounded(CGRect(x: 252, y: 280, width: 520, height: 88), 44))
    context.clip()
    let spectrum = CGGradient(
        colorsSpace: space,
        colors: [0x3279F9, 0x4FA3FF, 0x34A853, 0xFBBC04, 0xEA4335].map(color) as CFArray,
        locations: [0, 0.22, 0.46, 0.7, 1])!
    context.drawLinearGradient(
        spectrum, start: CGPoint(x: 252, y: 0), end: CGPoint(x: 772, y: 0), options: [])

    return NSBitmapImageRep(cgImage: context.makeImage()!).representation(using: .png, properties: [:])!
}

for size in [16, 32, 128, 256, 512] {
    try render(pixels: size).write(to: output.appendingPathComponent("icon_\(size)x\(size).png"))
    try render(pixels: size * 2).write(to: output.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
