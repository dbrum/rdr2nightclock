import AppKit

let output = CommandLine.arguments[1]
let image = NSImage(size: NSSize(width: 1024, height: 1024))
image.lockFocus()
let rect = NSRect(x: 64, y: 64, width: 896, height: 896)
NSColor(calibratedRed: 0.09, green: 0.10, blue: 0.09, alpha: 1).setFill()
NSBezierPath(roundedRect: rect, xRadius: 196, yRadius: 196).fill()
NSColor(calibratedRed: 0.34, green: 0.36, blue: 0.32, alpha: 1).setStroke()
let border = NSBezierPath(roundedRect: rect.insetBy(dx: 2, dy: 2), xRadius: 194, yRadius: 194)
border.lineWidth = 5
border.stroke()
NSColor(calibratedRed: 0.77, green: 0.30, blue: 0.24, alpha: 1).setFill()
NSBezierPath(roundedRect: NSRect(x: 138, y: 330, width: 18, height: 370), xRadius: 9, yRadius: 9).fill()
let gold = NSColor(calibratedRed: 0.84, green: 0.75, blue: 0.57, alpha: 1)
let symbol = NSImage(systemSymbolName: "clock", accessibilityDescription: nil)!
let tinted = NSImage(size: NSSize(width: 480, height: 480))
tinted.lockFocus()
symbol.draw(in: NSRect(x: 0, y: 0, width: 480, height: 480))
gold.setFill()
NSRect(x: 0, y: 0, width: 480, height: 480).fill(using: .sourceAtop)
tinted.unlockFocus()
tinted.draw(in: NSRect(x: 272, y: 355, width: 480, height: 480))
let attributes: [NSAttributedString.Key: Any] = [
    .font: NSFont.monospacedSystemFont(ofSize: 152, weight: .semibold),
    .foregroundColor: NSColor(calibratedRed: 0.95, green: 0.92, blue: 0.87, alpha: 1)
]
let title = NSAttributedString(string: "ToD", attributes: attributes)
title.draw(at: NSPoint(x: (1024 - title.size().width) / 2, y: 155))
image.unlockFocus()
let sizes = [(16, "16x16"), (32, "16x16@2x"), (32, "32x32"), (64, "32x32@2x"),
             (128, "128x128"), (256, "128x128@2x"), (256, "256x256"), (512, "256x256@2x"),
             (512, "512x512"), (1024, "512x512@2x")]
try FileManager.default.createDirectory(atPath: output, withIntermediateDirectories: true)
for (size, name) in sizes {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                 colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    image.draw(in: NSRect(x: 0, y: 0, width: size, height: size))
    NSGraphicsContext.restoreGraphicsState()
    try bitmap.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: output + "/icon_" + name + ".png"))
}
