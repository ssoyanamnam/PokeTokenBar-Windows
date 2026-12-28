#pragma once
// Minimal C surface over WebView2 (COM/C++), so Swift never touches the COM vtables or callbacks.
// All calls and callbacks happen on the UI thread that called ptb_web_create.
#include <windef.h>
#ifdef __cplusplus
extern "C" {
#endif
typedef struct ptb_web ptb_web;
typedef enum { PTB_WEB_READY = 0, PTB_WEB_LOADED = 1, PTB_WEB_MESSAGE = 2, PTB_WEB_FAILED = 3,
               PTB_WEB_CRASHED = 4 } ptb_web_event;
/// text: UTF-16 JSON for MESSAGE, otherwise NULL. code: HRESULT for FAILED, otherwise 0.
typedef void (*ptb_web_callback)(int event, const unsigned short *text, int code);
/// hwnd: parent window. spriteDir is served read-only as https://sprites.example/. The popup page
/// (page/, embedded in the binary) loads by itself; page is "/index.html", or with "#notice". Returns NULL if creation could not start.
ptb_web *ptb_web_create(void *hwnd, const unsigned short *userDataDir,
                        const unsigned short *spriteDir, const unsigned short *page, ptb_web_callback cb);
/// Hidden views stop rendering and animating.
void ptb_web_set_visible(ptb_web *w, int visible);
void ptb_web_focus(ptb_web *w);
void ptb_web_resize(ptb_web *w, int width, int height);
void ptb_web_post_json(ptb_web *w, const unsigned short *json);
void ptb_web_destroy(ptb_web *w);
/// 0xRRGGBB shown before the page paints; applies to views created afterwards.
void ptb_web_set_background(unsigned rgb);
/// Work area and current DPI of the screen at (x, y). GetDpiForSystem would keep the value from when
/// the app started, which is wrong once a laptop is docked or undocked.
int ptb_screen(int x, int y, RECT *work);
/// SHA-256 of a buffer; returns 0 on failure.
int ptb_sha256(const void *data, int size, unsigned char *out32);
/// The meadow PNG embedded for the popup, for reuse in exported cards.
const unsigned char *ptb_web_scene_png(int look, int *size);   // look: 0 day, 1 afternoon, 2 dusk, 3 night
#ifdef __cplusplus
}
#endif
