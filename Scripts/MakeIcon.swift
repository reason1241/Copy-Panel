import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1])
let darkTeal = NSColor(srgbRed: 0.04, green: 0.33, blue: 0.35, alpha: 1)
let lightTeal = NSColor(srgbRed: 0.06, green: 0.60, blue: 0.56, alpha: 1)
let mint = NSColor(srgbRed: 0.67, green: 0.95, blue: 0.87, alpha: 1)

func render(pixels: Int) -> Data {
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.cgContext.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)

    let tile = NSBezierPath(
        roundedRect: NSRect(x: 72, y: 72, width: 880, height: 880),
        xRadius: 195, yRadius: 195
    )
    NSGradient(starting: darkTeal, ending: lightTeal)!.draw(in: tile, angle: 55)

    mint.withAlphaComponent(0.62).setFill()
    NSBezierPath(
        roundedRect: NSRect(x: 394, y: 356, width: 354, height: 370),
        xRadius: 47, yRadius: 47
    ).fill()

    NSColor.white.setFill()
    NSBezierPath(
        roundedRect: NSRect(x: 276, y: 273, width: 366, height: 378),
        xRadius: 47, yRadius: 47
    ).fill()

    darkTeal.withAlphaComponent(0.8).setFill()
    for (index, width) in [218.0, 218.0, 136.0].enumerated() {
        NSBezierPath(
            roundedRect: NSRect(x: 340, y: 528 - Double(index) * 70, width: width, height: 25),
            xRadius: 12.5, yRadius: 12.5
        ).fill()
    }

    NSGraphicsContext.restoreGraphicsState()
    return bitmap.representation(using: .png, properties: [:])!
}

// ICNS stores each image with a four-character type and a big-endian length.
func chunk(_ type: String, _ contents: Data) -> Data {
    var chunk = Data(type.utf8)
    var length = UInt32(contents.count + 8).bigEndian
    withUnsafeBytes(of: &length) { chunk.append(contentsOf: $0) }
    chunk.append(contents)
    return chunk
}

let representations = [
    ("icp4", 16), ("icp5", 32), ("ic11", 32), ("ic12", 64),
    ("ic07", 128), ("ic08", 256), ("ic13", 256), ("ic09", 512),
    ("ic14", 512), ("ic10", 1024),
]
var contents = Data()
for (type, pixels) in representations {
    contents.append(chunk(type, render(pixels: pixels)))
}
try chunk("icns", contents).write(to: output)
