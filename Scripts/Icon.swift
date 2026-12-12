import AppKit
// Generate each macOS icon scale from the same vector paths.
let folder = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    .init(srgbRed: r, green: g, blue: b, alpha: a)
}
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = size * scale
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let context = NSGraphicsContext(bitmapImageRep: rep)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        let k = CGFloat(pixels) / 1024
        context.cgContext.scaleBy(x: k, y: k)
        let base = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 190, yRadius: 190)
        NSGraphicsContext.saveGraphicsState()
        context.cgContext.setShadow(offset: CGSize(width: 0, height: -13*k), blur: 19*k, color: color(0,0,0,0.30).cgColor)
        color(0.7,0.03,0.13).setFill(); base.fill()
        NSGraphicsContext.restoreGraphicsState()
        NSGradient(colors: [color(0.81,0.02,0.17), color(0.99,0.10,0.18), color(1,0.37,0.34)])!.draw(in: base, angle: 79)
        base.addClip()
        let ribbon = NSBezierPath()
        ribbon.move(to: .init(x: 0,y: 275))
        ribbon.curve(to: .init(x: 1050,y: 710), controlPoint1: .init(x: 350,y: 80), controlPoint2: .init(x: 520,y: 835))
        ribbon.line(to: .init(x: 1040,y: 0)); ribbon.line(to: .zero); ribbon.close()
        NSGradient(starting: color(0.5,0,0.17,0.02), ending: color(0.65,0,0.15,0.32))!.draw(in:ribbon, angle: 40)
        base.lineWidth = 12
        color(1,1,1,0.21).setStroke(); base.stroke()
        let play = NSBezierPath()
        play.move(to: .init(x: 369, y: 703))
        play.curve(to: .init(x: 447,y: 748), controlPoint1: .init(x: 369,y: 749), controlPoint2: .init(x: 403,y: 773))
        play.line(to: .init(x: 763, y: 559))
        play.curve(to: .init(x: 763,y: 465), controlPoint1: .init(x: 808,y: 533), controlPoint2: .init(x: 808,y: 491))
        play.line(to: .init(x: 447, y: 276))
        play.curve(to: .init(x: 369,y: 321), controlPoint1: .init(x: 403,y: 251), controlPoint2: .init(x: 369,y: 275))
        play.close()
        context.cgContext.setShadow(offset: CGSize(width: 0,height: -13*k), blur: 20*k, color: color(0.56,0,0,0.32).cgColor)
        NSColor.white.setFill(); play.fill()
        NSGradient(starting: color(1,0.91,0.94), ending: .white)!.draw(in: play, angle: 90)
        NSGraphicsContext.restoreGraphicsState()
        let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
        try rep.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent(name))
    }
}

// Encode the PNG-backed ICNS chunks directly so builds work without an IconServices daemon.
func chunk(_ type: String, _ content: Data) -> Data {
    var size = UInt32(content.count + 8).bigEndian
    return Data(type.utf8) + withUnsafeBytes(of: &size) { Data($0) } + content
}
var imageData = Data()
for (size, small, retina) in [(16,"icp4","ic11"), (32,"icp5","ic12"), (128,"ic07","ic13"),
                               (256,"ic08","ic14"), (512,"ic09","ic10")] {
    for (suffix, code) in [("",small), ("@2x",retina)] {
        let png = folder.appendingPathComponent("icon_\(size)x\(size)\(suffix).png")
        imageData += chunk(code, try Data(contentsOf: png))
    }
}
try chunk("icns", imageData).write(to: URL(fileURLWithPath: CommandLine.arguments[2]), options: .atomic)
