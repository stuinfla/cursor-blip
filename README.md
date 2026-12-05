# Cursor Blip

**Never lose your cursor, or send your dictation to the wrong window again.**

Cursor Blip is a small macOS app (Dock + menu bar; right-click the Dock icon for Settings) for people who keep a lot of windows open (coders, dictators, anyone with
two monitors and thirty tabs). It makes it obvious where your pointer is and which window will receive your typing.

- **Big pointer + halo** that follows your mouse. Shake the mouse and it grows. Click and it ripples.
- **Animated outline** around the window that has keyboard focus, with a "Typing → App" label. It flashes when focus moves.
- **Typing-spot beacon** on your text cursor.
- **Microphone pointer.** While *any* app is listening to your mic (macOS Dictation, Wispr Flow, a recorder...) your pointer becomes a
  pulsing microphone (pick Studio, Badge, Orb or Waves in Settings) with a red dot, and the window label reads "🎙 Dictating → App". When you stop, it switches back by itself.
  Talk for a paragraph with no microphone showing? Dictation isn't on.
- **Find my cursor** shortcut (default ⌃⌥F) flashes everything at once.
- **Curated styles** (Aurora, Ember, Tide, Prism) plus simple settings: pointer shape, size, color and hue, outline animation (still, breathe, comet, rainbow).
- **Friendly first run**: a welcome window walks through the one permission it needs and offers to start at login.

## Install

**One line (recommended).** Paste into Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/stuinfla/cursor-blip/main/install.sh | bash
```

**Or** download `Cursor-Blip.dmg` from the [latest release](https://github.com/stuinfla/cursor-blip/releases/latest),
drag the app to Applications and open it. Requires macOS 13 or newer; works on Apple Silicon and Intel.

If macOS says it can't verify the app: System Settings → Privacy & Security → **Open Anyway**.

## Privacy

Cursor Blip has no network code, records no audio or screen, and does not read what you type. The Accessibility permission is used only
to ask macOS which window and text cursor have focus. The microphone pointer only checks whether some app has audio input running
(no permission needed, and it never hears anything).

## Build it yourself

You need the Xcode command-line tools (`xcode-select --install`). Then:

```bash
git clone https://github.com/stuinfla/cursor-blip.git
cd cursor-blip
bash build.sh --install      # builds, then installs to ~/Applications
```

`bash package.sh` makes the universal, signed DMG and zip (it signs with your Developer ID and notarizes if you have set that up).

### Where things live

| File | What it does |
| --- | --- |
| `Sources/main.swift` | App controller: tracking, overlays, menu, hotkey |
| `Sources/Views.swift` | Halo, pointer shapes, microphone, animated outline, typing beacon |
| `Sources/Settings.swift` | Every setting (saved in UserDefaults) |
| `Sources/SettingsView.swift`, `Sources/Onboarding.swift` | SwiftUI settings and welcome windows |
| `Sources/Accessibility.swift` | Finds the focused window and text caret |
| `Sources/Mic.swift` | Detects when another app is using the microphone |

Change a default in `Settings.swift`, run `bash build.sh --install`, done.

## License

MIT, see [LICENSE](LICENSE). Made by Stuart Kerr, ISO Vision LLC.
