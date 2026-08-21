// Renders AppIcon.iconset (rounded-rect gradient tile with "{ }") and
// DocIcon.iconset (JSON document page) for the .json file-type icon.
// Usage: swift makeicon.swift <output-dir>
import Cocoa

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."

let brandBlue = NSColor(calibratedRed: 0.16, green: 0.42, blue: 0.85, alpha: 1)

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

func drawDoc(_ px: Int) -> NSImage {
    let s = CGFloat(px)
    let img = NSImage(size: NSSize(width: s, height: s))
    img.lockFocus()
    let x0 = s * 0.16, x1 = s * 0.84, y0 = s * 0.04, y1 = s * 0.96
    let fold = s * 0.20

    let page = NSBezierPath()
    page.move(to: NSPoint(x: x0, y: y0))
    page.line(to: NSPoint(x: x1, y: y0))
    page.line(to: NSPoint(x: x1, y: y1 - fold))
    page.line(to: NSPoint(x: x1 - fold, y: y1))
    page.line(to: NSPoint(x: x0, y: y1))
    page.close()
    NSColor(calibratedWhite: 0.98, alpha: 1).setFill()
    page.fill()
    NSColor(calibratedWhite: 0.78, alpha: 1).setStroke()
    page.lineWidth = max(1, s * 0.012)
    page.stroke()

    let foldPath = NSBezierPath()
    foldPath.move(to: NSPoint(x: x1 - fold, y: y1))
    foldPath.line(to: NSPoint(x: x1 - fold, y: y1 - fold))
    foldPath.line(to: NSPoint(x: x1, y: y1 - fold))
    foldPath.close()
    NSColor(calibratedWhite: 0.86, alpha: 1).setFill()
    foldPath.fill()

    let braces = "{ }" as NSString
    let bFont = NSFont.monospacedSystemFont(ofSize: s * 0.30, weight: .semibold)
    let bAttrs: [NSAttributedString.Key: Any] = [.font: bFont, .foregroundColor: brandBlue]
    let bs = braces.size(withAttributes: bAttrs)
    braces.draw(at: NSPoint(x: (s - bs.width) / 2, y: (s - bs.height) / 2 + s * 0.04), withAttributes: bAttrs)

    let label = "JSON" as NSString
    let lFont = NSFont.monospacedSystemFont(ofSize: s * 0.11, weight: .bold)
    let lAttrs: [NSAttributedString.Key: Any] = [.font: lFont,
                                                 .foregroundColor: NSColor(calibratedWhite: 0.55, alpha: 1)]
    let ls = label.size(withAttributes: lAttrs)
    label.draw(at: NSPoint(x: (s - ls.width) / 2, y: y0 + s * 0.10), withAttributes: lAttrs)
    img.unlockFocus()
    return img
}

for (setName, painter) in [("AppIcon", draw), ("DocIcon", drawDoc)] {
    let iconset = outDir + "/\(setName).iconset"
    try? FileManager.default.createDirectory(atPath: iconset, withIntermediateDirectories: true)
    for (name, px) in [("16x16", 16), ("16x16@2x", 32), ("32x32", 32), ("32x32@2x", 64),
                       ("128x128", 128), ("128x128@2x", 256), ("256x256", 256),
                       ("256x256@2x", 512), ("512x512", 512), ("512x512@2x", 1024)] {
        let img = painter(px)
        guard let tiff = img.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else { continue }
        try! png.write(to: URL(fileURLWithPath: "\(iconset)/icon_\(name).png"))
    }
    print("iconset written to \(iconset)")
}
