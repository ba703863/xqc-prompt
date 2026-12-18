import AppKit
let dir = URL(fileURLWithPath: CommandLine.arguments[1])
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let ctx = NSGraphicsContext(bitmapImageRep: bitmap)!
        NSGraphicsContext.current = ctx
        let factor = CGFloat(pixels) / 1024
        ctx.cgContext.scaleBy(x: factor, y: factor)
        let plate = NSBezierPath(roundedRect: NSRect(x: 90, y: 90, width: 844, height: 844), xRadius: 193, yRadius: 193)
        NSGradient(starting: NSColor(srgbRed: 1, green: 0.56, blue: 0.22, alpha: 1),
                   ending: NSColor(srgbRed: 1, green: 0.26, blue: 0.16, alpha: 1))!.draw(in: plate, angle: -72)
        NSColor(srgbRed: 0.11, green: 0.08, blue: 0.11, alpha: 1).setFill()
        for (i, height) in [130, 302, 497, 246, 360, 181, 95].enumerated() {
            NSBezierPath(roundedRect: NSRect(x: 512 - 3 * 88 - 32 + CGFloat(i) * 88, y: 512 - CGFloat(height) / 2,
                width: 64, height: CGFloat(height)), xRadius: 32, yRadius: 32).fill()
        }
        let file = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent(file))
    }
}
