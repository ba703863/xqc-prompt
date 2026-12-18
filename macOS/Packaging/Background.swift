import AppKit

// Finder positions the app and Applications link at (157, 205) and (483, 205).
let output = URL(fileURLWithPath: CommandLine.arguments[1])
let ink = NSColor(srgbRed: 0.09, green: 0.09, blue: 0.11, alpha: 1)
let ember = NSColor(srgbRed: 1, green: 0.42, blue: 0.23, alpha: 1)
let cream = NSColor(srgbRed: 0.99, green: 0.97, blue: 0.93, alpha: 1)
let size = NSSize(width: 640, height: 380)

func label(_ string: String, _ y: CGFloat, _ font: NSFont, _ color: NSColor) {
    let text = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color])
    text.draw(at: .init(x: (size.width - text.size().width) / 2, y: y))
}

for scale in [1, 2] {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale,
        pixelsHigh: Int(size.height) * scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
        isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.current = context
    context.cgContext.scaleBy(x: CGFloat(scale), y: CGFloat(scale))
    ink.setFill()
    NSRect(origin: .zero, size: size).fill()
    cream.setFill()
    NSRect(x: 0, y: 57, width: 640, height: 211).fill()

    label("Rage Prompt", 309, .systemFont(ofSize: 34, weight: .bold), cream)
    label("Drag the app into Applications", 281, .systemFont(ofSize: 17, weight: .medium), cream)
    label("Open Rage Prompt from Applications to finish setup.", 20, .systemFont(ofSize: 14, weight: .medium), cream)
    ember.setFill()
    for x in [133, 465] {
        for (i, h) in [9, 21, 32, 15, 24, 11, 7].enumerated() {
            let bar = NSRect(x: CGFloat(x + 6 * i), y: 328 - CGFloat(h)/2, width: 4, height: CGFloat(h))
            NSBezierPath(roundedRect: bar, xRadius: 2, yRadius: 2).fill()
        }
    }
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 266, y: 175))
    arrow.line(to: NSPoint(x: 374, y: 175))
    arrow.move(to: NSPoint(x: 352, y: 197))
    arrow.line(to: NSPoint(x: 374, y: 175))
    arrow.line(to: NSPoint(x: 352, y: 153))
    arrow.lineWidth = 8
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    ember.setStroke()
    arrow.stroke()
    let file = scale == 1 ? "background.png" : "background@2x.png"
    try bitmap.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(file))
}
