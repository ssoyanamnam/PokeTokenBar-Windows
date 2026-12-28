#if os(Windows)
import Foundation
import WinSDK
import CWebView2

/// "A new version is out": a small Pokédex in the corner, drawn by the popup's own page (#notice).
///
/// It never takes the keyboard focus, closes by itself (the page counts, and waits while hovered), and
/// its web view lives only while it is on screen. If the view can't start, `onFail` shows a system toast.
/// UI thread only.
enum WindowsNotice {
    nonisolated(unsafe) private static var hwnd: HWND?
    nonisolated(unsafe) private static var web: OpaquePointer?
    nonisolated(unsafe) private static var pageReady = false
    nonisolated(unsafe) private static var updating = false
    nonisolated(unsafe) private static var onFail: (() -> Void)?

    static let lid = 200   // where the raised lid ends, CSS px
    private static let width = 380
    private static var height: Int { WindowsWebPopup.shell == 0 ? 202 : 296 }
    private static let startTimer = UINT_PTR(14), closeTimer = UINT_PTR(15)

    static var wantsState: Bool { web != nil && pageReady }

    /// Windows says no while presenting, in a full-screen app, or in quiet time.
    static var allowed: Bool {
        var s = QUERY_USER_NOTIFICATION_STATE(0)
        return SHQueryUserNotificationState(&s) < 0 || s == QUNS_ACCEPTS_NOTIFICATIONS
    }

    static func show(onFail fail: @escaping () -> Void) {
        guard web == nil, let sink = WindowsTray.nid.hWnd else { return }
        onFail = fail
        WindowsWebPopup.dpiAware {
            if hwnd == nil { createWindow() }
            guard let hwnd else { return }
            // Off screen until the page has painted, so it appears complete.
            place(x: -32000, y: -32000)
            pageReady = false; updating = false
            web = WindowsWebPopup.makeView(hwnd, page: "/index.html#notice") { event, text, _ in
                WindowsNotice.onEvent(event, text.map { String(decodingCString: $0, as: UTF16.self) })
            }
        }
        if web == nil { failed() } else { _ = SetTimer(sink, startTimer, 15_000, nil) }
    }

    static func close() {
        guard web != nil else { return }
        if let hwnd { _ = ShowWindow(hwnd, SW_HIDE) }
        if let sink = WindowsTray.nid.hWnd { _ = SetTimer(sink, closeTimer, 1, nil) }   // never destroy inside its own callback
    }

    static func push(_ s: WindowsWebState) {
        if updating && !s.updating { close(); return }   // the download failed and the release page was opened instead
        updating = s.updating
        s.json.wide.withUnsafeBufferPointer { ptb_web_post_json(web, $0.baseAddress) }
    }

    static func handleTimer(_ id: WPARAM) -> Bool {
        let t = UINT_PTR(id)
        guard t == startTimer || t == closeTimer else { return false }
        if let sink = WindowsTray.nid.hWnd { _ = KillTimer(sink, t) }
        if t == startTimer { failed() } else {
            if let sink = WindowsTray.nid.hWnd { _ = KillTimer(sink, startTimer) }
            let w = web; web = nil; pageReady = false
            WindowsWebPopup.dpiAware { ptb_web_destroy(w) }
        }
        return true
    }

    private static func failed() {
        close()
        let f = onFail; onFail = nil; f?()
    }

    private static func onEvent(_ event: Int32, _ text: String?) {
        if event == Int32(PTB_WEB_FAILED.rawValue) || event == Int32(PTB_WEB_CRASHED.rawValue) { failed(); return }
        guard event == Int32(PTB_WEB_MESSAGE.rawValue), let data = text?.data(using: .utf8),
              let m = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        switch (m["a"] as? NSNumber)?.intValue {
        case 0: pageReady = true; WindowsTray.handleWebAction(0, value: nil)
        case 30: WindowsTray.handleWebAction(30, value: nil)
        case 31: WindowsTray.handleWebAction(31, value: nil); close()
        case 32: if !updating { close() }
        case 33:   // painted
            if let sink = WindowsTray.nid.hWnd { _ = KillTimer(sink, startTimer) }
            onFail = nil
            WindowsWebPopup.dpiAware {
                let (wa, dpi) = WindowsWebPopup.screen()
                place(x: wa.right - Int32((width + 12) * dpi / 96), y: wa.bottom - Int32((height + 12) * dpi / 96))
            }
        default: break
        }
    }

    private static func place(x: Int32, y: Int32) {
        guard let hwnd else { return }
        let dpi = WindowsWebPopup.screen().dpi
        WindowsWebPopup.cut(hwnd, width, height, dpi: dpi, lid: lid)
        _ = SetWindowPos(hwnd, HWND(bitPattern: -1), x, y, Int32(width * dpi / 96), Int32(height * dpi / 96),
                         UINT(SWP_SHOWWINDOW | SWP_NOACTIVATE))
    }

    private static func createWindow() {
        let cls = "PokeTokenBarNotice".wide
        let inst = GetModuleHandleW(nil)
        cls.withUnsafeBufferPointer { p in
            var wc = WNDCLASSEXW()
            wc.cbSize = UINT(MemoryLayout<WNDCLASSEXW>.size)
            wc.lpfnWndProc = proc
            wc.hInstance = inst
            wc.hCursor = LoadCursorW(nil, UnsafePointer<WCHAR>(bitPattern: 32512))
            wc.lpszClassName = p.baseAddress
            _ = RegisterClassExW(&wc)
            hwnd = CreateWindowExW(DWORD(WS_EX_TOOLWINDOW) | DWORD(WS_EX_TOPMOST) | DWORD(WS_EX_NOACTIVATE), p.baseAddress, p.baseAddress,
                                   DWORD(WS_POPUP) | DWORD(WS_CLIPCHILDREN), 0, 0, 100, 100, nil, nil, inst, nil)
        }
    }

    private static let proc: WNDPROC = { hWnd, uMsg, wParam, lParam in
        switch uMsg {
        case UINT(WM_SIZE):
            ptb_web_resize(WindowsNotice.web, Int32(lParam & 0xFFFF), Int32((lParam >> 16) & 0xFFFF))
            return 0
        case UINT(WM_MOUSEACTIVATE): return 3   // MA_NOACTIVATE
        case UINT(WM_CLOSE): WindowsNotice.close(); return 0
        default: return DefWindowProcW(hWnd, uMsg, wParam, lParam)
        }
    }
}
#endif
