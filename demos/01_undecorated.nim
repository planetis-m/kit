# undecorated chrome-styled window with custom titlebar and buttons.
# window can be resized and dragged too.
# - rlyeh, public domain

import std/syncio
import kit

{.feature: "assumeSync".}

const
  TitlebarHeight = 32
  ButtonWidth = 46
  ButtonHeight = TitlebarHeight
  WindowBorder = 5

type
  TitlebarButtons = object
    close, maximize, minimize: SDL_Rect

# ----------------------------------------------------------------------------
# titlebar layout

proc getTitlebarButtons(windowWidth: int): TitlebarButtons =
  result = TitlebarButtons(
    close: SDL_Rect(x: cint(windowWidth - ButtonWidth), y: 0'i32,
      w: cint(ButtonWidth), h: cint(ButtonHeight)),
    maximize: SDL_Rect(x: cint(windowWidth - ButtonWidth * 2), y: 0'i32,
      w: cint(ButtonWidth), h: cint(ButtonHeight)),
    minimize: SDL_Rect(x: cint(windowWidth - ButtonWidth * 3), y: 0'i32,
      w: cint(ButtonWidth), h: cint(ButtonHeight)))

# ----------------------------------------------------------------------------
# hit test (drag + resize)

proc hitTestCallback(hwnd: ptr SDL_Window; pt: SDL_ConstPoint;
    data: nil pointer): SDL_HitTestResult {.cdecl.} =
  discard data
  var w = cint(0)
  var h = cint(0)
  discard SDL_GetWindowSize(hwnd, addr w, addr h)

  let btns = getTitlebarButtons(int(w))
  let p = cast[ptr SDL_Point](pt)
  let px = int(p.x)
  let py = int(p.y)
  let wInt = int(w)
  let hInt = int(h)

  let left = px < WindowBorder
  let right = px >= wInt - WindowBorder
  let top = py < WindowBorder
  let bottom = py >= hInt - WindowBorder

  # Resize zones
  if top and left:
    return SDL_HITTEST_RESIZE_TOPLEFT
  if top and right:
    return SDL_HITTEST_RESIZE_TOPRIGHT
  if bottom and left:
    return SDL_HITTEST_RESIZE_BOTTOMLEFT
  if bottom and right:
    return SDL_HITTEST_RESIZE_BOTTOMRIGHT

  if left:
    return SDL_HITTEST_RESIZE_LEFT
  if right:
    return SDL_HITTEST_RESIZE_RIGHT
  if top:
    return SDL_HITTEST_RESIZE_TOP
  if bottom:
    return SDL_HITTEST_RESIZE_BOTTOM

  # Titlebar drag (excluding buttons)
  if py < TitlebarHeight:
    if SDL_PointInRect(p, addr btns.close) or
        SDL_PointInRect(p, addr btns.maximize) or
        SDL_PointInRect(p, addr btns.minimize):
      return SDL_HITTEST_NORMAL
    return SDL_HITTEST_DRAGGABLE

  return SDL_HITTEST_NORMAL

# ----------------------------------------------------------------------------
# button handling

proc handleTitlebarClick(hwnd: nil ptr SDL_Window; x, y, clicks: int) =
  var w = cint(0)
  discard SDL_GetWindowSize(hwnd, addr w, nil)

  var p = SDL_Point(x: cint(x), y: cint(y))
  let btns = getTitlebarButtons(int(w))

  if SDL_PointInRect(addr p, addr btns.minimize):
    discard window.maximize(0.0'f32) # minimize
  elif SDL_PointInRect(addr p, addr btns.maximize) or
      (y < TitlebarHeight and clicks == 2): # if button clicked, or double-clicked titlebar
    # if maximized, restore; else maximize
    let state = window.maximize()
    discard window.maximize(if state >= 1.0'f32: 0.5'f32 else: 1.0'f32)
  elif SDL_PointInRect(addr p, addr btns.close):
    app.quit(0)

# ----------------------------------------------------------------------------
# visual button debugging

# GAP: the renderer created by SDL_CreateWindowAndRenderer is kept here instead of
# in render.handle, because src/kit/render.nim exposes render.handle() with no setter.
var renderer: nil ptr SDL_Renderer = nil

proc visualize() =
  var w = cint(0)
  var h = cint(0)
  discard SDL_GetWindowSize(window.handle(), addr w, addr h)

  let btns = getTitlebarButtons(int(w))

  # Background
  let r = renderer
  discard SDL_SetRenderDrawColor(r, 30'u8, 30'u8, 30'u8, 255'u8)
  discard SDL_RenderClear(r)

  # Titlebar
  var title = SDL_FRect(x: 0.0'f32, y: 0.0'f32, w: float32(w),
    h: float32(TitlebarHeight))
  discard SDL_SetRenderDrawColor(r, 45'u8, 45'u8, 45'u8, 255'u8)
  discard SDL_RenderFillRect(r, addr title)

  # Buttons
  var b1 = SDL_FRect(x: float32(btns.close.x), y: float32(btns.close.y),
    w: float32(btns.close.w), h: float32(btns.close.h))
  discard SDL_SetRenderDrawColor(r, 200'u8, 80'u8, 80'u8, 255'u8) # close
  discard SDL_RenderFillRect(r, addr b1)

  var b2 = SDL_FRect(x: float32(btns.maximize.x), y: float32(btns.maximize.y),
    w: float32(btns.maximize.w), h: float32(btns.maximize.h))
  discard SDL_SetRenderDrawColor(r, 80'u8, 200'u8, 120'u8, 255'u8) # maximize
  discard SDL_RenderFillRect(r, addr b2)

  var b3 = SDL_FRect(x: float32(btns.minimize.x), y: float32(btns.minimize.y),
    w: float32(btns.minimize.w), h: float32(btns.minimize.h))
  discard SDL_SetRenderDrawColor(r, 200'u8, 200'u8, 80'u8, 255'u8) # minimize
  discard SDL_RenderFillRect(r, addr b3)

  discard SDL_RenderPresent(r)

# ----------------------------------------------------------------------------
# main

proc demo(ev: Event) =
  if ev.init:
    let w = int(float64(display.width(0)) * 0.85)
    let h = int(float64(display.height(0)) * 0.85)
    let flags = SDL_WINDOW_BORDERLESS or SDL_WINDOW_RESIZABLE

    var win: nil ptr SDL_Window = nil
    var ren: nil ptr SDL_Renderer = nil
    if not SDL_CreateWindowAndRenderer("Undecorated window", cint(w),
        cint(h), flags, addr win, addr ren):
      app.quit(-1)
    window.setHandle(win)
    renderer = ren
    discard SDL_SetWindowHitTest(window.handle(), hitTestCallback, nil)

  let emitPtr = ev.emit
  if emitPtr != nil:
    if emitPtr.`type` == SDL_EVENT_QUIT:
      app.quit(0)

    # GAP: the titlebar mouse-button-down check is skipped, because SDL_BUTTON_LEFT
    # is not bound in src/kit/ffi/.
    # MISSING BINDING: SDL_BUTTON_LEFT

  if ev.tick > 0.0'f32:
    visualize()

app.main(demo, "01_undecorated.c")
syncio.quit app.run()
