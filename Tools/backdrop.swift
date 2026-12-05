// Soft gradient backdrop behind the demo windows so recordings never show the user's desktop.
// Usage: backdrop <left> <top> <width> <height> <seconds>   (top-left screen coordinates, primary display 1890 pt tall)
import Cocoa
let a = CommandLine.arguments
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let L = Double(a[1])!, T = Double(a[2])!, W = Double(a[3])!, H = Double(a[4])!, secs = Double(a[5])!
let f = NSRect(x: L, y: 1890 - T - H, width: W, height: H)
let w = NSWindow(contentRect: f, styleMask: .borderless, backing: .buffered, defer: false)
w.level = NSWindow.Level(rawValue: 1)
w.isOpaque = true
let v = NSView(frame: NSRect(origin: .zero, size: f.size))
v.wantsLayer = true
let g = CAGradientLayer()
g.frame = v.bounds
g.colors = [NSColor(calibratedRed: 0.725, green: 0.81, blue: 0.90, alpha: 1).cgColor,
            NSColor(calibratedRed: 0.81, green: 0.82, blue: 0.93, alpha: 1).cgColor,
            NSColor(calibratedRed: 0.89, green: 0.81, blue: 0.91, alpha: 1).cgColor]
g.startPoint = CGPoint(x: 0, y: 1); g.endPoint = CGPoint(x: 1, y: 0)
v.layer = g
w.contentView = v
w.orderFrontRegardless()
DispatchQueue.main.asyncAfter(deadline: .now() + secs) { exit(0) }
app.run()
