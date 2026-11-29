import AppKit

// Renders menu bar icon candidates as template images at their real size
// (20 pt, [D-menubar-icon]) on light and dark menu bar colors, at 1x and
// 2x, plus a 4x zoom of the 2x render. Not app code.
// Usage: swift render-comparison.swift <out.png> <label>=<svg> ...

let args = CommandLine.arguments
let outPath = args[1]
let icons: [(String, NSImage)] = args.dropFirst(2).map { arg in
  let parts = arg.split(separator: "=", maxSplits: 1).map(String.init)
  let image = NSImage(contentsOfFile: parts[1]) ?? NSImage()
  image.isTemplate = true
  return (parts[0], image)
}

/// Draws `icon` tinted `color` at `points` into a bitmap of `scale` pixels per point.
func render(_ icon: NSImage, points: CGFloat, scale: CGFloat, color: NSColor, background: NSColor) -> NSBitmapImageRep {
  let pixels = Int(points * scale)
  let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
  let rect = NSRect(x: 0, y: 0, width: pixels, height: pixels)
  background.setFill()
  rect.fill()
  let tinted = NSImage(size: rect.size, flipped: false) { r in
    icon.draw(in: r)
    color.setFill()
    r.fill(using: .sourceAtop)
    return true
  }
  tinted.draw(in: rect)
  NSGraphicsContext.restoreGraphicsState()
  return rep
}

let light = NSColor(white: 0.93, alpha: 1), dark = NSColor(white: 0.17, alpha: 1)
let cell: CGFloat = 200, labelHeight: CGFloat = 30
let rows: [(String, NSColor, NSColor)] = [("Light menu bar", .black, light), ("Dark menu bar", .white, dark)]
let width = cell * CGFloat(icons.count) + 140, height = (cell + labelHeight) * CGFloat(rows.count) + labelHeight
let canvas = NSImage(size: NSSize(width: width, height: height))
canvas.lockFocus()
NSColor.white.setFill()
NSRect(x: 0, y: 0, width: width, height: height).fill()
let font = [NSAttributedString.Key.font: NSFont.systemFont(ofSize: 15, weight: .semibold)]
for (i, (label, _)) in icons.enumerated() {
  (label as NSString).draw(at: NSPoint(x: 140 + CGFloat(i) * cell + 10, y: height - 24), withAttributes: font)
}
for (r, (rowLabel, color, bg)) in rows.enumerated() {
  let top = height - labelHeight - CGFloat(r) * (cell + labelHeight)
  (rowLabel as NSString).draw(at: NSPoint(x: 8, y: top - cell / 2), withAttributes: font)
  for (i, (_, icon)) in icons.enumerated() {
    let x = 140 + CGFloat(i) * cell
    bg.setFill()
    NSRect(x: x + 4, y: top - cell + 4, width: cell - 8, height: cell - 8).fill()
    // Real size: 1x and 2x (2x drawn at half size so it shows as on a Retina screen).
    let one = render(icon, points: 20, scale: 1, color: color, background: bg)
    one.draw(in: NSRect(x: x + 14, y: top - 34, width: 20, height: 20))
    let two = render(icon, points: 20, scale: 2, color: color, background: bg)
    two.draw(in: NSRect(x: x + 50, y: top - 34, width: 20, height: 20))
    // 4x zoom of the 2x pixels, unsmoothed, to judge the shapes.
    NSGraphicsContext.current?.imageInterpolation = .none
    two.draw(in: NSRect(x: x + 20, y: top - cell + 14, width: 160, height: 160), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.none.rawValue])
  }
}
canvas.unlockFocus()
let png = NSBitmapImageRep(data: canvas.tiffRepresentation!)!.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: outPath))
print("wrote \(outPath)")
