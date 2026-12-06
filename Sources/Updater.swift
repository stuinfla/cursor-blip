import Cocoa

/// Keeps Cursor Blip up to date on its own.
///
/// Every few hours it asks GitHub for the newest release. When that release is newer than this app, it downloads
/// Cursor-Blip.zip into a private folder and checks the app inside before touching anything:
///   1. it is the Cursor Blip bundle, at exactly the version the release names,
///   2. its signature is intact and belongs to ISO Vision's Developer ID team,
///   3. Gatekeeper accepts it, which also means Apple notarized it.
/// Only then does it swap the new app in and relaunch, and never while you are dictating or another app is
/// using the microphone. Nothing from the download runs until all three checks pass.
final class Updater {
    static let shared = Updater()

    static let teamID = "8RVLS3JC6K"
    static let bundleID = "com.isovision.cursorblip"

    private let feed = URL(string: "https://api.github.com/repos/stuinfla/cursor-blip/releases/latest")!
    private let releasePage = URL(string: "https://github.com/stuinfla/cursor-blip/releases/latest")!
    private let assetName = "Cursor-Blip.zip"
    private let assetPathPrefix = "/stuinfla/cursor-blip/releases/download/"
    private let maxZipBytes = 60_000_000

    /// Set by the app: true while the microphone is in use (dictation or a call). The app is never restarted then.
    var isBusy: () -> Bool = { false }
    var log: (String) -> Void = { _ in }

    private(set) var readyVersion: String?
    private var stagedApp: URL?
    private var working = false
    private var installScheduled = false
    private var timer: Timer?
    private let queue = DispatchQueue(label: "com.isovision.cursorblip.updater")

    /// "Update automatically" (on unless you turn it off in the menu).
    var automatic: Bool {
        get { UserDefaults.standard.object(forKey: "autoUpdate") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "autoUpdate") }
    }

    // MARK: Schedule

    func start() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in self?.check(manual: false) }
        let t = Timer(timeInterval: 6 * 3600, repeats: true) { [weak self] _ in self?.check(manual: false) }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    // MARK: Check

    private enum Outcome {
        case upToDate
        case ready(version: String, app: URL)
        case failed(String)
    }

    func check(manual: Bool) {
        if working {
            if manual { alert("Already checking", "Cursor Blip is looking for an update right now.") }
            return
        }
        if !manual && !automatic { return }
        working = true
        queue.async { [weak self] in
            guard let self = self else { return }
            let outcome = self.runCheck()
            DispatchQueue.main.async {
                self.working = false
                self.finish(outcome, manual: manual)
            }
        }
    }

    private func finish(_ outcome: Outcome, manual: Bool) {
        switch outcome {
        case .upToDate:
            log("update: up to date (\(appVersion))")
            if manual { alert("You're up to date", "Cursor Blip \(appVersion) is the newest version.") }
        case .failed(let why):
            log("update: \(why)")
            if manual { alert("Couldn't check for updates", why) }
        case .ready(let v, let app):
            log("update: \(v) downloaded and verified")
            readyVersion = v
            stagedApp = app
            if automatic {
                scheduleInstall()
            } else if manual {
                NSApp.activate(ignoringOtherApps: true)
                let a = NSAlert()
                a.messageText = "Cursor Blip \(v) is ready"
                a.informativeText = "It was checked and is safe to install. Restart Cursor Blip now to finish the update?"
                a.addButton(withTitle: "Restart now")
                a.addButton(withTitle: "Later")
                if a.runModal() == .alertFirstButtonReturn { installNow() }
            }
        }
    }

    /// Waits for a quiet moment (microphone not in use), then restarts into the new version.
    private func scheduleInstall() {
        guard !installScheduled else { return }
        installScheduled = true
        func attempt() {
            if isBusy() {
                DispatchQueue.main.asyncAfter(deadline: .now() + 300) { attempt() }
            } else {
                installScheduled = false
                installNow()
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { attempt() }
    }

    // MARK: Download and verify (background queue)

    private func runCheck() -> Outcome {
        guard let data = download(feed, maxBytes: 2_000_000) else { return .failed("Couldn't reach GitHub. It will try again later.") }
        guard let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let tag = json["tag_name"] as? String else { return .failed("GitHub's answer wasn't what Cursor Blip expected.") }
        let version = tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
        guard let latest = Updater.parse(version), let mine = Updater.parse(appVersion) else {
            return .failed("Couldn't read the version number (\(tag)).")
        }
        guard Updater.isNewer(latest, than: mine) else { return .upToDate }

        // Already downloaded and verified earlier in this run.
        if readyVersion == version, let app = stagedApp, FileManager.default.fileExists(atPath: app.path) {
            return .ready(version: version, app: app)
        }

        guard let assets = json["assets"] as? [[String: Any]],
              let asset = assets.first(where: { ($0["name"] as? String) == assetName }),
              let urlString = asset["browser_download_url"] as? String,
              let url = URL(string: urlString),
              url.scheme == "https", url.host == "github.com", url.path.hasPrefix(assetPathPrefix)
        else { return .failed("Version \(version) has no download Cursor Blip can trust yet.") }
        if let size = asset["size"] as? Int, size > maxZipBytes { return .failed("The download for \(version) is larger than expected, so it was skipped.") }

        guard let zip = download(url, maxBytes: maxZipBytes) else { return .failed("The download for \(version) didn't finish. It will try again later.") }

        // Unpack into a private folder owned by this user only.
        let fm = FileManager.default
        let root = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/CursorBlip/Update")
        try? fm.removeItem(at: root)
        do { try fm.createDirectory(at: root, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]) }
        catch { return .failed("Couldn't make a folder for the update.") }
        let zipURL = root.appendingPathComponent("update.zip")
        let outDir = root.appendingPathComponent("new")
        do { try zip.write(to: zipURL) } catch { return .failed("Couldn't save the update.") }
        guard run("/usr/bin/ditto", ["-x", "-k", zipURL.path, outDir.path]).status == 0 else { return .failed("The update file couldn't be opened.") }
        try? fm.removeItem(at: zipURL)

        let app = outDir.appendingPathComponent("Cursor Blip.app")
        if let problem = verify(app, expectedVersion: version) {
            try? fm.removeItem(at: root)
            return .failed("Version \(version) was downloaded but not installed: \(problem)")
        }
        return .ready(version: version, app: app)
    }

    /// Returns nil when the app passes every check, otherwise a plain-language reason.
    private func verify(_ app: URL, expectedVersion: String) -> String? {
        guard let info = NSDictionary(contentsOf: app.appendingPathComponent("Contents/Info.plist")) as? [String: Any] else {
            return "it isn't a Cursor Blip app."
        }
        guard (info["CFBundleIdentifier"] as? String) == Updater.bundleID else { return "it isn't Cursor Blip." }
        guard (info["CFBundleShortVersionString"] as? String) == expectedVersion else { return "its version doesn't match the release." }

        let sig = run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path])
        guard sig.status == 0 else { return "its signature is damaged." }

        let details = run("/usr/bin/codesign", ["-d", "--verbose=2", app.path]).output
        guard details.split(separator: "\n").contains(where: { $0 == "TeamIdentifier=\(Updater.teamID)" }) else {
            return "it isn't signed by ISO Vision."
        }

        let gate = run("/usr/sbin/spctl", ["--assess", "--type", "execute", app.path])
        guard gate.status == 0 else { return "macOS doesn't accept it (it must be notarized by Apple)." }
        return nil
    }

    // MARK: Install (main thread)

    /// True when this copy of the app can be replaced in place.
    private func canReplaceSelf() -> Bool {
        let path = Bundle.main.bundlePath
        if path.contains("/AppTranslocation/") || path.hasPrefix("/Volumes/") { return false }
        let parent = (path as NSString).deletingLastPathComponent
        return FileManager.default.isWritableFile(atPath: parent) && FileManager.default.isWritableFile(atPath: path)
    }

    func installNow() {
        guard let src = stagedApp, FileManager.default.fileExists(atPath: src.path) else { return }
        guard canReplaceSelf() else {
            log("update: this copy can't be replaced in place; opening the download page")
            NSWorkspace.shared.open(releasePage)
            return
        }
        // Waits for this app to quit, swaps the folders (keeping the old one until the new one is in place),
        // then opens the new one. Paths arrive as arguments, never spliced into the script.
        let script = """
        while kill -0 "$1" 2>/dev/null; do sleep 0.3; done
        old="$3.updating-old"
        rm -rf "$old"
        if mv "$3" "$old"; then
          if mv "$2" "$3"; then
            xattr -dr com.apple.quarantine "$3" 2>/dev/null
            rm -rf "$old"
          else
            mv "$old" "$3"
          fi
        fi
        open "$3"
        """
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/bin/sh")
        p.arguments = ["-c", script, "sh", String(getpid()), src.path, Bundle.main.bundlePath]
        do {
            try p.run()
            log("update: restarting into \(readyVersion ?? "the new version")")
            NSApp.terminate(nil)
        } catch {
            log("update: couldn't start the installer: \(error.localizedDescription)")
        }
    }

    // MARK: Helpers

    private func alert(_ title: String, _ text: String) {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert()
        a.messageText = title
        a.informativeText = text
        a.runModal()
    }

    private func run(_ path: String, _ args: [String]) -> (status: Int32, output: String) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = pipe
        do { try p.run() } catch { return (-1, "") }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return (p.terminationStatus, String(decoding: data, as: UTF8.self))
    }

    /// Plain blocking download for use on the background queue. Returns nil on any failure or if it exceeds `maxBytes`.
    private func download(_ url: URL, maxBytes: Int) -> Data? {
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 60)
        req.setValue("CursorBlip/\(appVersion)", forHTTPHeaderField: "User-Agent")
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let sem = DispatchSemaphore(value: 0)
        var result: Data?
        URLSession.shared.dataTask(with: req) { data, resp, _ in
            if let http = resp as? HTTPURLResponse, http.statusCode == 200, let d = data, d.count <= maxBytes { result = d }
            sem.signal()
        }.resume()
        _ = sem.wait(timeout: .now() + 120)
        return result
    }

    /// "1.4.0" -> [1, 4, 0]; nil if it isn't plain dotted numbers.
    static func parse(_ v: String) -> [Int]? {
        let parts = v.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard !parts.isEmpty, !parts.contains(where: { $0 == nil }) else { return nil }
        return parts.compactMap { $0 }
    }

    static func isNewer(_ a: [Int], than b: [Int]) -> Bool {
        for i in 0..<max(a.count, b.count) {
            let x = i < a.count ? a[i] : 0
            let y = i < b.count ? b[i] : 0
            if x != y { return x > y }
        }
        return false
    }
}
