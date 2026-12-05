// Draws the Cursor Blip app icon (1024x1024 PNG). Usage: make-icon <output.png>
import Cocoa

let size: CGFloat = 1024
let img = NSImage(size: NSSize(width: size, height: size))
img.lockFocus()

// Dark rounded-square body on the standard macOS icon grid.
let body = NSRect(x: 100, y: 100, width: 824, height: 824)
let bg = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)
NSGradient(colors: [NSColor(srgbRed: 0.08, green: 0.14, blue: 0.11, alpha: 1),
                    NSColor(srgbRed: 0.02, green: 0.04, blue: 0.03, alpha: 1)])!.draw(in: bg, angle: -90)

let green = NSColor(srgbRed: 0.10, green: 0.85, blue: 0.35, alpha: 1)
let center = CGPoint(x: 450, y: 640)
let r: CGFloat = 235

// Halo
let halo = NSRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r)
green.withAlphaComponent(0.20).setFill()
NSBezierPath(ovalIn: halo).fill()
let outer = NSBezierPath(ovalIn: halo.insetBy(dx: -14, dy: -14))
NSColor.white.withAlphaComponent(0.9).setStroke()
outer.lineWidth = 8
outer.stroke()
let ring = NSBezierPath(ovalIn: halo)
green.setStroke()
ring.lineWidth = 30
ring.stroke()

// Big arrow, tip on the halo's centre.
let k: CGFloat = 21
let pts: [(CGFloat, CGFloat)] = [(0, 0), (0, 16), (3.8, 12.4), (6.6, 18.8), (9.2, 17.6), (6.5, 11.4), (11.5, 11.4)]
let arrow = NSBezierPath()
for (i, p) in pts.enumerated() {
    let pt = CGPoint(x: center.x + p.0 * k, y: center.y - p.1 * k)   // y grows downward in the shape
    if i == 0 { arrow.move(to: pt) } else { arrow.line(to: pt) }
}
arrow.close()
arrow.lineJoinStyle = .round
NSColor.black.setStroke()
arrow.lineWidth = 40
arrow.stroke()
NSColor.white.setStroke()
arrow.lineWidth = 24
arrow.stroke()
green.setFill()
arrow.fill()

img.unlockFocus()

guard let tiff = img.tiffRepresentation,
      let rep = NSBitmapImageRep(data: tiff),
      let png = rep.representation(using: .png, properties: [:]) else {
    FileHandle.standardError.write(Data("icon render failed\n".utf8))
    exit(1)
}
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon-1024.png"
try png.write(to: URL(fileURLWithPath: out))
