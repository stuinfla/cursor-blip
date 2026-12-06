import Cocoa
import ApplicationServices
import Carbon
import ServiceManagement

let flashRequest = Notification.Name("com.isovision.cursorblip.flash")

final class AppController: NSObject, NSApplicationDelegate, NSMenuDelegate {
    static var shared: AppController!

    let s = Settings.shared
    var statusItem: NSStatusItem!

    let haloWin = makeOverlay(level: .screenSaver)
    let outlineWin = makeOverlay(level: .floating)
    let caretWin = makeOverlay(level: .statusBar)
    let haloView = HaloView()
    let outlineView = OutlineView()
    let caretView = CaretView()

    var tickCount = 0
    var settingsPending = false
    var shakeSamples: [(t: TimeInterval, x: CGFloat)] = []
    var shakeUntil: TimeInterval = 0
    var shakeScale: CGFloat = 1
    var flashStart: TimeInterval? = nil
    var rippleStart: TimeInterval? = nil
    var wasFlashing = false
    var pulseStart: TimeInterval = 0
    var pulseDuration: TimeInterval = 1.0
    var lastKey = ""
    var lastHaloScale: CGFloat = -1
    var haloDirty = true
    var lastMouse = CGPoint.zero
    var lastMoveTime: TimeInterval = 0
    var dictating = false
    var micLastOn: TimeInterval = -100
    var hotKeyRef: EventHotKeyRef?
    var hotKeyHandlerInstalled = false

    func now() -> TimeInterval { ProcessInfo.processInfo.systemUptime }

    // MARK: Launch

    func applicationDidFinishLaunching(_ n: Notification) {
        AppController.shared = self

        // Only one copy at a time: if it is already running, make it flash and quit this one.
        let bid = Bundle.main.bundleIdentifier ?? "com.isovision.cursorblip"
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bid)
            .filter { $0.processIdentifier != getpid() }
        if !others.isEmpty {
            DistributedNotificationCenter.default().postNotificationName(flashRequest, object: nil,
                                                                         userInfo: nil, deliverImmediately: true)
            NSApp.terminate(nil)
            return
        }

        if offerMoveToApplications() { return }

        haloWin.contentView = haloView
        outlineWin.contentView = outlineView
        caretWin.contentView = caretView

        // First launch of the redesigned version: adopt the new default style once.
        if !UserDefaults.standard.bool(forKey: "styleMigrated131") {
            s.apply(style: stylePresets[0])
            UserDefaults.standard.set(true, forKey: "styleMigrated131")
        }

        setupMainMenu()
        applyDockPolicy()
        setupStatusItem()
        registerHotKey()
        blipLog("v\(appVersion) launched from \(Bundle.main.bundlePath); login status raw=\(SMAppService.mainApp.status.rawValue) (0 off, 1 on, 2 needs approval, 3 not found); accessibility=\(AXIsProcessTrusted())")

        NotificationCenter.default.addObserver(self, selector: #selector(settingsDidChange),
                                               name: settingsChanged, object: nil)
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(flashNow),
                                                            name: flashRequest, object: nil)

        NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]) { [weak self] _ in
            self?.updateMouse()
        }
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.clicked()
        }
        NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] e in
            self?.clicked()
            return e
        }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(appActivated),
                                                          name: NSWorkspace.didActivateApplicationNotification, object: nil)

        let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)

        flash()   // visible confirmation that the app is running

        // Keep Cursor Blip current: check GitHub for a newer, notarized release (see Updater.swift).
        Updater.shared.isBusy = { [weak self] in self?.dictating ?? false }
        Updater.shared.log = { [weak self] m in self?.blipLog(m) }
        Updater.shared.start()

        if !UserDefaults.standard.bool(forKey: "onboardingDone") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { Windows.showOnboarding() }
        }
    }

    @objc func appActivated(_ note: Notification) { pollFocus(now()) }

    /// Opening Cursor Blip again (Dock, Finder, Spotlight) shows Settings and flashes the pointer.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        flash()
        if !flag { Windows.showSettings() }
        return false
    }

    @objc func settingsDidChange() {
        settingsPending = true
        applyDockPolicy()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    // MARK: Dock

    /// Cursor Blip lives in the Dock by default (right-click it for Settings). Can be turned off in Settings.
    func applyDockPolicy() {
        let want: NSApplication.ActivationPolicy = s.showInDock ? .regular : .accessory
        guard NSApp.activationPolicy() != want else { return }
        NSApp.setActivationPolicy(want)
    }

    /// What you see when you right-click the Dock icon.
    func applicationDockMenu(_ sender: NSApplication) -> NSMenu? {
        let m = NSMenu()
        m.autoenablesItems = false
        add(m, "Settings…", #selector(openSettings))
        add(m, "Find my cursor now", #selector(flashNow))
        m.addItem(.separator())
        add(m, "Microphone pointer while dictating", #selector(toggleMic), checked: s.dictationMic)
        add(m, "Outline the active window", #selector(toggleOutline), checked: s.outline)
        m.addItem(.separator())
        add(m, "Welcome & permissions…", #selector(openWelcome))
        return m
    }

    /// A small menu bar for when Cursor Blip is the front app (Settings is ⌘,).
    func setupMainMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.autoenablesItems = false
        add(appMenu, "About Cursor Blip", #selector(showAbout))
        appMenu.addItem(.separator())
        add(appMenu, "Settings…", #selector(openSettings), key: ",")
        add(appMenu, "Welcome & permissions…", #selector(openWelcome))
        appMenu.addItem(.separator())
        let hide = NSMenuItem(title: "Hide Cursor Blip", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(hide)
        appMenu.addItem(.separator())
        add(appMenu, "Quit Cursor Blip", #selector(quit), key: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let winItem = NSMenuItem()
        let winMenu = NSMenu(title: "Window")
        winMenu.addItem(NSMenuItem(title: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))
        winMenu.addItem(NSMenuItem(title: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m"))
        winItem.submenu = winMenu
        main.addItem(winItem)
        NSApp.windowsMenu = winMenu

        NSApp.mainMenu = main
    }

    @objc func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    func clicked() {
        guard s.clickRipple else { return }
        rippleStart = now()
        haloDirty = true
    }

    // MARK: Install location (so it can start at login and keep its permission)

    /// Returns true when the app is relaunching from its new home and this copy should stop.
    func offerMoveToApplications() -> Bool {
        let path = Bundle.main.bundlePath
        let home = NSHomeDirectory()
        if path.hasPrefix("/Applications/") || path.hasPrefix(home + "/Applications/") || path.contains("/build/") { return false }
        if UserDefaults.standard.bool(forKey: "declinedMove") { return false }

        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = "Move Cursor Blip to your Applications folder?"
        a.informativeText = "Keeping it there lets it start automatically when you log in, and keeps your permissions in place."
        a.addButton(withTitle: "Move to Applications")
        a.addButton(withTitle: "Not now")
        guard a.runModal() == .alertFirstButtonReturn else {
            UserDefaults.standard.set(true, forKey: "declinedMove")
            return false
        }

        let destDir = home + "/Applications"
        let dest = destDir + "/Cursor Blip.app"
        do {
            try FileManager.default.createDirectory(atPath: destDir, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: dest) { try FileManager.default.removeItem(atPath: dest) }
            try FileManager.default.copyItem(atPath: path, toPath: dest)
        } catch {
            let e = NSAlert()
            e.messageText = "Couldn't move Cursor Blip"
            e.informativeText = error.localizedDescription + "\n\nIt will keep running from where it is."
            e.runModal()
            return false
        }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", "xattr -dr com.apple.quarantine '\(dest)'; sleep 1.5; open '\(dest)'"]
        try? p.run()
        NSApp.terminate(nil)
        return true
    }

    // MARK: Log

    func blipLog(_ message: String) {
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/CursorBlip.log")
        let line = "\(Date()) \(message)\n"
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile()
            h.write(Data(line.utf8))
            try? h.close()
        } else {
            try? line.write(to: url, atomically: true, encoding: .utf8)
        }
    }

    // MARK: Color

    func currentColor(_ t: TimeInterval) -> NSColor {
        if s.rainbow {
            let h = (t / 8).truncatingRemainder(dividingBy: 1)
            return NSColor(hue: CGFloat(h), saturation: 1, brightness: 0.95, alpha: 1)
        }
        return s.color
    }

    // MARK: Main loop

    func tick() {
        tickCount += 1
        let t = now()

        if settingsPending {
            settingsPending = false
            if s.hotKeyIndex != registeredHotKeyIndex { registerHotKey() }
            lastHaloScale = -1
            haloDirty = true
            pollFocus(t)
        }

        updateMouse()
        if tickCount % 12 == 0 { updateMic(t) }

        let target: CGFloat = (s.shake && t < shakeUntil) ? CGFloat(s.shakeScale) : 1.0
        shakeScale += (target - shakeScale) * 0.18
        if abs(shakeScale - target) < 0.005 { shakeScale = target }

        let fe = flashElapsed(t)
        let re = rippleElapsed(t)
        if (fe != nil) != wasFlashing { wasFlashing = fe != nil; haloDirty = true }

        let animated = (s.halo && s.haloBreathe) || s.rainbow || dictating
        let needsRedraw = abs(shakeScale - lastHaloScale) > 0.001 || fe != nil || re != nil || haloDirty
            || (animated && tickCount % 2 == 0)

        if haloWin.isVisible && needsRedraw {
            haloView.radius = s.radius
            haloView.scale = shakeScale
            haloView.color = currentColor(t)
            haloView.showHalo = s.halo
            haloView.shape = s.shape
            haloView.haloTint = CGFloat(s.haloTint)
            haloView.breathePhase = s.haloBreathe ? t : nil
            haloView.flashElapsed = fe
            haloView.rippleElapsed = re
            haloView.dictating = dictating
            haloView.dictPhase = t
            haloView.micStyle = MicStyle(rawValue: s.micStyle) ?? .studio
            haloView.cursorScale = systemCursorScale
            haloView.needsDisplay = true
            lastHaloScale = shakeScale
            haloDirty = false
        }

        // Fade the halo when the mouse has been still for a while.
        let still = t - lastMoveTime > 2.5
        let alphaTarget: CGFloat = (s.idleFade && still && fe == nil && !dictating) ? 0.1 : 1.0
        let a = haloWin.alphaValue
        if abs(a - alphaTarget) > 0.01 { haloWin.alphaValue = a + (alphaTarget - a) * 0.15 }
        else if a != alphaTarget { haloWin.alphaValue = alphaTarget }

        if tickCount % 2 == 0 { animateOverlays(t) }
        if tickCount % 6 == 0 { pollFocus(t) }
    }

    /// How big the macOS pointer is set to be (1 = normal, up to 4).
    var systemCursorScale: CGFloat = 1
    func readSystemCursorScale() {
        if let v = CFPreferencesCopyAppValue("mouseDriverCursorSize" as CFString,
                                              "com.apple.universalaccess" as CFString) as? NSNumber {
            systemCursorScale = min(max(CGFloat(truncating: v), 1), 4)
        }
    }

    func updateMic(_ t: TimeInterval) {
        if tickCount % 120 == 0 { readSystemCursorScale() }
        let on = s.dictationMic && MicMonitor.inUse()
        if on { micLastOn = t }
        let shown = on || (t - micLastOn < 0.4)      // short grace period so it doesn't flicker
        if shown != dictating {
            dictating = shown
            haloDirty = true
            blipLog(shown ? "microphone in use: showing mic pointer" : "microphone idle: back to normal pointer")
            pollFocus(t)
        }
    }

    func updateMouse() {
        let p = NSEvent.mouseLocation
        let t = now()
        if abs(p.x - lastMouse.x) > 0.5 || abs(p.y - lastMouse.y) > 0.5 {
            lastMouse = p
            lastMoveTime = t
        }
        if s.shake { trackShake(p, t) }

        let wanted = s.halo || s.shape != .none || dictating || flashElapsed(t) != nil || rippleElapsed(t) != nil
        if wanted {
            let reach = max(5.6, CGFloat(s.shake ? max(s.shakeScale, 1) : 1) * 2.3 + 0.3)
            let side = s.radius * reach * 2 + 40
            let frame = NSRect(x: p.x - side / 2, y: p.y - side / 2, width: side, height: side)
            if haloWin.frame != frame { haloWin.setFrame(frame, display: false) }
            if !haloWin.isVisible { haloWin.orderFrontRegardless(); haloDirty = true }
        } else if haloWin.isVisible {
            haloWin.orderOut(nil)
        }
    }

    func trackShake(_ p: CGPoint, _ t: TimeInterval) {
        if let last = shakeSamples.last, abs(last.x - p.x) < 1 { return }
        shakeSamples.append((t, p.x))
        shakeSamples.removeAll { t - $0.t > 0.6 }
        guard shakeSamples.count >= 2 else { return }
        var reversals = 0
        var dir = 0
        var travel: CGFloat = 0
        for i in 1..<shakeSamples.count {
            let dx = shakeSamples[i].x - shakeSamples[i - 1].x
            travel += abs(dx)
            if abs(dx) > 3 {
                let sgn = dx > 0 ? 1 : -1
                if dir != 0 && sgn != dir { reversals += 1 }
                dir = sgn
            }
        }
        if reversals >= 4 && travel > 500 { shakeUntil = t + 1.3 }
    }

    // MARK: Flash / pulse

    @objc func flashNow() { flash() }

    func flash() {
        let t = now()
        flashStart = t
        startPulse(t, 1.6)
        haloDirty = true
        updateMouse()
        pollFocus(t)
        if s.outline && outlineWin.isVisible { outlineView.burst() }
    }

    func flashElapsed(_ t: TimeInterval) -> Double? {
        guard let f = flashStart else { return nil }
        let e = t - f
        if e > 1.9 { flashStart = nil; return nil }
        return e
    }

    func rippleElapsed(_ t: TimeInterval) -> Double? {
        guard let r = rippleStart else { return nil }
        let e = t - r
        if e > 0.5 { rippleStart = nil; return nil }
        return e
    }

    func startPulse(_ t: TimeInterval, _ d: TimeInterval) {
        pulseStart = t
        pulseDuration = d
    }

    func animateOverlays(_ t: TimeInterval) {
        if caretWin.isVisible {
            let p = CGFloat(max(0, 1 - (t - pulseStart) / pulseDuration))
            caretView.phase = t
            caretView.pulse = p
            caretView.color = currentColor(t)
            caretView.needsDisplay = true
        }
    }

    // MARK: Focus tracking (active window + typing spot)

    func hideOutline() { if outlineWin.isVisible { outlineWin.orderOut(nil) } }
    func hideCaret() { if caretWin.isVisible { caretWin.orderOut(nil) } }

    func pollFocus(_ t: TimeInterval) {
        guard let app = NSWorkspace.shared.frontmostApplication else { hideOutline(); hideCaret(); return }
        let pid = app.processIdentifier

        let trusted = AXIsProcessTrusted()
        var winRect: CGRect? = nil
        var key = ""
        var appEl: AXUIElement? = nil

        if trusted {
            let el = AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(el, 0.15)
            appEl = el
            var w: CFTypeRef?
            if AXUIElementCopyAttributeValue(el, kAXFocusedWindowAttribute as CFString, &w) == .success, let wref = w {
                let wel = wref as! AXUIElement
                if let r = axRect(wel), r.width > 60, r.height > 40 {
                    winRect = r
                    key = "ax-\(pid)-\(CFHash(wel))"
                }
            }
        }
        if winRect == nil, let (r, num) = cgFrontWindow(pid: pid) {
            winRect = r
            key = "cg-\(num)"
        }

        var focusChanged = false
        if winRect != nil, key != lastKey {
            lastKey = key
            focusChanged = true
            startPulse(t, 1.0)
        }
        if winRect == nil { lastKey = "" }

        // Active-window outline
        if s.outline, let wr = winRect {
            let ak = toAppKit(wr)
            let m = outlineView.margin
            let frame = ak.insetBy(dx: -m, dy: -m)
            let screen = NSScreen.screens.first(where: { $0.frame.intersects(ak) }) ?? NSScreen.main
            let top = screen?.visibleFrame.maxY ?? (ak.maxY + 100)
            let inside = (top - ak.maxY) < (m + 4)
            var name = app.localizedName ?? ""
            if name.count > 28 { name = String(name.prefix(27)) + "…" }
            var label = ""
            if s.windowLabel && !name.isEmpty {
                label = dictating ? "🎙 Dictating → \(name)" : "Typing → \(name)"
            }

            if outlineWin.frame != frame { outlineWin.setFrame(frame, display: false) }
            outlineView.label = label
            outlineView.pillInside = inside
            outlineView.pillColor = currentColor(t)
            let anim = s.rainbow ? OutlineAnimation.rainbow : s.outlineAnim
            outlineView.configure(color: s.color, width: CGFloat(s.outlineWidth), animation: anim)
            if !outlineWin.isVisible { outlineWin.orderFrontRegardless(); outlineView.needsDisplay = true }
            if focusChanged && s.pulseOnChange { outlineView.burst() }
        } else {
            hideOutline()
        }

        // Typing-spot beacon (needs Accessibility)
        if s.caret, trusted, let el = appEl, let spot = typingSpot(appEl: el) {
            caretView.color = currentColor(t)
            if let c = spot.caret {
                let ak = toAppKit(c)
                let pad: CGFloat = 50
                let boxH = max(ak.height, 16)
                caretWin.setFrame(CGRect(x: ak.minX - pad, y: ak.midY - boxH / 2 - pad,
                                         width: pad * 2, height: boxH + pad * 2), display: false)
                caretView.caretRect = CGRect(x: pad, y: pad, width: 0, height: boxH)
                caretView.elementRect = nil
            } else if let e = spot.element {
                let ak = toAppKit(e)
                let pad: CGFloat = 14
                caretWin.setFrame(ak.insetBy(dx: -pad, dy: -pad), display: false)
                caretView.caretRect = nil
                caretView.elementRect = CGRect(x: pad, y: pad, width: ak.width, height: ak.height)
            }
            if !caretWin.isVisible { caretWin.orderFrontRegardless() }
            caretView.needsDisplay = true
        } else {
            hideCaret()
        }
    }

    // MARK: Hotkey

    var registeredHotKeyIndex = -1

    func registerHotKey() {
        if !hotKeyHandlerInstalled {
            var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { (_, _, _) -> OSStatus in
                DispatchQueue.main.async { AppController.shared.flash() }
                return noErr
            }, 1, &spec, nil, nil)
            hotKeyHandlerInstalled = true
        }
        if let r = hotKeyRef { UnregisterEventHotKey(r); hotKeyRef = nil }
        let hk = s.hotKey
        let id = EventHotKeyID(signature: OSType(0x43464E44), id: 1)
        RegisterEventHotKey(hk.keyCode, hk.modifiers, id, GetApplicationEventTarget(), 0, &hotKeyRef)
        registeredHotKeyIndex = s.hotKeyIndex
    }

    // MARK: Menu

    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let b = statusItem.button {
            if let img = NSImage(systemSymbolName: "cursorarrow.rays", accessibilityDescription: "Cursor Blip") {
                img.isTemplate = true
                b.image = img
            } else {
                b.title = "◎"
            }
        }
        let m = NSMenu()
        m.delegate = self
        m.autoenablesItems = false
        statusItem.menu = m
    }

    func menuNeedsUpdate(_ menu: NSMenu) { rebuildMenu(menu) }

    @discardableResult
    func add(_ menu: NSMenu, _ title: String, _ sel: Selector?, checked: Bool = false, tag: Int = 0,
             key: String = "", enabled: Bool = true) -> NSMenuItem {
        let it = NSMenuItem(title: title, action: sel, keyEquivalent: key)
        it.target = self
        it.state = checked ? .on : .off
        it.tag = tag
        it.isEnabled = enabled
        menu.addItem(it)
        return it
    }

    func rebuildMenu(_ m: NSMenu) {
        m.removeAllItems()
        add(m, "Cursor Blip \(appVersion)", nil, enabled: false)
        if let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != getpid(),
           let name = app.localizedName {
            add(m, "Typing goes to: \(name)", nil, enabled: false)
        }
        m.addItem(.separator())

        add(m, "Pointer halo", #selector(toggleHalo), checked: s.halo)
        add(m, "Outline the active window", #selector(toggleOutline), checked: s.outline)
        add(m, "Highlight the typing spot", #selector(toggleCaret), checked: s.caret)
        add(m, "Microphone pointer while dictating", #selector(toggleMic), checked: s.dictationMic)

        let shapeItem = NSMenuItem(title: "Pointer shape", action: nil, keyEquivalent: "")
        let shapeMenu = NSMenu()
        for sh in PointerShape.allCases {
            add(shapeMenu, sh.label, #selector(pickShape(_:)), checked: s.shape == sh, tag: sh.rawValue)
        }
        shapeItem.submenu = shapeMenu
        m.addItem(shapeItem)

        let sizeItem = NSMenuItem(title: "Size", action: nil, keyEquivalent: "")
        let sizeMenu = NSMenu()
        for (i, c) in sizePresets.enumerated() {
            add(sizeMenu, c.name, #selector(pickSize(_:)), checked: abs(s.radiusPt - c.radius) < 1, tag: i)
        }
        sizeItem.submenu = sizeMenu
        m.addItem(sizeItem)

        let colorItem = NSMenuItem(title: "Color", action: nil, keyEquivalent: "")
        let colorMenu = NSMenu()
        for (i, p) in palettes.enumerated() {
            add(colorMenu, p.name, #selector(pickColor(_:)), checked: !s.rainbow && s.colorHex.uppercased() == p.hex, tag: i)
        }
        add(colorMenu, "Rainbow", #selector(pickRainbow), checked: s.rainbow)
        colorItem.submenu = colorMenu
        m.addItem(colorItem)

        m.addItem(.separator())
        add(m, "Find my cursor now   \(s.hotKey.label)", #selector(flashNow))
        add(m, "Settings…", #selector(openSettings), key: ",")
        add(m, "Welcome & permissions…", #selector(openWelcome))
        add(m, "Launch at login", #selector(toggleLogin), checked: LoginItem.enabled)
        if let v = Updater.shared.readyVersion {
            add(m, "Restart to update to \(v)", #selector(restartForUpdate))
        } else {
            add(m, "Check for updates…", #selector(checkForUpdates))
        }
        add(m, "Update automatically", #selector(toggleAutoUpdate), checked: Updater.shared.automatic)

        m.addItem(.separator())
        if AXIsProcessTrusted() {
            add(m, "Accessibility: allowed ✓", nil, enabled: false)
        } else {
            add(m, "Allow Accessibility (for typing spot)…", #selector(grantAX))
        }
        add(m, "Quit Cursor Blip", #selector(quit), key: "q")
    }

    @objc func toggleHalo()    { s.halo.toggle() }
    @objc func toggleOutline() { s.outline.toggle() }
    @objc func toggleCaret()   { s.caret.toggle() }
    @objc func toggleMic()     { s.dictationMic.toggle() }
    @objc func pickShape(_ sender: NSMenuItem) { s.pointerShape = sender.tag }
    @objc func pickSize(_ sender: NSMenuItem)  { s.radiusPt = sizePresets[sender.tag].radius }
    @objc func pickColor(_ sender: NSMenuItem) { s.rainbow = false; s.colorHex = palettes[sender.tag].hex }
    @objc func pickRainbow() { s.rainbow = true }
    @objc func openSettings() { Windows.showSettings() }
    @objc func openWelcome() { Windows.showOnboarding() }

    @objc func toggleLogin() {
        do {
            try LoginItem.set(!LoginItem.enabled)
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            let a = NSAlert()
            a.messageText = "Couldn't change Launch at Login"
            a.informativeText = error.localizedDescription
            a.runModal()
        }
    }

    @objc func checkForUpdates() { Updater.shared.check(manual: true) }
    @objc func restartForUpdate() { Updater.shared.installNow() }
    @objc func toggleAutoUpdate() { Updater.shared.automatic.toggle() }
    @objc func grantAX() { Permissions.requestAccessibility() }

    @objc func quit() { NSApp.terminate(nil) }
}

let app = NSApplication.shared
let delegate = AppController()
app.delegate = delegate
app.setActivationPolicy(Settings.shared.showInDock ? .regular : .accessory)
app.run()
