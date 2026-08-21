// Renders AppIcon.icns: rounded-rect gradient tile with "{ }" glyphs.
// Usage: swift makeicon.swift <output-dir>
import Cocoa

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."
let iconset = outDir + "/AppIcon.iconset"
try? FileManager.default.createDirectory(atPath: iconset, withIntermediateDirectories: true)

func draw(_ px: Int) -> NSImage {
    let s = CGFloat(px)
    let img = NSImage(size: NSSize(width: s, height: s))
    img.lockFocus()
    let inset = s * 0.09
    let rect = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let path = NSBezierPath(roundedRect: rect, xRadius: s * 0.2, yRadius: s * 0.2)
    let grad = NSGradient(starting: NSColor(calibratedRed: 0.16, green: 0.42, blue: 0.85, alpha: 1),
                          ending: NSColor(calibratedRed: 0.07, green: 0.22, blue: 0.52, alpha: 1))!
    grad.draw(in: path, angle: -90)

    let text = "{ }" as NSString
    let font = NSFont.monospacedSystemFont(ofSize: s * 0.42, weight: .semibold)
    let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor.white]
    let ts = text.size(withAttributes: attrs)
    text.draw(at: NSPoint(x: (s - ts.width) / 2, y: (s - ts.height) / 2), withAttributes: attrs)
    img.unlockFocus()
    return img
}

for (name, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64),
                   ("128x128", 128), ("128x128@2x", 256), ("256x256", 256),
                   ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
    let img = draw(px)
    guard let tiff = img.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let png = rep.representation(using: .png, properties: [:]) else { continue }
    try! png.write(to: URL(fileURLWithPath: "\(iconset)/icon_\(name).png"))
}
print("iconset written to \(iconset)")
