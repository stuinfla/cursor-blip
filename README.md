# Cursor Blip

**Know which window you're typing into, and whether your mic is on.**

<p align="center">
  <img src="assets/hero.svg" alt="Three coding sessions. As you click each one, a glowing outline and a Typing tag move to the window that has your keyboard." width="100%">
</p>

Cursor Blip is a free, open-source Mac app for people who run **a lot of AI coding sessions at once** (several terminals, a couple of editors,
agents working in parallel). Every window looks nearly the same, so it's easy to lose track of where your words are going. Cursor Blip makes it obvious:
the window with your keyboard glows, your text cursor pulses, and your pointer turns into a microphone whenever an app is listening.

**[Watch the 47-second video and see the page](https://stuinfla.github.io/cursor-blip/)** ·
**[Download for Mac](https://github.com/stuinfla/cursor-blip/releases/latest/download/Cursor-Blip.dmg)** ·
[Install in one line](#install)

## Two mistakes it prevents

<p align="center">
  <img src="assets/problem.svg" alt="Left: a coding instruction typed into the wrong project and answered with 'I don't see a checkout button'. Right: three minutes of talking with dictation off, and nothing captured." width="100%">
</p>

1. **Right instruction, wrong project.** You send the perfect prompt to the session next door. Cursor Blip outlines the window that has your keyboard, with a label such as "Typing → Terminal", so you can see it before you hit Return.
2. **Brilliant idea, mic was off.** You talk for three minutes and then find out dictation never started. With Cursor Blip your pointer becomes a microphone while *any* app is listening. No microphone? Dictation isn't on.

## What it does

<p align="center">
  <img src="assets/mic.svg" alt="The pointer turns into a pulsing microphone while an app is listening, the window tag changes to Dictating, and when the mic stops the pointer returns and the dictated words appear." width="100%">
</p>

- **Animated outline** around the window that has keyboard focus, with a "Typing → App" label. It flashes when focus moves.
- **Microphone pointer.** While *any* app is listening to your mic (macOS Dictation, Wispr Flow, a recorder...) your pointer becomes a
  pulsing microphone (pick Studio, Badge, Orb or Waves in Settings) with a red dot, and the window label reads "🎙 Dictating → App". When you stop, it switches back by itself.
- **Typing-spot beacon** on your text cursor, so you can find the caret in a wall of terminal output.
- **Big pointer + halo** that follows your mouse. Shake the mouse and it grows. Click and it ripples.
- **Find my cursor** shortcut (default ⌃⌥F) flashes everything at once.
- **Curated styles** (Aurora, Ember, Tide, Prism) plus simple settings: pointer shape, size, color and hue, outline animation (still, breathe, comet, rainbow).
- **Friendly first run**: a welcome window walks through the one permission it needs and offers to start at login.

It's a small macOS app (Dock + menu bar; right-click the Dock icon for Settings).

## Install

**One line (recommended).** Paste into Terminal:

```bash
curl -fsSL https://raw.githubusercontent.com/stuinfla/cursor-blip/main/install.sh | bash
```

**Or** download [`Cursor-Blip.dmg`](https://github.com/stuinfla/cursor-blip/releases/latest/download/Cursor-Blip.dmg),
drag the app to Applications and open it. Requires macOS 13 or newer; works on Apple Silicon and Intel.

If macOS says it can't verify the app: System Settings → Privacy & Security → **Open Anyway**.
(The app is signed with a Developer ID; Apple's notarization review for this build is still in progress. The one-line install doesn't show that message.)

## Privacy

Cursor Blip has no network code, records no audio or screen, and does not read what you type. The Accessibility permission is used only
to ask macOS which window and text cursor have focus. The microphone pointer only checks whether some app has audio input running
(no permission needed, and it never hears anything). It keeps a small log at `~/Library/Logs/CursorBlip.log` and its settings on your Mac. The source is right here, so you can check.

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
| `assets/*.svg` | The animated diagrams above (generated by `Tools/make_readme_svgs.py`) |

Change a default in `Settings.swift`, run `bash build.sh --install`, done.

## License

MIT, see [LICENSE](LICENSE). Made by Stuart Kerr, [ISO Vision AI](https://isovision.ai/).
