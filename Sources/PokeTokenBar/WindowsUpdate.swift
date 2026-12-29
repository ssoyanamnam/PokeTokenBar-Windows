#if os(Windows)
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking   // URLSession/URLRequest live here on Windows
#endif
import WinSDK
import CWebView2

/// Windows update check — the counterpart to the macOS `UpdateChecker`.
///
/// macOS installs via Homebrew, so its checker can run `brew upgrade`. Windows has no brew:
/// this detects a newer public GitHub release and, on "apply", downloads and runs the installer,
/// falling back to opening the release page in the browser if the download can't complete.
///
/// `normalize` accepts `v<semver>` / `win-<semver>` / bare `<semver>` tags interchangeably.
enum WindowsUpdate {
    /// Baked build version (Windows has no Info.plist bundle to read `CFBundleShortVersionString`).
    /// Compared against the latest release tag; bump it alongside each Windows release.
    static let currentVersion = "2.0.1"
    static let repo = "ssoya-nomnom/PokeTokenBar-Windows"

    /// `setup`/`sha256`: the installer asset and its checksum as GitHub reports them; nil when the release has none.
    struct Available: Sendable, Equatable { let version, url, notes: String; let setup, sha256: String? }

    /// A QA run (PTB_STATE_DIR) reads `release.json` from its own folder and never installs anything.
    static let qaDir = ProcessInfo.processInfo.environment["PTB_STATE_DIR"].flatMap { $0.isEmpty ? nil : URL(fileURLWithPath: $0) }

    /// Query the latest release; return it only when strictly newer than `currentVersion`.
    /// Returns nil when up to date, or on any network/parse failure.
    static func check() async -> Available? {
        guard let url = URL(string: "https://api.github.com/repos/\(repo)/releases/latest") else { return nil }
        var req = URLRequest(url: url, timeoutInterval: 15)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("PokeTokenBar-Windows", forHTTPHeaderField: "User-Agent")   // GitHub API requires a UA
        let data: Data
        if let qaDir {
            guard let d = try? Data(contentsOf: qaDir.appendingPathComponent("release.json")) else { return nil }
            data = d
        } else {
            guard let (d, resp) = try? await URLSession.shared.data(for: req),
                  (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            data = d
        }
        guard let upd = parse(data), isNewer(upd.version, than: currentVersion),
              UserDefaults.standard.string(forKey: "updateSnoozed") != dayKey(upd.version) else { return nil }
        return upd
    }

    /// "Later" and the notice both count per version and day: they come back tomorrow.
    static func dayKey(_ version: String, now: Date = Date()) -> String {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = WindowsObsidianExport.windowsLocalTimeZone()
        let c = cal.dateComponents([.year, .month, .day], from: now)
        return "\(version)|\(c.year ?? 0)-\(c.month ?? 0)-\(c.day ?? 0)"
    }

    /// GitHub's "latest release" response.
    static func parse(_ data: Data) -> Available? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let tag = json["tag_name"] as? String,
              let html = json["html_url"] as? String,
              // The URL is handed to ShellExecuteW → only allow https github.com (no scheme hijack).
              let htmlURL = URL(string: html), htmlURL.scheme == "https", htmlURL.host == "github.com"
        else { return nil }
        let version = normalize(tag)
        // It becomes part of a file name and a script: digits and dots only.
        guard !version.isEmpty, version.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == ".") }) else { return nil }
        let asset = (json["assets"] as? [[String: Any]])?.first {
            let n = $0["name"] as? String ?? ""
            return n.contains("Setup") && n.lowercased().hasSuffix(".exe")
        }
        let setup = (asset?["browser_download_url"] as? String).flatMap {
            $0.hasPrefix("https://github.com/\(repo)/releases/download/") ? $0 : nil
        }
        let sum = (asset?["digest"] as? String).flatMap { $0.hasPrefix("sha256:") ? String($0.dropFirst(7)).lowercased() : nil }
        return Available(version: version, url: html, notes: headline(json["body"] as? String ?? ""), setup: setup, sha256: sum)
    }

    /// The first line of the release notes that says something, without Markdown.
    static func headline(_ body: String) -> String {
        for raw in body.split(whereSeparator: \.isNewline) {
            var s = raw.trimmingCharacters(in: .whitespaces)
            if s.isEmpty || s.hasPrefix("#") || s.hasPrefix("---") || s.hasPrefix("![") { continue }
            for mark in ["- ", "* ", "+ ", "> "] where s.hasPrefix(mark) { s = String(s.dropFirst(2)) }
            s = s.replacingOccurrences(of: "**", with: "").replacingOccurrences(of: "`", with: "")
            return s.count > 120 ? s.prefix(119) + "…" : s
        }
        return ""
    }

    /// The installer, only if it arrives whole: its SHA-256 must match the one GitHub lists.
    static func download(_ upd: Available) async -> Data? {
        guard let setup = upd.setup, let want = upd.sha256, let url = URL(string: setup) else { return nil }
        var req = URLRequest(url: url, timeoutInterval: 60)
        req.setValue("PokeTokenBar-Windows", forHTTPHeaderField: "User-Agent")
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        guard sha256(data) == want else { AppLog.write("update: checksum mismatch"); return nil }
        return data
    }

    static func sha256(_ data: Data) -> String? {
        var out = [UInt8](repeating: 0, count: 32)
        let ok = data.withUnsafeBytes { ptb_sha256($0.baseAddress, Int32($0.count), &out) }
        return ok == 0 ? nil : out.map { String(format: "%02x", $0) }.joined()
    }

    /// Open the release page in the default browser (manual download — no brew on Windows).
    static func openReleasePage(_ urlString: String) {
        _ = urlString.withCString(encodedAs: UTF16.self) { p in
            ShellExecuteW(nil, nil, p, nil, nil, 1)   // SW_SHOWNORMAL
        }
    }

    /// `win-2.4.5` / `v2.4.5` / `2.4.5` → `2.4.5`.
    static func normalize(_ tag: String) -> String {
        var s = Substring(tag)
        if s.hasPrefix("win-") { s = s.dropFirst(4) }
        if s.hasPrefix("v") { s = s.dropFirst() }
        return String(s)
    }

    /// Numeric semver compare — is `a` strictly newer than `b`? ("2.4.10" > "2.4.9").
    static func isNewer(_ a: String, than b: String) -> Bool {
        let pa = a.split(separator: ".").map { Int($0) ?? 0 }
        let pb = b.split(separator: ".").map { Int($0) ?? 0 }
        for i in 0..<max(pa.count, pb.count) {
            let x = i < pa.count ? pa[i] : 0
            let y = i < pb.count ? pb[i] : 0
            if x != y { return x > y }
        }
        return false
    }
}
#endif
