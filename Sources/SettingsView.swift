import SwiftUI
import Combine

// MARK: - Building blocks

/// Frosted window background.
struct VisualEffect: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .underWindowBackground
        v.blendingMode = .behindWindow
        v.state = .active
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {}
}

/// A rainbow slider that picks a colour's hue (0...1).
struct HueSlider: View {
    @Binding var hue: Double

    var body: some View {
        GeometryReader { g in
            let thumb: CGFloat = 20
            let travel = max(g.size.width - thumb, 1)
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(LinearGradient(
                        colors: (0...12).map { Color(hue: Double($0) / 12, saturation: 0.85, brightness: 0.98) },
                        startPoint: .leading, endPoint: .trailing))
                    .frame(height: 8)
                Circle()
                    .fill(Color(hue: hue, saturation: 0.85, brightness: 0.98))
                    .overlay(Circle().stroke(Color.white, lineWidth: 2.5))
                    .shadow(color: .black.opacity(0.3), radius: 2, y: 1)
                    .frame(width: thumb, height: thumb)
                    .offset(x: CGFloat(hue) * travel)
            }
            .frame(height: g.size.height)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                hue = Double(min(max((v.location.x - thumb / 2) / travel, 0), 1))
            })
        }
        .frame(height: 24)
    }
}

struct Card<Content: View>: View {
    let title: String
    let content: Content
    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title.uppercased())
                .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                .tracking(1.0)
                .foregroundColor(.secondary)
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6)))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
            .stroke(Color.primary.opacity(0.07), lineWidth: 1))
    }
}

struct SwitchRow: View {
    let title: String
    var note: String? = nil
    @Binding var isOn: Bool
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13))
                if let n = note {
                    Text(n).font(.system(size: 11)).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 12)
            Toggle("", isOn: $isOn).labelsHidden().toggleStyle(.switch).controlSize(.small)
        }
    }
}

struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    var body: some View {
        HStack(spacing: 12) {
            Text(title).font(.system(size: 13)).frame(width: 84, alignment: .leading)
            Slider(value: $value, in: range)
        }
    }
}

struct ArrowShape: Shape {
    func path(in r: CGRect) -> Path {
        let k = min(r.width / 12.2, r.height / 19.6)
        let pts: [(CGFloat, CGFloat)] = [(0, 0), (0, 17.2), (4.1, 13.4), (6.9, 19.6), (9.7, 18.4), (6.9, 12.4), (12.2, 12.4)]
        var p = Path()
        for (i, q) in pts.enumerated() {
            let pt = CGPoint(x: r.minX + q.0 * k, y: r.minY + q.1 * k)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

/// A style tile: a tiny scene showing the window outline, glow and pointer in that style.
struct StyleCard: View {
    let p: StylePreset
    let selected: Bool
    let action: () -> Void

    private var c: Color { Color(nsColor: NSColor(hex: p.colorHex)) }

    private var outlineFill: AnyShapeStyle {
        if p.rainbow {
            return AnyShapeStyle(AngularGradient(
                colors: (0...6).map { Color(hue: Double($0) / 6, saturation: 0.8, brightness: 1) }, center: .center))
        }
        return AnyShapeStyle(c)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.09)], startPoint: .top, endPoint: .bottom))
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(outlineFill, lineWidth: 1.8)
                        .shadow(color: c.opacity(0.9), radius: 4)
                        .padding(9)
                    Circle()
                        .fill(RadialGradient(colors: [c.opacity(0.5), c.opacity(0)], center: .center, startRadius: 0, endRadius: 22))
                        .frame(width: 44, height: 44)
                        .offset(x: 10, y: 4)
                    ArrowShape()
                        .fill(c)
                        .overlay(ArrowShape().stroke(Color.white, lineWidth: 1.2))
                        .frame(width: 11, height: 17)
                        .shadow(color: .black.opacity(0.5), radius: 2, y: 1)
                        .offset(x: 6, y: -2)
                }
                .frame(height: 70)

                VStack(spacing: 1) {
                    Text(p.name).font(.system(size: 13, weight: .semibold, design: .rounded))
                    Text(p.tagline).font(.system(size: 10.5)).foregroundColor(.secondary)
                }
            }
            .padding(9)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(selected ? c.opacity(0.12) : Color.primary.opacity(0.04)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(selected ? c : Color.primary.opacity(0.08), lineWidth: selected ? 2 : 1))
        }
        .buttonStyle(.plain)
        .focusable(false)
    }
}

// MARK: - Live microphone previews (the real renderer, animated)

final class MicPreviewView: HaloView {
    private var timer: Timer?
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        timer?.invalidate()
        timer = nil
        guard window != nil else { return }
        let t = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.dictPhase = ProcessInfo.processInfo.systemUptime
            self.needsDisplay = true
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }
    deinit { timer?.invalidate() }
}

struct MicPreview: NSViewRepresentable {
    let style: MicStyle
    let color: NSColor

    func makeNSView(context: Context) -> MicPreviewView {
        let v = MicPreviewView()
        v.dictating = true
        v.showHalo = false
        v.micOffset = false
        v.radius = 36
        v.scale = 1
        return v
    }

    func updateNSView(_ v: MicPreviewView, context: Context) {
        v.micStyle = style
        v.color = color
        v.needsDisplay = true
    }
}

struct MicCard: View {
    let style: MicStyle
    let color: NSColor
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                MicPreview(style: style, color: color)
                    .frame(height: 92)
                    .clipped()
                Text(style.label).font(.system(size: 13, weight: .semibold, design: .rounded))
                Text(style.detail).font(.system(size: 10.5)).foregroundColor(.secondary)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 6).padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(white: selected ? 0.13 : 0.1).opacity(0.92)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(selected ? Color(nsColor: color) : Color.white.opacity(0.08), lineWidth: selected ? 2 : 1))
            .environment(\.colorScheme, .dark)
        }
        .buttonStyle(.plain)
        .focusable(false)
    }
}

// MARK: - Settings window

/// Live status shown in Settings (kept in an object so the view needs no @State).
final class SettingsLive: ObservableObject {
    @Published var trusted = Permissions.accessibility
    @Published var login = LoginItem.enabled
    @Published var loginError: String? = nil
}

struct SettingsView: View {
    @ObservedObject var s = Settings.shared
    @StateObject private var live = SettingsLive()
    private let tick = Timer.publish(every: 0.8, on: .main, in: .common).autoconnect()

    private var saturationBinding: Binding<Double> {
        Binding(get: { s.saturation }, set: { s.saturation = $0; s.rainbow = false })
    }
    private var brightnessBinding: Binding<Double> {
        Binding(get: { s.brightness }, set: { s.brightness = $0; s.rainbow = false })
    }
    private var hueBinding: Binding<Double> {
        Binding(get: { s.hue }, set: { s.hue = $0; s.rainbow = false })
    }

    private func shortShape(_ p: PointerShape) -> String {
        switch p {
        case .arrow: return "Arrow"
        case .crosshair: return "Cross"
        case .dot: return "Dot"
        case .target: return "Target"
        case .none: return "None"
        }
    }

    private func shortAnim(_ a: OutlineAnimation) -> String {
        switch a {
        case .still: return "Still"
        case .breathe: return "Breathe"
        case .chase: return "Comet"
        case .rainbow: return "Rainbow"
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                header

                Card("Style") {
                    HStack(spacing: 10) {
                        ForEach(stylePresets) { p in
                            StyleCard(p: p, selected: s.styleIndex == p.id && s.rainbow == p.rainbow
                                        && (p.rainbow || s.colorHex.uppercased() == p.colorHex)) { s.apply(style: p) }
                        }
                    }
                    Text("A style sets color, pointer, glow and outline together. Fine-tune anything below.")
                        .font(.system(size: 11)).foregroundColor(.secondary)
                }

                Card("While you dictate") {
                    SwitchRow(title: "Turn my pointer into a microphone",
                              note: "Shows whenever any app is listening to your mic, and switches back by itself. Cursor Blip never hears or records audio.",
                              isOn: $s.dictationMic)
                    if s.dictationMic {
                        HStack(spacing: 10) {
                            ForEach(MicStyle.allCases) { m in
                                MicCard(style: m, color: s.color, selected: s.micStyle == m.rawValue) { s.micStyle = m.rawValue }
                            }
                        }
                    }
                }

                Card("Color") {
                    HStack(spacing: 9) {
                        ForEach(palettes, id: \.hex) { p in
                            Button { s.colorHex = p.hex; s.rainbow = false } label: {
                                Circle()
                                    .fill(Color(nsColor: NSColor(hex: p.hex)))
                                    .frame(width: 24, height: 24)
                                    .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1))
                                    .overlay(Circle().stroke(Color.primary, lineWidth: 2)
                                        .padding(-4)
                                        .opacity((!s.rainbow && s.colorHex.uppercased() == p.hex) ? 1 : 0))
                            }
                            .buttonStyle(.plain)
                            .help(p.name)
                        }
                        Spacer(minLength: 4)
                        Circle()
                            .fill(Color(nsColor: s.color))
                            .frame(width: 24, height: 24)
                            .overlay(Circle().stroke(Color.white.opacity(0.6), lineWidth: 1))
                            .opacity(s.rainbow ? 0.35 : 1)
                    }
                    HStack(spacing: 12) {
                        Text("Hue").font(.system(size: 13)).frame(width: 84, alignment: .leading)
                        HueSlider(hue: hueBinding)
                    }
                    SliderRow(title: "Richness", value: saturationBinding, range: 0.3...1)
                    SliderRow(title: "Brightness", value: brightnessBinding, range: 0.5...1)
                    SwitchRow(title: "Slowly cycle through all colors", isOn: $s.rainbow)
                }

                Card("Pointer") {
                    Picker("", selection: $s.pointerShape) {
                        ForEach(PointerShape.allCases) { Text(shortShape($0)).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented).labelsHidden()
                    SliderRow(title: "Size", value: $s.radiusPt, range: 20...100)
                    SwitchRow(title: "Soft glow around the pointer", isOn: $s.halo)
                    if s.halo {
                        SliderRow(title: "Glow", value: $s.haloTint, range: 0...0.4)
                        SwitchRow(title: "Gentle breathing", isOn: $s.haloBreathe)
                    }
                    SwitchRow(title: "Grow when I shake the mouse", isOn: $s.shake)
                    SwitchRow(title: "Ripple when I click", isOn: $s.clickRipple)
                    SwitchRow(title: "Fade when the mouse is still", isOn: $s.idleFade)
                }

                Card("Active window") {
                    SwitchRow(title: "Outline the window that has keyboard focus",
                              note: "That's where your typing and dictation will land.", isOn: $s.outline)
                    if s.outline {
                        Picker("", selection: $s.outlineAnimation) {
                            ForEach(OutlineAnimation.allCases) { Text(shortAnim($0)).tag($0.rawValue) }
                        }
                        .pickerStyle(.segmented).labelsHidden()
                        SliderRow(title: "Thickness", value: $s.outlineWidth, range: 2...10)
                        SwitchRow(title: "Show “Typing → App” label", isOn: $s.windowLabel)
                        SwitchRow(title: "Flash when focus moves", isOn: $s.pulseOnChange)
                    }
                }

                Card("Typing spot") {
                    SwitchRow(title: "Highlight the text cursor", isOn: $s.caret)
                    HStack(spacing: 8) {
                        Image(systemName: live.trusted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundColor(live.trusted ? .green : .orange)
                        Text(live.trusted ? "Accessibility is allowed" : "Needs Accessibility permission")
                            .font(.system(size: 12.5))
                        Spacer()
                        if !live.trusted { Button("Allow…") { Permissions.requestAccessibility() } }
                    }
                }

                Card("General") {
                    SwitchRow(title: "Show Cursor Blip in the Dock",
                              note: "Right-click the Dock icon for Settings and quick actions.", isOn: $s.showInDock)
                    SwitchRow(title: "Open when I log in", isOn: Binding(
                        get: { live.login },
                        set: { v in
                            do { try LoginItem.set(v); live.loginError = nil } catch { live.loginError = error.localizedDescription }
                            live.login = LoginItem.enabled
                        }))
                    if let e = live.loginError { Text(e).font(.caption).foregroundColor(.red) }
                    HStack {
                        Text("Find my cursor").font(.system(size: 13))
                        Spacer()
                        Picker("", selection: $s.hotKeyIndex) {
                            ForEach(HotKeyChoice.allCases) { Text($0.label).tag($0.rawValue) }
                        }
                        .labelsHidden().frame(width: 110)
                    }
                    HStack {
                        Button("Welcome & permissions…") { Windows.showOnboarding() }
                        Button("Reset everything") { s.reset() }
                        Spacer()
                    }
                }

                Text("Cursor Blip \(appVersion) · ISO Vision LLC · MIT License")
                    .font(.system(size: 10.5)).foregroundColor(.secondary)
                    .padding(.top, 2)
            }
            .padding(.horizontal, 22)
            .padding(.top, 38)
            .padding(.bottom, 22)
        }
        .frame(width: 620)
        .frame(maxHeight: .infinity)
        .background(VisualEffect().ignoresSafeArea())
        .ignoresSafeArea()
        .onReceive(tick) { _ in
            live.trusted = Permissions.accessibility
            live.login = LoginItem.enabled
        }
    }

    private var header: some View {
        HStack(spacing: 14) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 2) {
                Text("Cursor Blip").font(.system(size: 24, weight: .semibold, design: .rounded))
                Text("See your pointer. Know where your typing goes.")
                    .font(.system(size: 12.5)).foregroundColor(.secondary)
            }
            Spacer()
        }
        .padding(.bottom, 2)
    }
}
