#if os(Windows)
import Foundation
import WinSDK
import CWebView2

/// The popover as a WebView2 page (Sources/CWebView2/page). UI thread only.
///
/// The view is created on first open, kept hidden for a few minutes so reopening is instant, then torn
/// down to give its memory back. If WebView2 can't start, `usable` turns false for the session and the
/// classic GDI popup takes over.
enum WindowsWebPopup {
    nonisolated(unsafe) private(set) static var usable = !CommandLine.arguments.contains("--classic-popup")
    nonisolated(unsafe) private static var hwnd: HWND?
    nonisolated(unsafe) private static var web: OpaquePointer?
    nonisolated(unsafe) private static var pageReady = false
    nonisolated(unsafe) private static var shownAt = Date.distantPast
    nonisolated(unsafe) private static var hiddenAt = Date.distantPast
    nonisolated(unsafe) private static var pinned = false
    nonisolated(unsafe) private static var lastJSON = ""

    // CSS px. With a Pokédex shell the same 440-wide screen sits inside a case.
    private static var width: Int { shell == 0 ? 440 : 476 }
    private static var height: Int { shell == 0 ? 680 : 784 }

    /// Case around the popup: 0 plain, 1 red, 2 black.
    static var shell: Int {
        let v = UserDefaults.standard.object(forKey: "popupShell") as? Int ?? 1
        return (0...2).contains(v) ? v : 0
    }
    private static var ground: UInt32 { [0x14231d, 0xc12a30, 0x33363f][shell] }

    static func setShell(_ v: Int) {
        UserDefaults.standard.set(v, forKey: "popupShell")
        if isOpen { dpiAware { place() } }
    }

    /// The case outline in CSS px: raised lid on the left, stepped dot-art corners. Matches ins() in page/case.js (1 dot = 2 px).
    static func outline(_ w: Int, _ h: Int, lid: Int = 268) -> [(x: Int, y: Int)] {
        let c = [(8, 0), (8, 2), (4, 2), (4, 4), (2, 4), (2, 8), (0, 8)]
        return c.reversed().map { (x: $0.0, y: $0.1) }
            + [(0, 0), (0, 4), (4, 4), (4, 8), (8, 8), (8, 12), (12, 12), (12, 16)].map { (x: lid + $0.0, y: $0.1) }
            + c.map { (x: w - $0.0, y: $0.1 + 16) } + c.reversed().map { (x: w - $0.0, y: h - $0.1) } + c.map { (x: $0.0, y: h - $0.1) }
    }

    /// The primary screen's work area and DPI right now. A QA run can name another screen and a smaller
    /// height: PTB_QA_SCREEN="x,y[,css height]".
    static func screen() -> (work: RECT, dpi: Int) {
        let qa = WindowsUpdate.qaDir == nil ? [] : (ProcessInfo.processInfo.environment["PTB_QA_SCREEN"] ?? "").split(separator: ",").compactMap { Int32($0) }
        var wa = RECT()
        let dpi = qa.count >= 2 ? ptb_screen(qa[0], qa[1], &wa) : ptb_screen(0, 0, &wa)
        if qa.count == 3 { wa.top = max(wa.top, wa.bottom - qa[2] * dpi / 96) }
        return (wa, Int(dpi))
    }

    /// Size, position and cut the window for the current shell.
    private static func place() {
        guard let hwnd else { return }
        let (wa, dpi) = screen()
        let gap = Int32(8 * dpi / 96)
        let w = Int32(width * dpi / 96), h = min(Int32(height * dpi / 96), wa.bottom - wa.top - gap * 2)
        let x = pinned ? wa.left + 40 : wa.right - w - gap, y = pinned ? wa.top + 40 : wa.bottom - h - gap
        cut(hwnd, width, Int(h) * 96 / dpi, dpi: dpi)
        _ = SetWindowPos(hwnd, HWND(bitPattern: -1), x, y, w, h, UINT(SWP_SHOWWINDOW))
    }

    /// Give a window the case's outline, or plain rounded corners without a shell.
    static func cut(_ hwnd: HWND, _ width: Int, _ height: Int, dpi: Int, lid: Int = 268) {
        var region: HRGN?
        if shell != 0 {
            let pts = outline(width, height, lid: lid).map { POINT(x: LONG(($0.x * dpi + 48) / 96), y: LONG(($0.y * dpi + 48) / 96)) }
            region = pts.withUnsafeBufferPointer { CreatePolygonRgn($0.baseAddress, Int32($0.count), WINDING) }
        }
        _ = SetWindowRgn(hwnd, region, true)   // the window owns the region now
        var pref: Int32 = shell == 0 ? 2 : 1   // DWMWCP_ROUND : DWMWCP_DONOTROUND
        _ = DwmSetWindowAttribute(hwnd, DWORD(33), &pref, DWORD(MemoryLayout<Int32>.size))
    }

    /// The page in a new view inside `hwnd`. Every view shares one browser profile.
    static func makeView(_ hwnd: HWND, page: String, _ callback: @escaping ptb_web_callback) -> OpaquePointer? {
        ptb_web_set_background(ground)
        let data = dataDir.appendingPathComponent("webview").path.replacingOccurrences(of: "/", with: "\\")
        let sprites = SpriteStore.dir.path.replacingOccurrences(of: "/", with: "\\")
        return data.wide.withUnsafeBufferPointer { d in
            sprites.wide.withUnsafeBufferPointer { s in
                page.wide.withUnsafeBufferPointer { p in
                    ptb_web_create(UnsafeMutableRawPointer(hwnd), d.baseAddress, s.baseAddress, p.baseAddress, callback)
                }
            }
        }
    }
    private static let unloadTimer = UINT_PTR(10), startTimer = UINT_PTR(11), failTimer = UINT_PTR(12), crashTimer = UINT_PTR(13)
    private static let keepAliveMs = UINT(5 * 60 * 1000), startTimeoutMs = UINT(15_000)

    static var isOpen: Bool { hwnd.map { IsWindowVisible($0) } ?? false }
    static var wantsState: Bool { isOpen && pageReady }

    /// The rest of the app is DPI-unaware; this window must not be, or Windows would blur it.
    static func dpiAware<R>(_ body: () -> R) -> R {
        let old = SetThreadDpiAwarenessContext(DPI_AWARENESS_CONTEXT(bitPattern: -4))   // PER_MONITOR_AWARE_V2
        defer { if let old { _ = SetThreadDpiAwarenessContext(old) } }
        return body()
    }

    /// Returns true if this call opened the popup.
    /// Two processes can't share one WebView2 profile with different options, so a QA run keeps its own.
    static var dataDir: URL {
        ProcessInfo.processInfo.environment["PTB_STATE_DIR"].flatMap { $0.isEmpty ? nil : URL(fileURLWithPath: $0) }
            ?? SpriteStore.dir.deletingLastPathComponent()
    }

    static func toggle(pinned pin: Bool) -> Bool {
        if isOpen { hide(); return false }
        // Clicking the tray icon first deactivates (hides) the popup; that same click must not reopen it.
        if Date().timeIntervalSince(hiddenAt) < 0.25 { return false }
        pinned = pin
        return dpiAware { open() }
    }

    static func raise() -> Bool {
        guard isOpen, let hwnd else { return false }
        _ = SetForegroundWindow(hwnd); return true
    }

    private static func open() -> Bool {
        if hwnd == nil { createWindow() }
        guard let hwnd, let sink = WindowsTray.nid.hWnd else { fail(); return false }
        _ = KillTimer(sink, unloadTimer)
        place()
        shownAt = Date()
        WindowsTray.forceForeground(hwnd)
        if web == nil {
            pageReady = false
            web = makeView(hwnd, page: "/index.html") { event, text, code in
                WindowsWebPopup.onEvent(event, text.map { String(decodingCString: $0, as: UTF16.self) }, code)
            }
            guard web != nil else { fail(); return false }
            _ = SetTimer(sink, startTimer, startTimeoutMs, nil)
        } else {
            ptb_web_set_visible(web, 1)
            if pageReady { post("{\"home\":true}"); ptb_web_focus(web) }
        }
        return true
    }

    private static func hide() {
        guard let hwnd, isOpen else { return }
        _ = ShowWindow(hwnd, SW_HIDE)
        hiddenAt = Date()
        ptb_web_set_visible(web, 0)
        if let sink = WindowsTray.nid.hWnd { _ = SetTimer(sink, unloadTimer, keepAliveMs, nil) }
    }

    private static func unload() {
        let w = web; web = nil; pageReady = false; lastJSON = ""
        dpiAware { ptb_web_destroy(w) }
    }

    /// WebView2 is not available: close this window and let the classic popup take over.
    private static func fail() {
        usable = false
        AppLog.write("web popup unavailable — using the classic popup")
        if let hwnd { _ = ShowWindow(hwnd, SW_HIDE) }
        if let sink = WindowsTray.nid.hWnd { _ = SetTimer(sink, failTimer, 1, nil) }   // never destroy inside its own callback
    }

    /// Timers run on the tray's sink window. Returns true if the id was ours.
    static func handleTimer(_ id: WPARAM) -> Bool {
        let t = UINT_PTR(id)
        guard [unloadTimer, startTimer, failTimer, crashTimer].contains(t) else { return false }
        if let sink = WindowsTray.nid.hWnd { _ = KillTimer(sink, t) }
        switch t {
        case unloadTimer: if !isOpen { unload() }
        case startTimer: if !pageReady { fail() }
        case failTimer: unload(); WindowsTray.fallBackToClassicPopup()
        default: hide(); unload()   // renderer crashed — a fresh view is made on the next open
        }
        return true
    }

    private static func onEvent(_ event: Int32, _ text: String?, _ code: Int32) {
        switch event {
        case Int32(PTB_WEB_MESSAGE.rawValue):
            guard let data = text?.data(using: .utf8),
                  let m = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let action = (m["a"] as? NSNumber)?.intValue else { return }
            if action == 0 {
                pageReady = true; lastJSON = ""
                if let sink = WindowsTray.nid.hWnd { _ = KillTimer(sink, startTimer) }
                if isOpen { ptb_web_focus(web) }
            }
            WindowsTray.handleWebAction(action, value: (m["v"] as? NSNumber)?.intValue)
        case Int32(PTB_WEB_FAILED.rawValue):
            AppLog.write("web popup failed hr=0x\(String(UInt32(bitPattern: code), radix: 16))")
            fail()
        case Int32(PTB_WEB_CRASHED.rawValue):
            AppLog.write("web popup process crashed")
            if let sink = WindowsTray.nid.hWnd { _ = SetTimer(sink, crashTimer, 1, nil) }
        default: break
        }
    }

    static func push(_ state: WindowsWebState) {
        let json = state.json
        if json != lastJSON { lastJSON = json; post(json) }
    }

    private static func post(_ json: String) {
        json.wide.withUnsafeBufferPointer { ptb_web_post_json(web, $0.baseAddress) }
    }

    private static func createWindow() {
        let cls = "PokeTokenBarWebPopup".wide
        let inst = GetModuleHandleW(nil)
        cls.withUnsafeBufferPointer { p in
            var wc = WNDCLASSEXW()
            wc.cbSize = UINT(MemoryLayout<WNDCLASSEXW>.size)
            wc.lpfnWndProc = proc
            wc.hInstance = inst
            wc.hCursor = LoadCursorW(nil, UnsafePointer<WCHAR>(bitPattern: 32512))
            wc.lpszClassName = p.baseAddress
            _ = RegisterClassExW(&wc)
            hwnd = CreateWindowExW(DWORD(WS_EX_TOOLWINDOW) | DWORD(WS_EX_TOPMOST), p.baseAddress, p.baseAddress,
                                   DWORD(WS_POPUP) | DWORD(WS_CLIPCHILDREN), 0, 0, 100, 100, nil, nil, inst, nil)
        }
    }

    private static let proc: WNDPROC = { hWnd, uMsg, wParam, lParam in
        switch uMsg {
        case UINT(WM_ERASEBKGND):   // shown while the view starts
            let c = WindowsWebPopup.ground
            let brush = CreateSolidBrush(COLORREF((c & 0xFF) << 16 | (c & 0xFF00) | c >> 16))
            var r = RECT(); GetClientRect(hWnd, &r)
            FillRect(HDC(bitPattern: UInt(wParam)), &r, brush); DeleteObject(brush)
            return 1
        case UINT(WM_SIZE):
            ptb_web_resize(WindowsWebPopup.web, Int32(lParam & 0xFFFF), Int32((lParam >> 16) & 0xFFFF))
            return 0
        case UINT(WM_ACTIVATE):
            if (wParam & 0xFFFF) == WA_INACTIVE {
                // Same grace period as the classic popup: a spurious deactivate can follow the open.
                if !WindowsWebPopup.pinned, Date().timeIntervalSince(WindowsWebPopup.shownAt) >= 0.3 { WindowsWebPopup.hide() }
            } else if WindowsWebPopup.pageReady { ptb_web_focus(WindowsWebPopup.web) }
            return 0
        case UINT(WM_CLOSE):
            WindowsWebPopup.hide()
            return 0
        default:
            return DefWindowProcW(hWnd, uMsg, wParam, lParam)
        }
    }
}

private extension JSONEncoder {
    static var sorted: JSONEncoder { let e = JSONEncoder(); e.outputFormatting = .sortedKeys; return e }
}

/// Everything the popup page shows, already formatted. Labels live in the page (ko/en/ja).
struct WindowsWebState: Encodable {
    struct Evo: Encodable { var src: String, kind: String }
    struct Usage: Encodable { var today, cost, week, weekCost, month, monthCost: String }
    struct Provider: Encodable { var id: Int, name: String, tokens: String, cost: String, parts: [String]?, h5: Limit?, d7: Limit? }
    /// `left` is what remains, in percent; `reset` is epoch seconds (the page counts down itself).
    struct Limit: Encodable, Equatable { var left: Int, reset: Double? }
    struct Dex: Encodable { var name: String, rarity: String, shiny: Bool, date: String, src: String }
    struct Item: Encodable { var icon: String, emoji: Bool, name, desc, price, owned, button: String, enabled: Bool, action: Int }
    struct Wallet: Encodable { var label, amount, hint: String }
    struct Settings: Encodable {
        var interval: Int, autostart, tipTokens, tipCost, tipLimit, limitAlerts, events: Bool, warn, crit: Int, version: String
    }
    var lang: String, egg: Bool, name: String, stage: String, next: String, rarity: String?, shiny: Bool, progress: Double, sprite: String
    var evo: [Evo], usage: Usage, provs: [Provider]
    var dex: [Dex], dexLines: Int, dexTotal: Int?
    var wallet: Wallet, shop: [Item], bag: [Item], charm: Bool
    var shell = WindowsWebPopup.shell
    var settings: Settings, update: String?, notes: String, updating: Bool
    var json: String { (try? JSONEncoder.sorted.encode(self)).map { String(decoding: $0, as: UTF8.self) } ?? "{}" }

    /// The animated GIF when it's on disk, else the static PNG.
    private static func sprite(_ id: Int, _ shiny: Bool) -> String {
        SpriteStore.fileName(speciesID: id, animated: SpriteStore.isCached(speciesID: id, animated: true, shiny: shiny), shiny: shiny)
    }

    static func dateText(_ d: Date?, zone: TimeZone) -> String {
        guard let d else { return "" }
        var cal = Calendar(identifier: .gregorian); cal.timeZone = zone
        let c = cal.dateComponents([.year, .month, .day], from: d)
        return String(format: "%04d.%02d.%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func limit(used: Int?, reset: Date?) -> Limit? {
        used.map { Limit(left: max(0, min(100, 100 - $0)), reset: reset?.timeIntervalSince1970) }
    }

    static func iconFile(_ e: ShopCardEntry) -> String {
        if let icon = e.icon { return icon == "egg" ? "egg.png" : "item-\(icon).png" }
        let cps = e.emoji.unicodeScalars.filter { $0.value != 0xFE0F }.map { String($0.value, radix: 16) }
        return "noto-emoji_u\(cps.joined(separator: "_")).png"
    }

    init(disp d: CompanionDisplay, usage u: UsageSnapshot, update: String?, notes: String = "", updating: Bool,
         dexTotal: Int?, next: String, stageFallback: String) {
        let n = TokenFormatter.compact, c = TokenFormatter.cost
        lang = d.languageCode; egg = d.isEgg; // Until the species names load, displayName falls back to "Token Egg" even for a hatched Pokémon.
        name = !d.isEgg && d.lineNodes.isEmpty ? "…" : d.displayName; self.next = next
        let line = [d.stageText, d.natureText].filter { !$0.isEmpty }.joined(separator: ", ")
        stage = line.isEmpty ? stageFallback : line
        rarity = d.isEgg ? nil : d.rarityText; shiny = d.isShiny; progress = d.progress
        sprite = d.isEgg ? "egg.png" : d.speciesID.map { Self.sprite($0, d.isShiny) } ?? ""
        evo = d.isEgg ? [] : d.lineNodes.map { Evo(src: Self.sprite($0.id, d.isShiny), kind: $0.kind) }
        usage = Usage(today: n(u.todayTokens), cost: c(u.todayCost), week: n(u.weekTokens), weekCost: c(u.weekCost),
                      month: n(u.monthTokens), monthCost: c(u.monthCost))
        func other(_ id: Int, _ name: String, _ used: Bool, _ t: Int, _ cost: Double) -> Provider? {
            used ? Provider(id: id, name: name, tokens: n(t), cost: c(cost), parts: nil, h5: nil, d7: nil) : nil
        }
        provs = [u.claudeUsed ? Provider(id: 0, name: "Claude Code", tokens: n(u.claudeToday), cost: c(u.claudeCost),
                                         parts: [n(u.claudeIn), n(u.claudeOut), n(u.claudeCacheW), n(u.claudeCacheR)],
                                         h5: Self.limit(used: u.claude5h, reset: u.claude5hReset),
                                         d7: Self.limit(used: u.claude7d, reset: u.claude7dReset)) : nil,
                 other(1, "Codex", u.codexUsed, u.codexToday, u.codexCost),
                 other(2, "Gemini", u.geminiUsed, u.geminiToday, u.geminiCost),
                 other(3, "OpenCode", u.opencodeUsed, u.opencodeToday, u.opencodeCost),
                 other(4, "Hermes", u.hermesUsed, u.hermesToday, u.hermesCost)].compactMap { $0 }
        let zone = WindowsObsidianExport.windowsLocalTimeZone()
        dex = d.dex.map { Dex(name: $0.name, rarity: $0.rarity, shiny: $0.isShiny,
                              date: Self.dateText($0.caughtAt, zone: zone), src: Self.sprite($0.speciesID, $0.isShiny)) }
        dexLines = Set(d.dex.map(\.baseID)).count; self.dexTotal = dexTotal
        wallet = Wallet(label: d.spendableLabel, amount: n(d.wallet), hint: d.shopHint)
        func item(_ e: ShopCardEntry) -> Item {
            Item(icon: Self.iconFile(e), emoji: e.icon == nil, name: e.name, desc: e.desc, price: e.priceText,
                 owned: e.ownedText, button: e.button, enabled: e.enabled, action: e.action)
        }
        shop = d.shopEntries.map(item); bag = d.bagEntries.map(item); charm = d.ownsCharm
        let s = UserDefaults.standard
        func flag(_ k: String, _ def: Bool) -> Bool { s.object(forKey: k) as? Bool ?? def }
        settings = Settings(interval: s.object(forKey: "refreshIntervalSec") as? Int ?? 120,
                            autostart: WindowsAutostart.isEnabled(),
                            tipTokens: flag("tipShowTokens", true), tipCost: flag("tipShowCost", false), tipLimit: flag("tipShowLimit", true),
                            limitAlerts: flag("limitAlertsEnabled", true), events: flag("companionNotifications", true),
                            warn: s.object(forKey: "warnThreshold") as? Int ?? 80, crit: s.object(forKey: "critThreshold") as? Int ?? 95,
                            version: WindowsUpdate.currentVersion)
        self.update = update; self.notes = notes; self.updating = updating
    }
}
#endif
