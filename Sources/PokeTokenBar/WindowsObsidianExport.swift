#if os(Windows)
import Foundation
import WinSDK
import CWebView2

/// Optional: mirror the current companion/usage report into an Obsidian vault note.
///
/// Opt-in only, via a plain text file — never a hardcoded path, since this fork's repo is public
/// and a hardcoded personal vault path would (a) leak it in source control and (b) do nothing
/// useful for anyone else who builds this. Point `%LOCALAPPDATA%\PokeTokenBar\obsidian-vault.txt`
/// at your vault folder (one line, the absolute path) to turn this on; leave it absent/empty and
/// nothing changes.
///
/// The note is a raw HTML block in the popup's look; Obsidian renders inline-styled HTML directly.
enum WindowsObsidianExport {
    private static let configURL: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser
        return base.appendingPathComponent("PokeTokenBar/obsidian-vault.txt")
    }()

    /// The configured vault folder, if the user opted in and the path still exists.
    private static var vaultFolder: URL? {
        guard let text = try? String(contentsOf: configURL, encoding: .utf8) else { return nil }
        let path = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !path.isEmpty else { return nil }
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue else { return nil }
        return URL(fileURLWithPath: path)
    }

    /// swift-corelibs-foundation on Windows doesn't resolve `TimeZone.current`/`.autoupdatingCurrent`
    /// from the system settings (observed: always reports UTC), so read the offset straight from the
    /// Win32 API instead of trusting Foundation's timezone detection.
    static func windowsLocalTimeZone() -> TimeZone {
        var tzi = TIME_ZONE_INFORMATION()
        let bias: Int32
        switch GetTimeZoneInformation(&tzi) {
        case DWORD(TIME_ZONE_ID_DAYLIGHT):
            bias = tzi.Bias + tzi.DaylightBias
        default:
            bias = tzi.Bias + tzi.StandardBias
        }
        return TimeZone(secondsFromGMT: Int(-bias) * 60) ?? .current
    }

    /// Write (or silently skip, if not configured) `PokeTokenBar.md`: the popup's Home tab as one
    /// self-contained HTML card (images inlined), sized for a narrow side pane. Obsidian picks the
    /// change up by itself. Best-effort: a write failure is ignored. Other tools should read
    /// `status.json` (WindowsStatusFile) instead of parsing this markup.
    static func write(_ s: WindowsWebState, spriteData: Data?) {
        let env = ProcessInfo.processInfo.environment["PTB_STATE_DIR"]   // QA must not touch the real note
        guard let folder = env.map({ URL(fileURLWithPath: $0) }) ?? vaultFolder else { return }
        try? card(s, spriteData: spriteData,
                  nextData: s.evo.first { $0.kind == "future" }.flatMap { try? Data(contentsOf: SpriteStore.dir.appendingPathComponent($0.src)) }
                      ?? (s.evo.isEmpty || s.evo.contains { $0.kind == "future" } ? nil : dexIcon),
                  now: Date(), zone: windowsLocalTimeZone())
            .write(to: folder.appendingPathComponent("PokeTokenBar.md"), atomically: true, encoding: .utf8)
    }

    /// Pixel size from a GIF or PNG header.
    static func imageSize(_ d: Data) -> (w: Int, h: Int)? {
        let b = [UInt8](d.prefix(24))
        guard b.count == 24 else { return nil }
        if b[0] == 0x47 { return (Int(b[6]) | Int(b[7]) << 8, Int(b[8]) | Int(b[9]) << 8) }
        if b[0] == 0x89 { return (Int(b[18]) << 8 | Int(b[19]), Int(b[22]) << 8 | Int(b[23])) }
        return nil
    }

    /// Goal of the last form's bar: a closed Pokédex, 24×26.
    static let dexIcon = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAABgAAAAaCAYAAACtv5zzAAAA+ElEQVR42mNgoDFghDHURCT+E6vp1psXjMSqZYEZvkhGgmhXxTEw/CfWEhZkjsaBXVgV3XBwwxCD+ZiQRSzoAp/YRBmCpp2H8/ekyGBogvk27skLnEELsxjDAmTDCQFswXruzRcGBgYGhgkiEv9vvXnByESsYRp9PAwMDAwMyxZ5kJSKmGidTDGCCFuYMzAwMNwogng9Km4H+RZgSy1U80Hckxe0DSJSMho+AE9FP74MUCTjy9G4AL64Y8ElYeLgR5ThZw5sIt0HMOBV1YbC39ZWRXIQDUwcUOJiuvtg4IKIUOqgyAJqlkn0CyJYGTLkIpmsdhEpbScAJEFL6xRuObAAAAAASUVORK5CYII=")

    private static func esc(_ t: String) -> String {
        t.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
    }

    /// "17:20" today, "수 23:00" later: the note is static, so a countdown would go stale.
    static func resetText(_ epoch: Double?, now: Date, zone: TimeZone, lang: String) -> String {
        guard let epoch, epoch > now.timeIntervalSince1970 else { return "" }
        var cal = Calendar(identifier: .gregorian); cal.timeZone = zone
        let d = Date(timeIntervalSince1970: (epoch / 60).rounded() * 60)
        let c = cal.dateComponents([.weekday, .hour, .minute], from: d)
        var t = String(format: "%02d:%02d", c.hour ?? 0, c.minute ?? 0)
        if !cal.isDate(d, inSameDayAs: now) {
            let names = lang == "ko" ? ["일", "월", "화", "수", "목", "금", "토"]
                : lang == "ja" ? ["日", "月", "火", "水", "木", "金", "土"] : ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
            t = names[(c.weekday ?? 1) - 1] + " " + t
        }
        return WindowsTray.tr(lang, "\(t) 초기화", "Resets \(t)", "\(t) リセット")
    }

    /// The meadow follows the office day: 0 day, 1 afternoon, 2 dusk (the last hour of work), 3 night.
    /// Work ends at 18:00, on Wednesday and Friday at 17:00. Same table in page/index.html and the herdr card.
    static func sceneLook(_ now: Date, _ zone: TimeZone) -> Int {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = zone
        let c = cal.dateComponents([.weekday, .hour], from: now)
        let h = c.hour ?? 12, end = c.weekday == 4 || c.weekday == 6 ? 17 : 18
        return h < 6 || h >= end ? 3 : h >= end - 1 ? 2 : h >= end - 3 ? 1 : 0
    }

    static func card(_ s: WindowsWebState, spriteData: Data?, nextData: Data? = nil, now: Date, zone: TimeZone) -> String {
        func t(_ ko: String, _ en: String, _ ja: String) -> String { WindowsTray.tr(s.lang, ko, en, ja) }
        func bar(_ pct: Int, _ color: String, _ track: String = "#0b1511") -> String {
            "<div style=\"height:10px;background:\(track);padding:2px;box-sizing:border-box;\"><div style=\"height:6px;width:\(max(0, min(100, pct)))%;background:\(color);\"></div></div>"
        }
        func row(_ l: String, _ r: String, _ style: String = "") -> String {
            "<div style=\"display:flex;justify-content:space-between;align-items:baseline;gap:8px;\(style)\"><span>\(l)</span><span style=\"white-space:nowrap;\">\(r)</span></div>"
        }
        let look = sceneLook(now, zone)
        var size: Int32 = 0
        let scenePtr = ptb_web_scene_png(Int32(look), &size)
        let scene = scenePtr.map { Data(bytes: $0, count: Int(size)).base64EncodedString() } ?? ""
        var sprite = ""
        if let d = spriteData, let px = imageSize(d) {
            // Whole or 4/3 steps stay crisp at 100/150% scaling. The egg PNG has 32px of air around it.
            let k = s.egg || px.h * 2 <= 96 ? 2.0 : px.h * 4 / 3 <= 96 ? 4.0 / 3 : 1.0
            let w = Double(px.w) * k, h = Double(px.h) * k
            let mime = d.first == 0x47 ? "gif" : "png"
            sprite = "<img src=\"data:image/\(mime);base64,\(d.base64EncodedString())\" style=\"position:absolute;left:\(Int(104 - w / 2))px;bottom:\(s.egg ? -34 : 30)px;width:\(Int(w))px;height:\(Int(h))px;max-width:none;margin:0;border:0;border-radius:0;background:none;image-rendering:pixelated;\">"
        }
        let rarity = ["legendary": (t("전설", "Legendary", "伝説"), "#f4c552"), "rare": (t("희귀", "Rare", "レア"), "#74b9f2"),
                      "uncommon": (t("고급", "Uncommon", "アンコモン"), "#84d48b"), "common": (t("일반", "Common", "ノーマル"), "#c4bfae")][s.rarity ?? ""]
        let mute = "color:#a5bbab;", small = "font-size:12px;line-height:18px;"

        func limit(_ name: String, _ l: WindowsWebState.Limit?) -> String {
            let c = l.map { $0.left <= 10 ? "#ff8272" : $0.left <= 30 ? "#f4c552" : "#6fd07a" } ?? "#a5bbab"
            let value = l.map { "<span style=\"font-size:22px;font-weight:750;\">\($0.left)%</span> <span style=\"font-size:12px;font-weight:650;\">\(t("남음", "left", "残り"))</span>" } ?? "<span style=\"font-size:22px;\">–</span>"
            let note = l.map { resetText($0.reset, now: now, zone: zone, lang: s.lang) } ?? t("아직 못 불러왔어요", "Not loaded yet", "まだ取得できていません")
            return "<div style=\"flex:1 1 0;min-width:0;background:#1e332a;padding:10px;box-sizing:border-box;\"><div style=\"font-size:13px;line-height:18px;\">\(name)</div><div style=\"color:\(c);line-height:30px;white-space:nowrap;\">\(value)</div>\(bar(l?.left ?? 0, c))<div style=\"\(small)\(mute)margin-top:5px;min-height:18px;\">\(note)</div></div>"
        }

        var h = "<div style=\"background:#14231d;color:#f3f4e2;max-width:440px;overflow:hidden;font-family:Pretendard,'Segoe UI','Malgun Gothic',sans-serif;font-variant-numeric:tabular-nums;\">"
        h += "<div style=\"position:relative;height:132px;overflow:hidden;image-rendering:pixelated;background:\(["#7fc664", "#b6c458", "#9c924d", "#296054"][look]) url(data:image/png;base64,\(scene)) left bottom/440px 240px repeat-x;\">\(sprite)</div>"
        h += "<div style=\"background:#f6f3dc;color:#26352d;padding:10px 14px 12px;\">"
        h += row("<span style=\"font-size:18px;font-weight:750;\">\(s.shiny ? "★ " : "")\(esc(s.name))</span>", rarity.map { "<span style=\"\(small)font-weight:650;background:#26352d;color:\($0.1);padding:1px 8px;\">\($0.0)</span>" } ?? "")
        // The bar's goal: the next form's silhouette, standing on its right end.
        var next = ""
        if let d = nextData, let px = imageSize(d) {
            let final = d == dexIcon
            let k = final ? 4.0 / 3 : min(1, 56 / Double(px.w), 40 / Double(px.h)), more = s.evo.filter { $0.kind == "future" }.count - 1
            next = "<img src=\"data:image/\(d.first == 0x47 ? "gif" : "png");base64,\(d.base64EncodedString())\" style=\"display:inline-block;width:\(Int(Double(px.w) * k))px;height:\(Int(Double(px.h) * k))px;max-width:none;margin:0;border:0;border-radius:0;background:none;\(final ? "" : "filter:brightness(0);opacity:.42;")image-rendering:pixelated;\">" + (more > 0 ? " +\(more)" : "")
        }
        h += "<div style=\"display:flex;justify-content:space-between;align-items:flex-end;gap:8px;\(small)color:#4c5f54;margin-top:2px;\"><div style=\"padding-bottom:6px;\"><div>\(esc(s.stage))</div><div>\(esc(s.next))</div></div><div style=\"display:flex;align-items:flex-end;gap:4px;padding-bottom:9px;\">\(next)</div></div>" + bar(Int(s.progress * 100), "#3f9be0", "#26352d") + "</div>"
        h += "<div style=\"padding:12px 14px;\"><div style=\"\(small)\(mute)\">\(t("오늘 토큰", "Today's tokens", "今日のトークン"))</div>"
        h += row("<span style=\"font-size:30px;line-height:36px;font-weight:750;\">\(s.usage.today)</span>", "<span style=\"font-weight:650;\">\(s.usage.cost)</span>")
        if let c = s.provs.first(where: { $0.parts != nil }) {
            h += "<div style=\"display:flex;gap:6px;margin-top:10px;\">\(limit(t("5시간 한도", "5-hour limit", "5時間の上限"), c.h5))\(limit(t("주간 한도", "Weekly limit", "週間の上限"), c.d7))</div>"
        }
        h += "<div style=\"border-top:2px solid #365244;margin-top:12px;padding-top:8px;\(small)\(mute)\">"
        h += row(t("이번 주", "Week", "今週"), "\(s.usage.week) \(s.usage.weekCost)") + row(t("이번 달", "Month", "今月"), "\(s.usage.month) \(s.usage.monthCost)")
        for p in s.provs {
            h += row(p.name, "\(p.tokens) \(p.cost)", "margin-top:6px;")
            if let x = p.parts { h += row("\(t("입력", "in", "入力")) \(x[0]), \(t("출력", "out", "出力")) \(x[1])", "cache w \(x[2]), r \(x[3])", "font-size:11px;flex-wrap:wrap;gap:0 8px;") }
        }
        var cal = Calendar(identifier: .gregorian); cal.timeZone = zone
        let c = cal.dateComponents([.month, .day, .hour, .minute], from: now)
        let stamp = String(format: "%02d.%02d %02d:%02d", c.month ?? 0, c.day ?? 0, c.hour ?? 0, c.minute ?? 0)
        return h + "<div style=\"text-align:right;font-size:11px;margin-top:8px;\">\(t("\(stamp) 기준", "As of \(stamp)", "\(stamp) 時点"))</div></div></div></div>\n"
    }
}

/// `%LOCALAPPDATA%\\PokeTokenBar\\status.json`: the stable, documented surface for integrations (the
/// herdr card reads it). Additive changes only; bump `version` if a field changes meaning.
struct WindowsStatusFile: Encodable {
    var version = 1
    var updated: Double, spriteDir: String
    var lang: String, name: String, stage: String, next: String, rarity: String?
    var egg: Bool, shiny: Bool, progress: Double, sprite: String
    var evo: [WindowsWebState.Evo], usage: WindowsWebState.Usage, providers: [WindowsWebState.Provider]

    init(_ s: WindowsWebState, now: Date) {
        updated = now.timeIntervalSince1970.rounded(); spriteDir = SpriteStore.dir.path
        lang = s.lang; name = s.name; stage = s.stage; next = s.next; rarity = s.rarity
        egg = s.egg; shiny = s.shiny; progress = s.progress; sprite = s.sprite
        evo = s.evo; usage = s.usage; providers = s.provs
    }
    static func write(_ s: WindowsWebState) {
        let f = WindowsWebPopup.dataDir.appendingPathComponent("status.json")
        try? JSONEncoder().encode(WindowsStatusFile(s, now: Date())).write(to: f, options: .atomic)
    }
}
#endif
