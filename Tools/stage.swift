// Demo stage for recording Cursor Blip footage. Opens one real, focusable window
// (so Cursor Blip's outline, caret and tag behave exactly as they do with any app).
// Usage: stage <title> <x> <y> <w> <h> <light|dark> <text file> [level] [reply file] [dictation file]
//  - reply file: when Return is pressed, this text streams in as an "agent" reply.
//  - dictation file: when this file appears, its words stream in at the end, then the file is deleted
//    (this stands in for a dictation app inserting what you said).
import Cocoa

let a = CommandLine.arguments
let title = a[1]
let rect = NSRect(x: Double(a[2])!, y: Double(a[3])!, width: Double(a[4])!, height: Double(a[5])!)
let dark = a[6] == "dark"
let text = (try? String(contentsOfFile: a[7], encoding: .utf8)) ?? ""
let level = a.count > 8 ? Int(a[8])! : 2
let replyPath = a.count > 9 ? a[9] : ""
let dictPath = a.count > 10 ? a[10] : ""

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
tv.font = dark ? NSFont.monospacedSystemFont(ofSize: 15, weight: .regular) : NSFont.systemFont(ofSize: 17)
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

func stream(_ s: String, every: TimeInterval, then: (() -> Void)? = nil) {
    let chars = Array(s)
    var i = 0
    Timer.scheduledTimer(withTimeInterval: every, repeats: true) { t in
        if i >= chars.count { t.invalidate(); then?(); return }
        tv.insertText(String(chars[i]), replacementRange: NSRange(location: NSNotFound, length: 0))
        tv.scrollRangeToVisible(NSRange(location: (tv.string as NSString).length, length: 0))
        i += 1
    }
}

if !replyPath.isEmpty, let reply = try? String(contentsOfFile: replyPath, encoding: .utf8) {
    NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
        if e.keyCode == 36 && win.isKeyWindow {            // Return
            tv.insertText("\n\n", replacementRange: NSRange(location: NSNotFound, length: 0))
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { stream(reply + "\n\n> ", every: 0.014) }
            return nil
        }
        return e
    }
}

if !dictPath.isEmpty {
    Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { _ in
        if let d = try? String(contentsOfFile: dictPath, encoding: .utf8) {
            try? FileManager.default.removeItem(atPath: dictPath)
            let words = d.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: " ").map { String($0) + " " }
            var i = 0
            Timer.scheduledTimer(withTimeInterval: 0.11, repeats: true) { t in
                if i >= words.count { t.invalidate(); return }
                tv.insertText(words[i], replacementRange: NSRange(location: NSNotFound, length: 0))
                i += 1
            }
        }
    }
}
app.run()
