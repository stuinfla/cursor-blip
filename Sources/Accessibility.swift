import Cocoa
import ApplicationServices

// All rectangles from the Accessibility API and CGWindowList are in "global top-left" coordinates
// (origin = top-left of the primary display). AppKit uses bottom-left, so convert with toAppKit().

func toAppKit(_ r: CGRect) -> CGRect {
    let h = NSScreen.screens.first?.frame.height ?? 0
    return CGRect(x: r.minX, y: h - r.maxY, width: r.width, height: r.height)
}

/// Screens expressed in the same top-left global coordinates.
private func screensInTopLeftSpace() -> [CGRect] {
    let h = NSScreen.screens.first?.frame.height ?? 0
    return NSScreen.screens.map {
        CGRect(x: $0.frame.minX, y: h - $0.frame.maxY, width: $0.frame.width, height: $0.frame.height)
    }
}

func axRect(_ el: AXUIElement) -> CGRect? {
    var pv: CFTypeRef?
    var sv: CFTypeRef?
    guard AXUIElementCopyAttributeValue(el, kAXPositionAttribute as CFString, &pv) == .success,
          AXUIElementCopyAttributeValue(el, kAXSizeAttribute as CFString, &sv) == .success,
          let p = pv, let s = sv else { return nil }
    var pt = CGPoint.zero
    var sz = CGSize.zero
    guard AXValueGetValue(p as! AXValue, .cgPoint, &pt),
          AXValueGetValue(s as! AXValue, .cgSize, &sz) else { return nil }
    return CGRect(origin: pt, size: sz)
}

/// Frontmost on-screen, normal-layer window of `pid`. Works WITHOUT Accessibility permission.
func cgFrontWindow(pid: pid_t) -> (CGRect, Int)? {
    guard let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                kCGNullWindowID) as? [[String: Any]] else { return nil }
    for w in list {   // front-to-back order
        guard (w[kCGWindowOwnerPID as String] as? NSNumber)?.int32Value == pid,
              (w[kCGWindowLayer as String] as? NSNumber)?.intValue == 0,
              ((w[kCGWindowAlpha as String] as? NSNumber)?.doubleValue ?? 1) > 0.05,
              let b = w[kCGWindowBounds as String] as? NSDictionary,
              let r = CGRect(dictionaryRepresentation: b as CFDictionary),
              r.width >= 120, r.height >= 60 else { continue }
        let num = (w[kCGWindowNumber as String] as? NSNumber)?.intValue ?? 0
        return (r, num)
    }
    return nil
}

// MARK: - Typing spot (text caret)

struct TypingSpot {
    var caret: CGRect?     // zero-width rect at the insertion point
    var element: CGRect?   // fallback: the focused text field's frame
}

private func boundsForRange(_ el: AXUIElement, _ range: CFRange) -> CGRect? {
    var r = range
    guard let v = AXValueCreate(.cfRange, &r) else { return nil }
    var out: CFTypeRef?
    guard AXUIElementCopyParameterizedAttributeValue(el, kAXBoundsForRangeParameterizedAttribute as CFString,
                                                     v, &out) == .success, let o = out else { return nil }
    var rect = CGRect.zero
    guard AXValueGetValue(o as! AXValue, .cgRect, &rect) else { return nil }
    return rect
}

private func plausible(_ b: CGRect) -> Bool {
    guard b.height > 2, b.height < 400, b.width < 4000, b.origin != .zero else { return false }
    return screensInTopLeftSpace().contains { $0.intersects(b) }
}

private func caretRect(_ el: AXUIElement, _ range: CFRange) -> CGRect? {
    func line(_ x: CGFloat, _ b: CGRect) -> CGRect { CGRect(x: x, y: b.minY, width: 0, height: b.height) }

    if let b = boundsForRange(el, range), plausible(b) {
        return line(range.length > 0 ? b.maxX : b.minX, b)
    }
    if range.location > 0,
       let b = boundsForRange(el, CFRange(location: range.location - 1, length: 1)), plausible(b) {
        return line(b.maxX, b)            // just after the previous character
    }
    if let b = boundsForRange(el, CFRange(location: range.location, length: 1)), plausible(b) {
        return line(b.minX, b)            // just before the next character
    }
    return nil
}

func typingSpot(appEl: AXUIElement) -> TypingSpot? {
    var fe: CFTypeRef?
    guard AXUIElementCopyAttributeValue(appEl, kAXFocusedUIElementAttribute as CFString, &fe) == .success,
          let feRef = fe else { return nil }
    let el = feRef as! AXUIElement
    AXUIElementSetMessagingTimeout(el, 0.15)

    var rangeRef: CFTypeRef?
    if AXUIElementCopyAttributeValue(el, kAXSelectedTextRangeAttribute as CFString, &rangeRef) == .success,
       let rr = rangeRef {
        var range = CFRange(location: 0, length: 0)
        if AXValueGetValue(rr as! AXValue, .cfRange, &range), let c = caretRect(el, range) {
            return TypingSpot(caret: c, element: nil)
        }
    }

    var roleRef: CFTypeRef?
    AXUIElementCopyAttributeValue(el, kAXRoleAttribute as CFString, &roleRef)
    let role = (roleRef as? String) ?? ""
    let textRoles: Set<String> = ["AXTextField", "AXTextArea", "AXComboBox", "AXSearchField"]
    if textRoles.contains(role), let f = axRect(el), f.width > 4, f.height > 4 {
        return TypingSpot(caret: nil, element: f)
    }
    return nil
}
