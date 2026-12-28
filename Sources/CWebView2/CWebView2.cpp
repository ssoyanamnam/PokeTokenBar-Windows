#if defined(_WIN32)
#include <windows.h>
#include <shlwapi.h>
#include <bcrypt.h>
#pragma comment(lib, "bcrypt")
#include <shellscalingapi.h>
#pragma comment(lib, "shcore")
#include <string>
#include <wrl.h>
#include "vendor/WebView2.h"
#include "CWebView2.h"
using namespace Microsoft::WRL;

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wc23-extensions"
static const unsigned char kIndex[] = {
#embed "page/index.html"
};
static const unsigned char kCase[] = {
#embed "page/case.js"
};
static const unsigned char kScene[] = {
#embed "page/scene.png"
};
static const unsigned char kSceneAfternoon[] = {
#embed "page/scene-afternoon.png"
};
static const unsigned char kSceneDusk[] = {
#embed "page/scene-dusk.png"
};
static const unsigned char kSceneNight[] = {
#embed "page/scene-night.png"
};
static const unsigned char kTitle[] = {
#embed "page/title.woff2"
};
static const unsigned char kBody[] = {
#embed "page/body.woff2"
};
#pragma clang diagnostic pop
struct Asset { const wchar_t *path; const unsigned char *data; UINT size; const wchar_t *type; };
static const Asset kAssets[] = {
    {L"/index.html", kIndex, sizeof kIndex, L"Content-Type: text/html; charset=utf-8"},
    {L"/case.js", kCase, sizeof kCase, L"Content-Type: text/javascript; charset=utf-8"},
    {L"/scene.png", kScene, sizeof kScene, L"Content-Type: image/png"},
    {L"/scene-afternoon.png", kSceneAfternoon, sizeof kSceneAfternoon, L"Content-Type: image/png"},
    {L"/scene-dusk.png", kSceneDusk, sizeof kSceneDusk, L"Content-Type: image/png"},
    {L"/scene-night.png", kSceneNight, sizeof kSceneNight, L"Content-Type: image/png"},
    {L"/title.woff2", kTitle, sizeof kTitle, L"Content-Type: font/woff2"},
    {L"/body.woff2", kBody, sizeof kBody, L"Content-Type: font/woff2"},
};
extern "C" const unsigned char *ptb_web_scene_png(int look, int *size) {
    switch (look) {
    case 1: *size = sizeof kSceneAfternoon; return kSceneAfternoon;
    case 2: *size = sizeof kSceneDusk; return kSceneDusk;
    case 3: *size = sizeof kSceneNight; return kSceneNight;
    default: *size = sizeof kScene; return kScene;
    }
}
static COREWEBVIEW2_COLOR gBackground = {255, 0x14, 0x23, 0x1d};
extern "C" void ptb_web_set_background(unsigned rgb) { gBackground = {255, (BYTE)(rgb >> 16), (BYTE)(rgb >> 8), (BYTE)rgb}; }
static const std::wstring kOrigin = L"https://popup.example";

struct ptb_web {
    HWND hwnd = nullptr;
    ptb_web_callback cb = nullptr;
    std::wstring spriteDir, page;
    ComPtr<ICoreWebView2Environment> env;
    ComPtr<ICoreWebView2Controller> controller;
    ComPtr<ICoreWebView2> view;
    bool closed = false;   // destroyed while creation was still in flight
    ULONG pending = 0;     // async creation steps that still hold `this`
};
static LPCWSTR W(const unsigned short *s) { return reinterpret_cast<LPCWSTR>(s); }
static void releaseIfDone(ptb_web *w) { if (w->closed && w->pending == 0) delete w; }

static HRESULT onController(ptb_web *w, HRESULT hr, ICoreWebView2Controller *c) {
    w->pending--;
    if (w->closed) { if (c) c->Close(); releaseIfDone(w); return S_OK; }
    if (FAILED(hr) || !c) { w->cb(PTB_WEB_FAILED, nullptr, hr); return S_OK; }
    w->controller = c;
    c->get_CoreWebView2(&w->view);
    ComPtr<ICoreWebView2Settings> st;
    if (SUCCEEDED(w->view->get_Settings(&st))) {
        st->put_AreDefaultContextMenusEnabled(FALSE);
        st->put_AreDevToolsEnabled(FALSE);
        st->put_IsStatusBarEnabled(FALSE);
        st->put_IsZoomControlEnabled(FALSE);
    }
    EventRegistrationToken t;
    w->view->add_WebMessageReceived(Callback<ICoreWebView2WebMessageReceivedEventHandler>(
        [w](ICoreWebView2 *, ICoreWebView2WebMessageReceivedEventArgs *a) -> HRESULT {
            LPWSTR j = nullptr;
            if (SUCCEEDED(a->get_WebMessageAsJson(&j)) && j) {
                w->cb(PTB_WEB_MESSAGE, reinterpret_cast<unsigned short *>(j), 0);
                CoTaskMemFree(j);
            }
            return S_OK;
        }).Get(), &t);
    w->view->add_NavigationCompleted(Callback<ICoreWebView2NavigationCompletedEventHandler>(
        [w](ICoreWebView2 *, ICoreWebView2NavigationCompletedEventArgs *a) -> HRESULT {
            BOOL ok = FALSE; a->get_IsSuccess(&ok);
            w->cb(ok ? PTB_WEB_LOADED : PTB_WEB_FAILED, nullptr, ok ? 0 : E_FAIL);
            return S_OK;
        }).Get(), &t);
    // Only our own page may ever be shown here.
    w->view->add_NavigationStarting(Callback<ICoreWebView2NavigationStartingEventHandler>(
        [](ICoreWebView2 *, ICoreWebView2NavigationStartingEventArgs *a) -> HRESULT {
            LPWSTR u = nullptr;
            if (SUCCEEDED(a->get_Uri(&u)) && u) {
                if (std::wstring(u).rfind(kOrigin + L"/", 0) != 0) a->put_Cancel(TRUE);
                CoTaskMemFree(u);
            }
            return S_OK;
        }).Get(), &t);
    w->view->add_NewWindowRequested(Callback<ICoreWebView2NewWindowRequestedEventHandler>(
        [](ICoreWebView2 *, ICoreWebView2NewWindowRequestedEventArgs *a) { return a->put_Handled(TRUE); }).Get(), &t);
    w->view->add_ProcessFailed(Callback<ICoreWebView2ProcessFailedEventHandler>(
        [w](ICoreWebView2 *, ICoreWebView2ProcessFailedEventArgs *a) -> HRESULT {
            COREWEBVIEW2_PROCESS_FAILED_KIND k;
            if (SUCCEEDED(a->get_ProcessFailedKind(&k)) &&
                (k == COREWEBVIEW2_PROCESS_FAILED_KIND_BROWSER_PROCESS_EXITED ||
                 k == COREWEBVIEW2_PROCESS_FAILED_KIND_RENDER_PROCESS_EXITED))
                w->cb(PTB_WEB_CRASHED, nullptr, 0);
            return S_OK;
        }).Get(), &t);
    w->view->AddWebResourceRequestedFilter((kOrigin + L"/*").c_str(), COREWEBVIEW2_WEB_RESOURCE_CONTEXT_ALL);
    w->view->add_WebResourceRequested(Callback<ICoreWebView2WebResourceRequestedEventHandler>(
        [w](ICoreWebView2 *, ICoreWebView2WebResourceRequestedEventArgs *a) -> HRESULT {
            ComPtr<ICoreWebView2WebResourceRequest> rq; LPWSTR u = nullptr;
            if (FAILED(a->get_Request(&rq)) || FAILED(rq->get_Uri(&u)) || !u) return S_OK;
            std::wstring path = std::wstring(u).substr(kOrigin.size()); CoTaskMemFree(u);
            path = path.substr(0, path.find_first_of(L"?#"));
            ComPtr<ICoreWebView2WebResourceResponse> rs;
            for (auto &x : kAssets) if (path == x.path) {
                ComPtr<IStream> st; st.Attach(SHCreateMemStream(x.data, x.size));
                w->env->CreateWebResourceResponse(st.Get(), 200, L"OK", x.type, &rs);
            }
            if (!rs) w->env->CreateWebResourceResponse(nullptr, 404, L"Not Found", L"", &rs);
            return a->put_Response(rs.Get());
        }).Get(), &t);
    ComPtr<ICoreWebView2_3> v3;
    if (SUCCEEDED(w->view.As(&v3)))
        v3->SetVirtualHostNameToFolderMapping(L"sprites.example", w->spriteDir.c_str(),
                                              COREWEBVIEW2_HOST_RESOURCE_ACCESS_KIND_DENY_CORS);
    ComPtr<ICoreWebView2Controller2> c2;   // no white flash before the first paint
    if (SUCCEEDED(w->controller.As(&c2))) c2->put_DefaultBackgroundColor(gBackground);
    RECT rc; GetClientRect(w->hwnd, &rc);
    c->put_Bounds(rc);
    c->put_IsVisible(TRUE);
    w->cb(PTB_WEB_READY, nullptr, 0);
    if (!w->closed && w->view) w->view->Navigate((kOrigin + w->page).c_str());
    return S_OK;
}

extern "C" ptb_web *ptb_web_create(void *hwnd, const unsigned short *dir,
                                   const unsigned short *spriteDir, const unsigned short *page, ptb_web_callback cb) {
    CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);
    auto *w = new ptb_web;
    w->hwnd = static_cast<HWND>(hwnd); w->cb = cb; w->pending = 1;
    w->spriteDir = W(spriteDir); w->page = W(page);
    HRESULT hr = CreateCoreWebView2EnvironmentWithOptions(nullptr, W(dir), nullptr,
        Callback<ICoreWebView2CreateCoreWebView2EnvironmentCompletedHandler>(
            [w](HRESULT hr, ICoreWebView2Environment *env) -> HRESULT {
                if (w->closed) { w->pending--; releaseIfDone(w); return S_OK; }
                w->env = env;
                if (SUCCEEDED(hr) && env)
                    hr = env->CreateCoreWebView2Controller(w->hwnd,
                        Callback<ICoreWebView2CreateCoreWebView2ControllerCompletedHandler>(
                            [w](HRESULT hr, ICoreWebView2Controller *c) { return onController(w, hr, c); }).Get());
                if (FAILED(hr)) { w->pending--; w->cb(PTB_WEB_FAILED, nullptr, hr); }
                return S_OK;
            }).Get());
    if (FAILED(hr)) { delete w; return nullptr; }
    return w;
}
extern "C" int ptb_screen(int x, int y, RECT *work) {
    HMONITOR m = MonitorFromPoint(POINT{x, y}, MONITOR_DEFAULTTOPRIMARY);
    MONITORINFO mi{sizeof mi};
    UINT dx = 96, dy = 96;
    if (GetMonitorInfoW(m, &mi)) *work = mi.rcWork;
    GetDpiForMonitor(m, MDT_EFFECTIVE_DPI, &dx, &dy);
    return (int)dx;
}
extern "C" int ptb_sha256(const void *data, int size, unsigned char *out32) {
    return BCRYPT_SUCCESS(BCryptHash(BCRYPT_SHA256_ALG_HANDLE, nullptr, 0, (PUCHAR)data, (ULONG)size, out32, 32));
}
extern "C" void ptb_web_set_visible(ptb_web *w, int v) { if (w && w->controller) w->controller->put_IsVisible(v ? TRUE : FALSE); }
extern "C" void ptb_web_focus(ptb_web *w) { if (w && w->controller) w->controller->MoveFocus(COREWEBVIEW2_MOVE_FOCUS_REASON_PROGRAMMATIC); }
extern "C" void ptb_web_resize(ptb_web *w, int cx, int cy) {
    if (w && w->controller) { RECT r{0, 0, cx, cy}; w->controller->put_Bounds(r); }
}
extern "C" void ptb_web_post_json(ptb_web *w, const unsigned short *j) { if (w && w->view) w->view->PostWebMessageAsJson(W(j)); }
extern "C" void ptb_web_destroy(ptb_web *w) {
    if (!w) return;
    if (w->controller) w->controller->Close();
    w->view.Reset(); w->controller.Reset();
    w->closed = true; releaseIfDone(w);
}
#endif
