import Cocoa
import QuartzCore

// MARK: - Helpers

func clearContext(_ ctx: CGContext, _ rect: CGRect) {
    ctx.saveGState()
    ctx.setBlendMode(.copy)
    ctx.setFillColor(NSColor.clear.cgColor)
    ctx.fill(rect)
    ctx.restoreGState()
}

/// Black or white, whichever reads better on top of `color`.
func contrastText(for color: NSColor) -> NSColor {
    guard let c = color.usingColorSpace(.sRGB) else { return .white }
    let lum = 0.299 * c.redComponent + 0.587 * c.greenComponent + 0.114 * c.blueComponent
    return lum > 0.68 ? NSColor(white: 0.08, alpha: 1) : .white
}

func makeOverlay(level: NSWindow.Level) -> NSWindow {
    let w = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
    w.isOpaque = false
    w.backgroundColor = .clear
    w.hasShadow = false
    w.ignoresMouseEvents = true
    w.level = level
    w.isReleasedWhenClosed = false
    w.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
    return w
}

/// A crisp white under-stroke with a soft shadow, then the colour on top. Reads on any background without heavy black edges.
private func strokeSoft(_ ctx: CGContext, _ path: NSBezierPath, color: NSColor, width: CGFloat) {
    path.lineJoinStyle = .round
    path.lineCapStyle = .round
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -1.5), blur: 5, color: NSColor.black.withAlphaComponent(0.35).cgColor)
    NSColor.white.withAlphaComponent(0.95).setStroke()
    path.lineWidth = width + 2.6
    path.stroke()
    ctx.restoreGState()
    color.setStroke()
    path.lineWidth = width
    path.stroke()
}

/// A filled shape with a thin white edge and a soft shadow.
private func fillSoft(_ ctx: CGContext, _ path: NSBezierPath, color: NSColor, edge: CGFloat = 2.4) {
    path.lineJoinStyle = .round
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 6, color: NSColor.black.withAlphaComponent(0.4).cgColor)
    NSColor.white.setStroke()
    path.lineWidth = edge * 2
    path.stroke()
    ctx.restoreGState()
    color.setFill()
    path.fill()
    color.setStroke()
    path.lineWidth = 1.4
    path.stroke()
}

// MARK: - Pointer halo + pointer shape + flash rings + click ripple + microphone

class HaloView: NSView {
    override var isFlipped: Bool { true }

    var radius: CGFloat = 40
    var scale: CGFloat = 1
    var color: NSColor = .systemGreen
    var showHalo = true
    var shape: PointerShape = .arrow
    var haloTint: CGFloat = 0.18
    var breathePhase: Double? = nil      // non-nil: the halo gently breathes
    var flashElapsed: Double? = nil
    var rippleElapsed: Double? = nil
    var dictating = false                // another app is listening to the mic: draw a microphone
    var dictPhase: Double = 0
    var micStyle: MicStyle = .studio
    var cursorScale: CGFloat = 1         // the system pointer size (Accessibility > Display > Pointer size)
    var micOffset = true                 // keep the microphone beside the real pointer, never under it

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        clearContext(ctx, bounds)

        let c = CGPoint(x: bounds.midX, y: bounds.midY)
        let r = radius * scale

        let boost: CGFloat = rippleElapsed.map { CGFloat(max(0, 1 - $0 / 0.4)) } ?? 0

        if showHalo {
            var hr = r
            if let p = breathePhase { hr = r * (1 + 0.04 * CGFloat(sin(p * 3.2))) }

            // Soft glass disc: a radial glow that fades to nothing at the edge.
            let stops = [color.withAlphaComponent(haloTint * 1.7).cgColor,
                         color.withAlphaComponent(haloTint * 0.8).cgColor,
                         color.withAlphaComponent(0).cgColor] as CFArray
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: stops, locations: [0, 0.72, 1]) {
                ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: hr, options: [])
            }

            // A fine ring with a bright inner hairline.
            let rr = hr * 0.86
            let ringRect = CGRect(x: c.x - rr, y: c.y - rr, width: 2 * rr, height: 2 * rr)
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 10 + 6 * boost, color: color.withAlphaComponent(0.8).cgColor)
            let ring = NSBezierPath(ovalIn: ringRect)
            color.withAlphaComponent(0.95).setStroke()
            ring.lineWidth = 2.2 + 3.4 * boost      // a click just makes the ring bolder for a moment
            ring.stroke()
            ctx.restoreGState()
            let hair = NSBezierPath(ovalIn: ringRect.insetBy(dx: 2.2, dy: 2.2))
            NSColor.white.withAlphaComponent(0.5).setStroke()
            hair.lineWidth = 0.9
            hair.stroke()
        }

        if let e = flashElapsed {
            for i in 0..<3 {
                let ph = (e - Double(i) * 0.18) / 0.9
                if ph > 0 && ph < 1 {
                    let grow = CGFloat(1.0 + 4.6 * (1 - pow(1 - ph, 2)))
                    let rr = radius * grow
                    let a = CGFloat(1 - ph)
                    let p = NSBezierPath(ovalIn: CGRect(x: c.x - rr, y: c.y - rr, width: 2 * rr, height: 2 * rr))
                    color.withAlphaComponent(0.85 * a).setStroke()
                    p.lineWidth = 1.5 + 4 * a
                    p.stroke()
                }
            }
        }

        if dictating {
            // The real macOS pointer is always drawn above this window, so the microphone sits up and to the
            // right of the pointer's tip, clear of the arrow and of the text underneath it.
            var mc = c
            if micOffset {
                let est = max(r * 0.64, 24)
                mc = CGPoint(x: c.x + est + 10 + 6 * cursorScale, y: c.y - est * 0.95 - 8)
            }
            drawMic(ctx, at: mc, r: r)
        } else {
            drawShape(ctx, at: c, r: r)
        }
    }

    private func drawMic(_ ctx: CGContext, at c: CGPoint, r: CGFloat) {
        // "On air": while you are dictating, the whole microphone is red, whatever pointer colour you chose.
        let saved = color
        color = NSColor(red: 1.0, green: 0.23, blue: 0.19, alpha: 1)
        defer { color = saved }

        // A slow, steady pulse (about one breath every 2.4 s) so it reads as live: the mic swells a few percent and a soft red glow rises behind it.
        let s = CGFloat((sin(dictPhase * 2.6) + 1) / 2)
        let rp = r * (1 + 0.06 * s)
        let gr = max(rp * 0.64, 24) * 1.9
        if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                              colors: [color.withAlphaComponent(0.10 + 0.22 * s).cgColor,
                                       color.withAlphaComponent(0).cgColor] as CFArray, locations: [0, 1]) {
            ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: gr, options: [])
        }

        switch micStyle {
        case .studio: drawStudioMic(ctx, at: c, r: rp)
        case .badge:  drawBadgeMic(ctx, at: c, r: rp)
        case .orb:    drawOrbMic(ctx, at: c, r: rp)
        case .waves:  drawWavesMic(ctx, at: c, r: rp)
        }
    }

    /// Kept quiet on purpose: the microphone itself says "you're dictating", no extra rings around it.
    private func listeningRings(_ c: CGPoint, _ base: CGFloat, count: Int = 2, width: CGFloat = 2) {
    }

    private func recordDot(_ c: CGPoint, _ br: CGFloat) {
        let d = br * 0.26
        let dot = NSBezierPath(ovalIn: CGRect(x: c.x + br * 0.66, y: c.y - br * 0.66 - d, width: d, height: d))
        NSColor(white: 0.1, alpha: 0.9).setStroke()
        dot.lineWidth = 1.8
        dot.stroke()
        NSColor.systemRed.setFill()
        dot.fill()
    }

    /// A dark glass disc with a ring in the pointer colour.
    private func glassDisc(_ ctx: CGContext, _ c: CGPoint, _ br: CGFloat) {
        let rect = CGRect(x: c.x - br, y: c.y - br, width: 2 * br, height: 2 * br)
        let disc = NSBezierPath(ovalIn: rect)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 12, color: NSColor.black.withAlphaComponent(0.45).cgColor)
        NSColor(white: 0.07, alpha: 0.94).setFill()
        disc.fill()
        ctx.restoreGState()
        if let g = NSGradient(colors: [NSColor(white: 1, alpha: 0.14), NSColor(white: 1, alpha: 0)]) {
            g.draw(in: disc, angle: -90)
        }
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 4, color: color.withAlphaComponent(0.6).cgColor)
        color.setStroke()
        disc.lineWidth = 1.8
        disc.stroke()
        ctx.restoreGState()
    }

    /// A real condenser microphone on a stand, drawn in vector so it stays crisp at any size.
    private func drawStudioMic(_ ctx: CGContext, at c: CGPoint, r: CGFloat) {
        let br = max(r * 0.64, 24)
        listeningRings(c, br)
        glassDisc(ctx, c, br)

        let u = br / 26
        func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: c.x + x * u, y: c.y + y * u) }

        // Cradle (the U-shaped holder), stem and base.
        let cradle = NSBezierPath()
        let cy: CGFloat = -2.5, R: CGFloat = 11.2
        for i in 0...28 {
            let a = CGFloat.pi * CGFloat(i) / 28
            let pt = P(R * cos(a), cy + R * sin(a))
            if i == 0 { cradle.move(to: pt) } else { cradle.line(to: pt) }
        }
        cradle.lineWidth = 2.1 * u
        cradle.lineCapStyle = .round
        cradle.lineJoinStyle = .round
        NSColor.white.withAlphaComponent(0.88).setStroke()
        cradle.stroke()

        let stem = NSBezierPath()
        stem.move(to: P(0, cy + R)); stem.line(to: P(0, 17.5))
        stem.move(to: P(-6.2, 17.8)); stem.line(to: P(6.2, 17.8))
        stem.lineWidth = 2.1 * u
        stem.lineCapStyle = .round
        stem.stroke()

        // Capsule with a metal grille.
        let capRect = CGRect(x: c.x - 6.6 * u, y: c.y - 19 * u, width: 13.2 * u, height: 22.5 * u)
        let cap = NSBezierPath(roundedRect: capRect, xRadius: 6.6 * u, yRadius: 6.6 * u)
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -1.5), blur: 4, color: NSColor.black.withAlphaComponent(0.5).cgColor)
        NSColor(white: 0.9, alpha: 1).setFill()
        cap.fill()
        ctx.restoreGState()
        if let g = NSGradient(colors: [NSColor(white: 1, alpha: 1), NSColor(white: 0.66, alpha: 1)]) {
            g.draw(in: cap, angle: 0)
        }
        ctx.saveGState()
        cap.addClip()
        let grille = NSBezierPath()
        var y = capRect.minY + 4.5 * u
        while y < capRect.maxY - 2 * u {
            grille.move(to: CGPoint(x: capRect.minX, y: y))
            grille.line(to: CGPoint(x: capRect.maxX, y: y))
            y += 3.4 * u
        }
        grille.move(to: CGPoint(x: c.x, y: capRect.minY)); grille.line(to: CGPoint(x: c.x, y: capRect.maxY))
        grille.lineWidth = 0.9 * u
        NSColor(white: 0.1, alpha: 0.28).setStroke()
        grille.stroke()
        // Level glow rising inside the capsule while you speak.
        let level = CGFloat(0.35 + 0.25 * (sin(dictPhase * 7) + 1) / 2)
        let fill = CGRect(x: capRect.minX, y: capRect.maxY - capRect.height * level,
                          width: capRect.width, height: capRect.height * level)
        color.withAlphaComponent(0.5).setFill()
        NSBezierPath(rect: fill).fill()
        ctx.restoreGState()
        NSColor.white.withAlphaComponent(0.9).setStroke()
        cap.lineWidth = 1.1 * u
        cap.stroke()

        recordDot(c, br)
    }

    /// A glowing orb with live sound bars.
    private func drawOrbMic(_ ctx: CGContext, at c: CGPoint, r: CGFloat) {
        let br = max(r * 0.62, 23)
        listeningRings(c, br, count: 3, width: 1.6)
        let rect = CGRect(x: c.x - br, y: c.y - br, width: 2 * br, height: 2 * br)
        let orb = NSBezierPath(ovalIn: rect)
        ctx.saveGState()
        ctx.setShadow(offset: .zero, blur: 18, color: color.withAlphaComponent(0.9).cgColor)
        color.setFill()
        orb.fill()
        ctx.restoreGState()
        let hi = color.blended(withFraction: 0.55, of: .white) ?? .white
        let lo = color.blended(withFraction: 0.35, of: .black) ?? color
        if let g = NSGradient(colors: [hi, color, lo], atLocations: [0, 0.55, 1], colorSpace: .sRGB) {
            g.draw(in: orb, relativeCenterPosition: NSPoint(x: -0.35, y: 0.45))
        }
        NSColor.white.withAlphaComponent(0.85).setStroke()
        orb.lineWidth = 2
        orb.stroke()

        let ink = contrastText(for: color)
        let heights: [CGFloat] = [0.34, 0.62, 0.9, 0.62, 0.34]
        let bw = br * 0.15, gap = br * 0.11
        let total = 5 * bw + 4 * gap
        for i in 0..<5 {
            let live = CGFloat(0.55 + 0.45 * sin(dictPhase * 6.5 + Double(i) * 1.3))
            let h = br * 1.05 * heights[i] * (0.4 + 0.6 * live)
            let x = c.x - total / 2 + CGFloat(i) * (bw + gap)
            let bar = NSBezierPath(roundedRect: CGRect(x: x, y: c.y - h / 2, width: bw, height: h),
                                   xRadius: bw / 2, yRadius: bw / 2)
            ink.withAlphaComponent(0.95).setFill()
            bar.fill()
        }
    }

    /// A small mic inside a ring of travelling sound ripples.
    private func drawWavesMic(_ ctx: CGContext, at c: CGPoint, r: CGFloat) {
        let br = max(r * 0.5, 20)
        do {   // one soft, slow ring, nothing more
            let ph = (dictPhase * 0.45).truncatingRemainder(dividingBy: 1)
            let rr = br * CGFloat(1.05 + 0.6 * ph)
            let p = NSBezierPath(ovalIn: CGRect(x: c.x - rr, y: c.y - rr, width: 2 * rr, height: 2 * rr))
            color.withAlphaComponent(0.35 * CGFloat(1 - ph)).setStroke()
            p.lineWidth = 1.4
            p.stroke()
        }
        glassDisc(ctx, c, br)
        if let base = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: nil) {
            let cfg = NSImage.SymbolConfiguration(pointSize: br * 1.0, weight: .medium)
                .applying(NSImage.SymbolConfiguration(paletteColors: [color.blended(withFraction: 0.35, of: .white) ?? color]))
            if let img = base.withSymbolConfiguration(cfg) {
                let s = img.size
                img.draw(in: CGRect(x: c.x - s.width / 2, y: c.y - s.height / 2, width: s.width, height: s.height),
                         from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            }
        }
        recordDot(c, br)
    }

    /// A round microphone badge centred on the pointer, with soft "listening" rings and a red record dot.
    private func drawBadgeMic(_ ctx: CGContext, at c: CGPoint, r: CGFloat) {
        let br = max(r * 0.58, 18)

        for i in 0..<2 {
            let ph = (dictPhase * 0.8 + Double(i) * 0.5).truncatingRemainder(dividingBy: 1)
            let rr = br * CGFloat(1.0 + 1.1 * ph)
            let p = NSBezierPath(ovalIn: CGRect(x: c.x - rr, y: c.y - rr, width: 2 * rr, height: 2 * rr))
            color.withAlphaComponent(0.7 * CGFloat(1 - ph)).setStroke()
            p.lineWidth = 2
            p.stroke()
        }

        let badge = NSBezierPath(ovalIn: CGRect(x: c.x - br, y: c.y - br, width: 2 * br, height: 2 * br))
        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -3), blur: 10, color: NSColor.black.withAlphaComponent(0.4).cgColor)
        color.setFill()
        badge.fill()
        ctx.restoreGState()
        NSColor.white.withAlphaComponent(0.95).setStroke()
        badge.lineWidth = 2.2
        badge.stroke()

        if let base = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: nil) {
            let cfg = NSImage.SymbolConfiguration(pointSize: br * 1.05, weight: .semibold)
                .applying(NSImage.SymbolConfiguration(paletteColors: [contrastText(for: color)]))
            if let img = base.withSymbolConfiguration(cfg) {
                let s = img.size
                img.draw(in: CGRect(x: c.x - s.width / 2, y: c.y - s.height / 2, width: s.width, height: s.height),
                         from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            }
        }

        let d = br * 0.42
        let dot = NSBezierPath(ovalIn: CGRect(x: c.x + br * 0.62, y: c.y - br * 0.62 - d, width: d, height: d))
        NSColor.white.setStroke()
        dot.lineWidth = 2
        dot.stroke()
        NSColor.systemRed.setFill()
        dot.fill()
    }

    private func drawShape(_ ctx: CGContext, at c: CGPoint, r: CGFloat) {
        switch shape {
        case .none:
            break

        case .arrow:
            // Slim, softly rounded pointer; the tip sits exactly on the hotspot (centre of this view).
            let k = r / 12.5
            let pts: [(CGFloat, CGFloat)] = [
                (0, 0), (0, 17.2), (4.1, 13.4), (6.9, 19.6), (9.7, 18.4), (6.9, 12.4), (12.2, 12.4),
            ]
            let path = NSBezierPath()
            for (i, p) in pts.enumerated() {
                let pt = CGPoint(x: c.x + p.0 * k, y: c.y + p.1 * k)
                if i == 0 { path.move(to: pt) } else { path.line(to: pt) }
            }
            path.close()
            fillSoft(ctx, path, color: color, edge: 2.2)

        case .crosshair:
            let gap = r * 0.18
            let len = r * 0.9
            let path = NSBezierPath()
            path.move(to: CGPoint(x: c.x + gap, y: c.y)); path.line(to: CGPoint(x: c.x + len, y: c.y))
            path.move(to: CGPoint(x: c.x - gap, y: c.y)); path.line(to: CGPoint(x: c.x - len, y: c.y))
            path.move(to: CGPoint(x: c.x, y: c.y + gap)); path.line(to: CGPoint(x: c.x, y: c.y + len))
            path.move(to: CGPoint(x: c.x, y: c.y - gap)); path.line(to: CGPoint(x: c.x, y: c.y - len))
            strokeSoft(ctx, path, color: color, width: 2.2)

        case .dot:
            let d = r * 0.22
            let path = NSBezierPath(ovalIn: CGRect(x: c.x - d, y: c.y - d, width: 2 * d, height: 2 * d))
            fillSoft(ctx, path, color: color, edge: 2.2)

        case .target:
            let rr = r * 0.46
            let ring = NSBezierPath(ovalIn: CGRect(x: c.x - rr, y: c.y - rr, width: 2 * rr, height: 2 * rr))
            strokeSoft(ctx, ring, color: color, width: 2.4)
            let d = r * 0.09
            let dot = NSBezierPath(ovalIn: CGRect(x: c.x - d, y: c.y - d, width: 2 * d, height: 2 * d))
            fillSoft(ctx, dot, color: color, edge: 1.6)
        }
    }
}

// MARK: - Active-window outline: a fine line with a glowing comet running around it, and a clean label pill

final class OutlineView: NSView {
    override var isFlipped: Bool { true }

    let margin: CGFloat = 32          // the target window's frame is inset by this much inside the overlay

    var label = "" { didSet { if label != oldValue { needsDisplay = true } } }
    var dictating = false { didSet { if dictating != oldValue { needsDisplay = true } } }
    var pillInside = false { didSet { if pillInside != oldValue { needsDisplay = true } } }
    var pillColor: NSColor = .systemGreen {
        didSet { if pillColor.hexString != oldValue.hexString { needsDisplay = true } }
    }

    private let base = CAShapeLayer()
    private let tails: [CAShapeLayer] = (0..<4).map { _ in CAShapeLayer() }
    private var configKey = ""

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.masksToBounds = false
        for l in [base] + tails {
            l.fillColor = nil
            l.lineJoin = .round
            l.shadowOffset = .zero
            layer?.addSublayer(l)
        }
        for t in tails { t.lineCap = .round }
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    /// Rebuilds the border layers. Cheap no-op when nothing changed (so animations keep running).
    func configure(color: NSColor, width: CGFloat, animation: OutlineAnimation) {
        let size = bounds.size
        guard size.width > 80, size.height > 80 else { return }
        let key = "\(color.hexString)|\(width)|\(animation.rawValue)|\(Int(size.width))x\(Int(size.height))"
        guard key != configKey else { return }
        configKey = key

        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let corner: CGFloat = 16
        let rect = CGRect(origin: .zero, size: size).insetBy(dx: margin - 2, dy: margin - 2)
        let path = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
        let perimeter = 2 * (rect.width + rect.height) - (8 - 2 * CGFloat.pi) * corner

        for l in [base] + tails {
            l.frame = CGRect(origin: .zero, size: size)
            l.path = path
            l.removeAllAnimations()
        }

        // Quiet by default: a steady, slightly translucent line with a soft glow. It should catch the eye, not hold it.
        base.strokeColor = color.withAlphaComponent(0.7).cgColor
        base.lineWidth = width
        base.shadowColor = color.cgColor
        base.shadowRadius = 5
        base.shadowOpacity = 0.4
        base.opacity = 1

        let bright = color.blended(withFraction: 0.6, of: .white) ?? .white
        // A short, faint comet: about half the old length and well under half the old brightness.
        let fractions: [CGFloat] = [0.10, 0.065, 0.038, 0.015]
        let alphas: [CGFloat] = [0.08, 0.16, 0.28, 0.42]
        for (i, t) in tails.enumerated() {
            let seg = perimeter * fractions[i]
            t.strokeColor = bright.withAlphaComponent(alphas[i]).cgColor
            t.lineWidth = max(1.5, width * 0.8)
            t.lineDashPattern = [NSNumber(value: Double(seg)), NSNumber(value: Double(perimeter - seg))]
            t.shadowColor = bright.cgColor
            t.shadowRadius = 3
            t.shadowOpacity = Float(alphas[i]) * 0.5
            t.isHidden = animation != .chase
        }

        CATransaction.commit()

        switch animation {
        case .still:
            break

        case .breathe:
            addBreathing(radiusFrom: 4, radiusTo: 20, opacityFrom: 0.7, duration: 1.6)

        case .chase:
            addBreathing(radiusFrom: 4, radiusTo: 7, opacityFrom: 0.92, duration: 3.4)
            for (i, t) in tails.enumerated() {
                // All four segments share one head position, so together they read as a comet with a fading tail.
                let seg = perimeter * fractions[i]
                let a = CABasicAnimation(keyPath: "lineDashPhase")
                a.fromValue = seg
                a.toValue = seg - perimeter
                a.duration = 7.5      // a slow, calm lap
                a.repeatCount = .infinity
                a.timingFunction = CAMediaTimingFunction(name: .linear)
                t.add(a, forKey: "chase")
            }

        case .rainbow:
            let hues = stride(from: 0.0, through: 1.0, by: 1.0 / 12.0).map {
                NSColor(hue: CGFloat($0), saturation: 0.85, brightness: 1, alpha: 1).cgColor
            }
            for keyPath in ["strokeColor", "shadowColor"] {
                let a = CAKeyframeAnimation(keyPath: keyPath)
                a.values = hues
                a.duration = 8
                a.repeatCount = .infinity
                a.calculationMode = .linear
                base.add(a, forKey: "rainbow-" + keyPath)
            }
        }
    }

    private func addBreathing(radiusFrom: CGFloat, radiusTo: CGFloat, opacityFrom: Float, duration: CFTimeInterval) {
        let r = CABasicAnimation(keyPath: "shadowRadius")
        r.fromValue = radiusFrom
        r.toValue = radiusTo
        r.duration = duration
        r.autoreverses = true
        r.repeatCount = .infinity
        r.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        base.add(r, forKey: "breathe-radius")

        let o = CABasicAnimation(keyPath: "opacity")
        o.fromValue = opacityFrom
        o.toValue = 1
        o.duration = duration
        o.autoreverses = true
        o.repeatCount = .infinity
        o.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        base.add(o, forKey: "breathe-opacity")
    }

    /// One bright swell of the border (focus moved here, or "find my cursor").
    func burst() {
        let w = CABasicAnimation(keyPath: "lineWidth")
        w.fromValue = base.lineWidth * 1.8
        w.toValue = base.lineWidth
        w.duration = 0.9
        w.timingFunction = CAMediaTimingFunction(name: .easeOut)
        base.add(w, forKey: "burst-width")

        let s = CABasicAnimation(keyPath: "shadowRadius")
        s.fromValue = 22
        s.toValue = base.shadowRadius
        s.duration = 0.9
        s.timingFunction = CAMediaTimingFunction(name: .easeOut)
        base.add(s, forKey: "burst-shadow")
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        clearContext(ctx, bounds)
        guard !label.isEmpty else { return }

        let frameRect = bounds.insetBy(dx: margin, dy: margin)   // == the target window's frame
        let font = NSFont.systemFont(ofSize: 11.5, weight: .semibold)
        let rounded = font.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 11.5) } ?? font
        let attrs: [NSAttributedString.Key: Any] = [.font: rounded, .foregroundColor: NSColor.white]
        let str = NSAttributedString(string: label, attributes: attrs)
        let sz = str.size()
        let dotD: CGFloat = 7
        let h: CGFloat = 24
        let w = sz.width + dotD + 30
        let x = frameRect.minX + 14
        let y = pillInside ? frameRect.minY + 9 : frameRect.minY - 9 - h
        let pillRect = CGRect(x: x, y: y, width: w, height: h)
        let pill = NSBezierPath(roundedRect: pillRect, xRadius: h / 2, yRadius: h / 2)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 8, color: NSColor.black.withAlphaComponent(0.35).cgColor)
        NSColor(white: 0.08, alpha: 0.78).setFill()
        pill.fill()
        ctx.restoreGState()
        NSColor.white.withAlphaComponent(0.18).setStroke()
        pill.lineWidth = 0.8
        pill.stroke()

        let dotRect = CGRect(x: x + 11, y: y + (h - dotD) / 2, width: dotD, height: dotD)
        ctx.saveGState()
        let dotColor: NSColor = dictating ? .systemRed : pillColor
        ctx.setShadow(offset: .zero, blur: 6, color: dotColor.withAlphaComponent(0.9).cgColor)
        dotColor.setFill()
        NSBezierPath(ovalIn: dotRect).fill()
        ctx.restoreGState()

        str.draw(at: CGPoint(x: dotRect.maxX + 8, y: y + (h - sz.height) / 2))
    }
}

// MARK: - Typing-spot beacon

final class CaretView: NSView {
    override var isFlipped: Bool { true }

    var color: NSColor = .systemGreen
    var caretRect: CGRect? = nil      // zero-width rect at the insertion point (view coords)
    var elementRect: CGRect? = nil    // fallback: whole focused text field (view coords)
    var phase: Double = 0
    var pulse: CGFloat = 0

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        clearContext(ctx, bounds)

        if let r = caretRect {
            let cx = r.minX
            let cy = r.midY
            let ph = CGFloat((sin(phase * 4) + 1) / 2)

            // Gentle pulsing ring.
            let rr = 13 + 9 * ph + 9 * pulse
            let ring = NSBezierPath(ovalIn: CGRect(x: cx - rr, y: cy - rr, width: 2 * rr, height: 2 * rr))
            color.withAlphaComponent(0.7 - 0.5 * ph).setStroke()
            ring.lineWidth = 1.6
            ring.stroke()

            // A slim glowing bar on the insertion point itself.
            let barH = max(r.height, 16) + 6
            let bar = NSBezierPath(roundedRect: CGRect(x: cx - 1.6, y: cy - barH / 2, width: 3.2, height: barH),
                                   xRadius: 1.6, yRadius: 1.6)
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 9, color: color.cgColor)
            color.setFill()
            bar.fill()
            ctx.restoreGState()
            NSColor.white.withAlphaComponent(0.8).setStroke()
            bar.lineWidth = 0.7
            bar.stroke()
        } else if let e = elementRect {
            let path = NSBezierPath(roundedRect: e.insetBy(dx: -2, dy: -2), xRadius: 7, yRadius: 7)
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 8, color: color.cgColor)
            color.withAlphaComponent(0.9).setStroke()
            path.lineWidth = 2
            path.stroke()
            ctx.restoreGState()
        }
    }
}
