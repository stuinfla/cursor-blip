import SwiftUI
import Carbon
import ServiceManagement

let appVersion = "1.4.0"
let settingsChanged = Notification.Name("CursorBlipSettingsChanged")

// MARK: - Colors

struct Palette {
    let name: String
    let hex: String
}

let palettes: [Palette] = [
    Palette(name: "Green",    hex: "1AD959"),
    Palette(name: "Hot Pink", hex: "FF1AA3"),
    Palette(name: "Red",      hex: "FF2626"),
    Palette(name: "Orange",   hex: "FF8C00"),
    Palette(name: "Yellow",   hex: "FFDE00"),
    Palette(name: "Cyan",     hex: "00CCFF"),
    Palette(name: "Blue",     hex: "3373FF"),
    Palette(name: "Purple",   hex: "A64DFF"),
]

let sizePresets: [(name: String, radius: Double)] = [
    ("Medium", 28), ("Large", 40), ("Extra Large", 56), ("Huge", 76),
]

extension NSColor {
    convenience init(hex: String) {
        var v: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&v)
        self.init(srgbRed: CGFloat((v >> 16) & 255) / 255,
                  green: CGFloat((v >> 8) & 255) / 255,
                  blue: CGFloat(v & 255) / 255,
                  alpha: 1)
    }

    var hexString: String {
        let c = usingColorSpace(.sRGB) ?? self
        return String(format: "%02X%02X%02X",
                      Int((c.redComponent * 255).rounded()),
                      Int((c.greenComponent * 255).rounded()),
                      Int((c.blueComponent * 255).rounded()))
    }
}

// MARK: - Shortcut choices

enum HotKeyChoice: Int, CaseIterable, Identifiable {
    case ctrlOptF = 0, ctrlOptCmdF, ctrlOptShiftF, ctrlOptC

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .ctrlOptF:      return "⌃⌥F"
        case .ctrlOptCmdF:   return "⌃⌥⌘F"
        case .ctrlOptShiftF: return "⌃⌥⇧F"
        case .ctrlOptC:      return "⌃⌥C"
        }
    }

    var keyCode: UInt32 {
        switch self {
        case .ctrlOptC: return UInt32(kVK_ANSI_C)
        default:        return UInt32(kVK_ANSI_F)
        }
    }

    var modifiers: UInt32 {
        switch self {
        case .ctrlOptF, .ctrlOptC: return UInt32(controlKey | optionKey)
        case .ctrlOptCmdF:         return UInt32(controlKey | optionKey | cmdKey)
        case .ctrlOptShiftF:       return UInt32(controlKey | optionKey | shiftKey)
        }
    }
}

// MARK: - Shape / animation choices

enum PointerShape: Int, CaseIterable, Identifiable {
    case arrow = 0, crosshair, dot, target, none
    var id: Int { rawValue }
    var label: String {
        switch self {
        case .arrow:     return "Arrow"
        case .crosshair: return "Crosshair"
        case .dot:       return "Dot"
        case .target:    return "Target"
        case .none:      return "None (halo only)"
        }
    }
}

enum OutlineAnimation: Int, CaseIterable, Identifiable {
    case still = 0, breathe, chase, rainbow
    var id: Int { rawValue }
    var label: String {
        switch self {
        case .still:   return "Still"
        case .breathe: return "Breathing glow"
        case .chase:   return "Running light"
        case .rainbow: return "Rainbow"
        }
    }
}

/// How the pointer looks while you're dictating.
enum MicStyle: Int, CaseIterable, Identifiable {
    case studio = 0, badge, orb, waves
    var id: Int { rawValue }
    var label: String {
        switch self {
        case .studio: return "Studio"
        case .badge:  return "Badge"
        case .orb:    return "Orb"
        case .waves:  return "Waves"
        }
    }
    var detail: String {
        switch self {
        case .studio: return "Condenser mic on a stand"
        case .badge:  return "Clean round icon"
        case .orb:    return "Glowing, with live bars"
        case .waves:  return "Mic inside a sound ripple"
        }
    }
}

/// Curated looks: one tap sets colour, pointer, glow and outline animation together.
struct StylePreset: Identifiable {
    let id: Int
    let name: String
    let tagline: String
    let colorHex: String
    let rainbow: Bool
    let shape: PointerShape
    let radius: Double
    let tint: Double
    let breathe: Bool
    let outlineWidth: Double
    let anim: OutlineAnimation
}

let stylePresets: [StylePreset] = [
    StylePreset(id: 0, name: "Aurora", tagline: "Soft emerald glow", colorHex: "22D98A", rainbow: false,
                shape: .arrow, radius: 40, tint: 0.16, breathe: true, outlineWidth: 3, anim: .chase),
    StylePreset(id: 1, name: "Ember", tagline: "Warm and steady", colorHex: "FF9F1C", rainbow: false,
                shape: .target, radius: 38, tint: 0.14, breathe: true, outlineWidth: 3, anim: .breathe),
    StylePreset(id: 2, name: "Tide", tagline: "Cool and calm", colorHex: "3D8BFF", rainbow: false,
                shape: .arrow, radius: 36, tint: 0.12, breathe: false, outlineWidth: 2, anim: .chase),
    StylePreset(id: 3, name: "Prism", tagline: "Slow color shimmer", colorHex: "A64DFF", rainbow: true,
                shape: .arrow, radius: 40, tint: 0.16, breathe: true, outlineWidth: 3, anim: .rainbow),
]

/// One-tap bundles of settings (colour, shape and shortcut are left alone).
enum Look: String, CaseIterable, Identifiable {
    case subtle = "Subtle", balanced = "Balanced", bold = "Bold"
    var id: String { rawValue }
}

// MARK: - Settings (persisted in UserDefaults, observable by SwiftUI)

final class Settings: ObservableObject {
    static let shared = Settings()

    // Pointer
    @Published var halo: Bool           { didSet { save("halo", halo) } }
    @Published var arrow: Bool          { didSet { save("arrow", arrow) } }
    @Published var radiusPt: Double     { didSet { save("radiusPt", radiusPt) } }
    @Published var haloTint: Double     { didSet { save("haloTint", haloTint) } }
    @Published var shake: Bool          { didSet { save("shake", shake) } }
    @Published var shakeScale: Double   { didSet { save("shakeScale", shakeScale) } }
    @Published var idleFade: Bool       { didSet { save("idleFade", idleFade) } }
    @Published var clickRipple: Bool    { didSet { save("clickRipple", clickRipple) } }
    @Published var dictationMic: Bool   { didSet { save("dictationMic", dictationMic) } }
    @Published var showInDock: Bool     { didSet { save("showInDock", showInDock) } }
    @Published var micStyle: Int        { didSet { save("micStyle", micStyle) } }
    @Published var styleIndex: Int      { didSet { save("styleIndex", styleIndex) } }
    // Active window
    @Published var outline: Bool        { didSet { save("outline", outline) } }
    @Published var outlineWidth: Double { didSet { save("outlineWidth", outlineWidth) } }
    @Published var windowLabel: Bool    { didSet { save("windowLabel", windowLabel) } }
    @Published var pulseOnChange: Bool  { didSet { save("pulseOnChange", pulseOnChange) } }
    // Typing spot
    @Published var caret: Bool          { didSet { save("caret", caret) } }
    // Shape + animation
    @Published var pointerShape: Int     { didSet { save("pointerShape", pointerShape) } }
    @Published var haloBreathe: Bool     { didSet { save("haloBreathe", haloBreathe) } }
    @Published var outlineAnimation: Int { didSet { save("outlineAnimation", outlineAnimation) } }
    @Published var rainbow: Bool         { didSet { save("rainbow", rainbow) } }
    // Look + shortcut
    @Published var colorHex: String     { didSet { save("colorHex", colorHex) } }
    @Published var hotKeyIndex: Int     { didSet { save("hotKeyIndex", hotKeyIndex) } }

    private static let defaults: [String: Any] = [
        "halo": true, "arrow": true, "radiusPt": 40.0, "haloTint": 0.16,
        "shake": true, "shakeScale": 2.4, "idleFade": false, "clickRipple": true, "dictationMic": true,
        "showInDock": true, "styleIndex": 0, "micStyle": 0,
        "outline": true, "outlineWidth": 3.0, "windowLabel": true, "pulseOnChange": true,
        "caret": true, "colorHex": "22D98A", "hotKeyIndex": 0,
        "pointerShape": 0, "haloBreathe": true, "outlineAnimation": 2, "rainbow": false,
    ]

    private init() {
        let u = UserDefaults.standard
        u.register(defaults: Settings.defaults)
        halo = u.bool(forKey: "halo")
        arrow = u.bool(forKey: "arrow")
        radiusPt = u.double(forKey: "radiusPt")
        haloTint = u.double(forKey: "haloTint")
        shake = u.bool(forKey: "shake")
        shakeScale = u.double(forKey: "shakeScale")
        idleFade = u.bool(forKey: "idleFade")
        clickRipple = u.bool(forKey: "clickRipple")
        dictationMic = u.bool(forKey: "dictationMic")
        showInDock = u.bool(forKey: "showInDock")
        micStyle = u.integer(forKey: "micStyle")
        styleIndex = u.integer(forKey: "styleIndex")
        outline = u.bool(forKey: "outline")
        outlineWidth = u.double(forKey: "outlineWidth")
        windowLabel = u.bool(forKey: "windowLabel")
        pulseOnChange = u.bool(forKey: "pulseOnChange")
        caret = u.bool(forKey: "caret")
        colorHex = u.string(forKey: "colorHex") ?? "1AD959"
        hotKeyIndex = u.integer(forKey: "hotKeyIndex")
        pointerShape = u.integer(forKey: "pointerShape")
        haloBreathe = u.bool(forKey: "haloBreathe")
        outlineAnimation = u.integer(forKey: "outlineAnimation")
        rainbow = u.bool(forKey: "rainbow")
    }

    private func save(_ key: String, _ value: Any) {
        UserDefaults.standard.set(value, forKey: key)
        NotificationCenter.default.post(name: settingsChanged, object: nil)
    }

    func reset() {
        let d = Settings.defaults
        halo = d["halo"] as! Bool
        arrow = d["arrow"] as! Bool
        radiusPt = d["radiusPt"] as! Double
        haloTint = d["haloTint"] as! Double
        shake = d["shake"] as! Bool
        shakeScale = d["shakeScale"] as! Double
        idleFade = d["idleFade"] as! Bool
        clickRipple = d["clickRipple"] as! Bool
        dictationMic = d["dictationMic"] as! Bool
        showInDock = d["showInDock"] as! Bool
        micStyle = d["micStyle"] as! Int
        styleIndex = d["styleIndex"] as! Int
        outline = d["outline"] as! Bool
        outlineWidth = d["outlineWidth"] as! Double
        windowLabel = d["windowLabel"] as! Bool
        pulseOnChange = d["pulseOnChange"] as! Bool
        caret = d["caret"] as! Bool
        colorHex = d["colorHex"] as! String
        hotKeyIndex = d["hotKeyIndex"] as! Int
        pointerShape = d["pointerShape"] as! Int
        haloBreathe = d["haloBreathe"] as! Bool
        outlineAnimation = d["outlineAnimation"] as! Int
        rainbow = d["rainbow"] as! Bool
    }

    var color: NSColor { NSColor(hex: colorHex) }
    var radius: CGFloat { CGFloat(radiusPt) }
    var hotKey: HotKeyChoice { HotKeyChoice(rawValue: hotKeyIndex) ?? .ctrlOptF }
    var shape: PointerShape { PointerShape(rawValue: pointerShape) ?? .arrow }
    var outlineAnim: OutlineAnimation { OutlineAnimation(rawValue: outlineAnimation) ?? .chase }

    /// Hue 0...1 of the current colour; setting it picks a fully saturated colour of that hue.
    var hue: Double {
        get { Double((color.usingColorSpace(.sRGB) ?? color).hueComponent) }
        set {
            colorHex = NSColor(hue: CGFloat(newValue), saturation: CGFloat(max(saturation, 0.3)),
                               brightness: CGFloat(max(brightness, 0.5)), alpha: 1).hexString
        }
    }

    /// How rich (vs. pale) the colour is, 0...1.
    var saturation: Double {
        get { Double((color.usingColorSpace(.sRGB) ?? color).saturationComponent) }
        set {
            colorHex = NSColor(hue: CGFloat(hue), saturation: CGFloat(newValue),
                               brightness: CGFloat(max(brightness, 0.5)), alpha: 1).hexString
        }
    }

    /// How bright the colour is, 0...1.
    var brightness: Double {
        get { Double((color.usingColorSpace(.sRGB) ?? color).brightnessComponent) }
        set {
            colorHex = NSColor(hue: CGFloat(hue), saturation: CGFloat(max(saturation, 0.3)),
                               brightness: CGFloat(newValue), alpha: 1).hexString
        }
    }

    func apply(style p: StylePreset) {
        styleIndex = p.id
        colorHex = p.colorHex
        rainbow = p.rainbow
        pointerShape = p.shape.rawValue
        radiusPt = p.radius
        haloTint = p.tint
        haloBreathe = p.breathe
        halo = true
        outline = true
        outlineWidth = p.outlineWidth
        outlineAnimation = p.anim.rawValue
    }

    func apply(look: Look) {
        switch look {
        case .subtle:
            radiusPt = 28; haloTint = 0.10; shake = true; shakeScale = 1.8; clickRipple = false
            haloBreathe = false; outlineWidth = 3; outlineAnimation = OutlineAnimation.breathe.rawValue
        case .balanced:
            radiusPt = 40; haloTint = 0.18; shake = true; shakeScale = 2.4; clickRipple = true
            haloBreathe = true; outlineWidth = 5; outlineAnimation = OutlineAnimation.chase.rawValue
        case .bold:
            radiusPt = 64; haloTint = 0.26; shake = true; shakeScale = 3.2; clickRipple = true
            haloBreathe = true; outlineWidth = 8; outlineAnimation = OutlineAnimation.chase.rawValue
        }
    }
}

// MARK: - Permissions + login item helpers

enum Permissions {
    static var accessibility: Bool { AXIsProcessTrusted() }

    /// Shows the standard macOS "would like to control this Mac" prompt (the user decides).
    static func requestAccessibility() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}

enum LoginItem {
    static var enabled: Bool { SMAppService.mainApp.status == .enabled }

    static func set(_ on: Bool) throws {
        let svc = SMAppService.mainApp
        if on {
            if svc.status != .enabled { try svc.register() }
        } else if svc.status == .enabled || svc.status == .requiresApproval {
            try svc.unregister()
        }
    }
}
