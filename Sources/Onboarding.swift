import SwiftUI
import Combine

// MARK: - Window management (Settings + Welcome)

enum Windows {
    static var settingsWindow: NSWindow?
    static var onboardingWindow: NSWindow?

    static func showSettings() {
        if settingsWindow == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 620, height: 780),
                             styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView],
                             backing: .buffered, defer: false)
            w.contentView = NSHostingView(rootView: SettingsView())
            w.title = "Cursor Blip Settings"
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            // Not movable by its background: dragging a slider must move the slider, not the window.
            w.isMovableByWindowBackground = false
            w.isReleasedWhenClosed = false
            w.center()
            settingsWindow = w
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    static func showOnboarding() {
        if onboardingWindow == nil {
            let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 540, height: 580),
                             styleMask: [.titled, .closable, .fullSizeContentView],
                             backing: .buffered, defer: false)
            w.contentView = NSHostingView(rootView: OnboardingView())
            w.title = "Welcome to Cursor Blip"
            w.titlebarAppearsTransparent = true
            w.titleVisibility = .hidden
            w.isMovableByWindowBackground = true
            w.level = .floating          // stays visible next to System Settings during the permission step
            w.isReleasedWhenClosed = false
            w.center()
            NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: w, queue: .main) { _ in
                UserDefaults.standard.set(true, forKey: "onboardingDone")
                Windows.onboardingWindow = nil
            }
            onboardingWindow = w
        }
        NSApp.activate(ignoringOtherApps: true)
        onboardingWindow?.makeKeyAndOrderFront(nil)
    }

    static func closeOnboarding() { onboardingWindow?.close() }
}

// MARK: - First-run walkthrough

final class OnboardingModel: ObservableObject {
    @Published var step: OnboardingView.Step = .welcome
    @Published var trusted = Permissions.accessibility
    @Published var openAtLogin = true
}

struct OnboardingView: View {
    enum Step: Int { case welcome = 0, access, login, done }

    @StateObject private var m = OnboardingModel()
    private var step: Step { get { m.step } nonmutating set { m.step = newValue } }
    private var trusted: Bool { get { m.trusted } nonmutating set { m.trusted = newValue } }
    @ObservedObject private var s = Settings.shared
    private let tick = Timer.publish(every: 0.6, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch step {
                case .welcome: welcome
                case .access:  access
                case .login:   login
                case .done:    done
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 8) {
                ForEach(0..<4) { i in
                    Circle()
                        .fill(i == step.rawValue ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.top, 8)
        }
        .padding(.horizontal, 30)
        .padding(.top, 44)
        .padding(.bottom, 26)
        .frame(width: 540)
        .frame(maxHeight: .infinity)
        .background(VisualEffect().ignoresSafeArea())
        .ignoresSafeArea()
        .onReceive(tick) { _ in
            let now = Permissions.accessibility
            if now != trusted {
                trusted = now
                if now && step == .access {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                        if step == .access { step = .login }
                    }
                }
            }
        }
    }

    // MARK: Pages

    private var welcome: some View {
        VStack(spacing: 16) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 104, height: 104)
            Text("Welcome to Cursor Blip").font(.largeTitle.bold())
            Text("Never lose your cursor again, or send your dictation to the wrong window.")
                .font(.title3)
                .multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 12) {
                feature("cursorarrow.rays", "A bright halo and big pointer follow your mouse.")
                feature("macwindow", "The window with keyboard focus gets an animated outline labeled “Typing → App”.")
                feature("character.cursor.ibeam", "Your text cursor gets a glowing beacon.")
            }
            .padding(.top, 6)
            Spacer()
            Button("Get started") { step = .access }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
    }

    private var access: some View {
        VStack(spacing: 14) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 44))
                .foregroundColor(.accentColor)
            Text("Allow Accessibility").font(.title.bold())
            VStack(alignment: .leading, spacing: 8) {
                Text("**What it's for:** lets Cursor Blip find your text cursor and your active window.")
                Text("**What it never does:** read what you type, record your screen, or send anything off your Mac.")
            }
            .font(.callout)

            if trusted {
                Label("Accessibility is allowed", systemImage: "checkmark.circle.fill")
                    .foregroundColor(.green)
                    .font(.headline)
                    .padding(.top, 6)
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("1. Click **Allow Accessibility** below.")
                    Text("2. In the macOS box that appears, click **Open System Settings**.")
                    Text("3. Switch on **Cursor Blip** in the list.")
                }
                .font(.callout)
                .padding(.top, 4)
                Button("Allow Accessibility…") { Permissions.requestAccessibility() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                Button("Open the Accessibility list in System Settings") { Permissions.openAccessibilitySettings() }
                    .buttonStyle(.link)
                    .font(.caption)
            }
            Spacer()
            HStack {
                Button("Back") { step = .welcome }
                Spacer()
                Button(trusted ? "Continue" : "Skip for now") { step = .login }
                    .buttonStyle(.borderedProminent)
                    .tint(trusted ? .accentColor : .gray)
            }
        }
    }

    private var login: some View {
        VStack(spacing: 16) {
            Image(systemName: "power")
                .font(.system(size: 44))
                .foregroundColor(.accentColor)
            Text("Start automatically").font(.title.bold())
            Text("So it's always there when you sit down, with no need to remember to open it.")
                .multilineTextAlignment(.center)
            Toggle("Open Cursor Blip when I log in", isOn: $m.openAtLogin)
                .toggleStyle(.switch)
                .padding(.top, 8)
            Text("You can change this any time in Settings.").font(.caption).foregroundColor(.secondary)
            Spacer()
            HStack {
                Button("Back") { step = .access }
                Spacer()
                Button("Continue") {
                    try? LoginItem.set(m.openAtLogin)
                    step = .done
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private var done: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 52))
                .foregroundColor(.green)
            Text("You're all set").font(.largeTitle.bold())
            VStack(alignment: .leading, spacing: 12) {
                feature("dock.rectangle", "Right-click Cursor Blip in your Dock (or use its menu bar icon) for Settings.")
                feature("keyboard", "Press \(s.hotKey.label) any time to flash your pointer and window.")
                feature("paintpalette", "Open Settings to pick the shape, size, color and animation you like.")
            }
            Spacer()
            HStack {
                Button("Open Settings") { Windows.closeOnboarding(); Windows.showSettings() }
                Spacer()
                Button("Finish") { Windows.closeOnboarding() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            }
        }
    }

    private func feature(_ symbol: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundColor(.accentColor)
                .frame(width: 28)
            Text(text).font(.callout)
        }
    }
}
