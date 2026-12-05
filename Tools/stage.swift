// Demo stage for recording Cursor Blip footage. Opens one real, focusable window
// (so Cursor Blip's outline and caret behave exactly as they do with any app).
// Usage: stage <title> <x> <y> <w> <h> <style: light|dark> <text file> [level]
import Cocoa

let a = CommandLine.arguments
let title = a[1]
let rect = NSRect(x: Double(a[2])!, y: Double(a[3])!, width: Double(a[4])!, height: Double(a[5])!)
let dark = a[6] == "dark"
let text = (try? String(contentsOfFile: a[7], encoding: .utf8)) ?? ""
let level = a.count > 8 ? Int(a[8])! : 2

let app = NSApplication.shared
app.setActivationPolicy(.regular)

let win = NSWindow(contentRect: rect, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
win.title = title
win.level = NSWindow.Level(rawValue: level)
win.isReleasedWhenClosed = false
let scroll = NSScrollView(frame: NSRect(origin: .zero, size: rect.size))
scroll.hasVerticalScroller = false
scroll.autoresizingMask = [.width, .height]
let tv = NSTextView(frame: scroll.bounds)
tv.autoresizingMask = [.width, .height]
tv.isRichText = false
tv.textContainerInset = NSSize(width: 18, height: 16)
tv.font = dark ? NSFont.monospacedSystemFont(ofSize: 14, weight: .regular) : NSFont.systemFont(ofSize: 17)
tv.backgroundColor = dark ? NSColor(calibratedRed: 0.09, green: 0.13, blue: 0.11, alpha: 1) : .white
tv.textColor = dark ? NSColor(calibratedRed: 0.79, green: 0.96, blue: 0.87, alpha: 1) : NSColor(calibratedWhite: 0.13, alpha: 1)
tv.insertionPointColor = tv.textColor!
tv.string = text
scroll.documentView = tv
win.contentView = scroll
win.makeKeyAndOrderFront(nil)
win.makeFirstResponder(tv)
tv.setSelectedRange(NSRange(location: (text as NSString).length, length: 0))
app.activate(ignoringOtherApps: true)
app.run()
