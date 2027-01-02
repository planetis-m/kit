import std/[assertions, colors, dirs, files, os, strutils, syncio, times]
import kit/ffi/[sdl_core, sdl_video]
import kit/[kitapi, render, types, window]

try:
  createDir(path("nimcache/w1-graphics/tmp"))
except ErrorCode as e:
  discard e

block render_open:
  try:
    openRender(320, 240, area = 0.5)
  except ErrorCode as e:
    quit("FAILURE: twindow: " & $e)
  assert windowHandle() != nil
  assert renderHandle() != nil
  let r = renderHandle()
  renderHandle(nil)
  assert renderHandle() == nil
  renderHandle(r)
  assert renderHandle() == r
  let sz = renderSize()
  assert sz.w > 0 and sz.h > 0

block window_setters_and_queries:
  # title round trip
  windowTitle("Hello")
  assert windowTitle() == "Hello"

  # show/hide/resizable/size/position/alpha round trips
  assert windowShow()
  windowShow(false)
  assert not windowShow()
  windowShow(true)
  assert windowShow()

  assert windowResizable()
  windowResizable(true)
  assert windowResizable()

  let sz0 = windowSize()
  assert sz0.w > 0 and sz0.h > 0
  windowSize(200, 150)
  let sz1 = windowSize()
  assert sz1.w == 200 and sz1.h == 150
  let sz2 = windowSize()
  assert sz2.w == 200 and sz2.h == 150

  windowPosition(10, 20)
  let pos1 = windowPosition()
  assert pos1.x == 10 and pos1.y == 20
  let pos2 = windowPosition()
  assert pos2.x == 10 and pos2.y == 20

  let a0 = windowAlpha()
  assert a0 >= 0 and a0 <= 1
  windowAlpha(0.5)
  let a1 = windowAlpha()
  assert a1 >= 0 and a1 <= 1
  let aq = windowAlpha()
  assert aq == a1

  # fullscreen, decorated, ontop, confined, maximize, progress, aspect
  discard windowDecorated()
  windowDecorated(true)
  discard windowOnTop()
  windowOnTop(true)
  windowOnTop(false)
  windowConfined(false)
  assert not windowConfined()
  windowConfined(true)
  assert windowConfined()
  windowConfined(false)
  assert not windowConfined()
  windowFullscreen(true)
  assert windowFullscreen()
  windowFullscreen(false)
  assert not windowFullscreen()
  let maxState = windowMaximize()
  assert maxState == Restored or maxState == Minimized or
    maxState == Maximized
  windowMaximize(Maximized)
  windowMaximize(Minimized)
  windowMaximize(Restored)
  windowProgress(0.5)
  let prog = windowProgress()
  assert prog >= 0 and prog <= 1
  windowProgress(0)
  assert windowProgress() == 0
  windowProgress(1)
  assert windowProgress() == 1
  windowAspect(1, 2)
  assert windowAspect() > 0

  # KIT ignores `on` and always starts a flash, even for on == 0.
  assert not windowFlash()
  windowFlash(false)
  assert not windowFlash()
  windowFlash(true)
  assert windowFlash()
  windowFlash(false)
  assert not windowFlash()

  # missing files are ignored, valid ones load
  let missingIcon = path("missing-icon.png")
  windowIcon(missingIcon)
  let fixture = path("tests/data/tray.png")
  windowIcon(fixture)

block frame_loop:
  # Empty window title falls back to the SDL app metadata name.
  assert SDL_SetAppMetadata("KitWindowTest", "0.0.0", "com.example.kit")
  windowTitle("")
  assert windowTitle() == ""
  assert kitLoop(true)
  assert $SDL_GetWindowTitle(windowHandle()) == "KitWindowTest | 00 fps"
  assert windowTitle() == ""

  for i in 0 ..< 3:
    clearRender(rgb(0x33, 0x22, 0x11))
    presentRender()
    assert kitLoop(true)
  assert ($SDL_GetWindowTitle(windowHandle())).startsWith("KitWindowTest | ")

  # The FPS suffix is rebuilt from the set title, never appended twice.
  windowTitle("App | Window")
  sleep(520)
  assert kitLoop(true)
  sleep(520)
  assert kitLoop(true)
  let shown = $SDL_GetWindowTitle(windowHandle())
  assert shown.startsWith("App | Window | ")
  assert shown.endsWith(" fps")
  assert shown.find(" fps") == shown.rfind(" fps")
  assert windowTitle() == "App | Window"

block vsync_modes:
  assert ord(VsyncMode.Adaptive) == -1
  assert ord(VsyncMode.Off) == 0
  assert ord(VsyncMode.On) == 1
  let initial = renderVsync()
  assert initial >= -1
  renderVsync(Off)
  assert renderVsync() == 0
  renderVsync(1)
  assert renderVsync() == 1
  renderVsync(2)
  assert renderVsync() == 0
  renderVsync(Adaptive)
  assert renderVsync() >= -1
  renderVsync(1)
  assert renderVsync() == 1

block draw_color_and_blend_mode:
  assert SDL_SetRenderDrawColorFloat(renderHandle(), 0.25, 0.5,
    0.75, 1)
  var cr: float32 = 0
  var cg: float32 = 0
  var cb: float32 = 0
  var ca: float32 = 0
  assert SDL_GetRenderDrawColorFloat(renderHandle(), addr cr, addr cg,
    addr cb, addr ca)
  assert cr > 0.2 and cr < 0.3
  assert cg > 0.45 and cg < 0.55
  assert cb > 0.7 and cb < 0.8
  assert ca > 0.95

  assert SDL_BLENDMODE_NONE == 0x00000000
  assert SDL_BLENDMODE_BLEND == 0x00000001
  assert SDL_BLENDMODE_BLEND_PREMULTIPLIED == 0x00000010
  assert SDL_BLENDMODE_ADD == 0x00000002
  assert SDL_BLENDMODE_ADD_PREMULTIPLIED == 0x00000020
  assert SDL_BLENDMODE_MOD == 0x00000004
  assert SDL_BLENDMODE_MUL == 0x00000008
  assert SDL_BLENDMODE_INVALID == 0x7FFFFFFF
  assert SDL_SetRenderDrawBlendMode(renderHandle(), SDL_BLENDMODE_BLEND)
  var blendMode: SDL_BlendMode = 0
  assert SDL_GetRenderDrawBlendMode(renderHandle(), addr blendMode)
  assert blendMode == SDL_BLENDMODE_BLEND
  assert SDL_SetRenderDrawBlendMode(renderHandle(), SDL_BLENDMODE_NONE)
  assert SDL_GetRenderDrawBlendMode(renderHandle(), addr blendMode)
  assert blendMode == SDL_BLENDMODE_NONE

block window_position_macros:
  assert SDL_WINDOWPOS_CENTERED == 0x2FFF0000
  assert SDL_WINDOWPOS_UNDEFINED == 0x1FFF0000
  assert SDL_WINDOWPOS_CENTERED_DISPLAY(1) == 0x2FFF0001
  assert SDL_WINDOWPOS_UNDEFINED_DISPLAY(1) == 0x1FFF0001
  assert SDL_SetWindowPosition(windowHandle(), SDL_WINDOWPOS_CENTERED,
    SDL_WINDOWPOS_CENTERED)

block render_save:
  clearRender(rgb(0x99, 0x66, 0x33))
  presentRender()
  let dir = path("nimcache/w1-graphics/tmp")
  let pngPath = dir / path("twindow.png")
  discard tryWriteFile($pngPath, "")
  assert fileExists(pngPath)
  try:
    assert getFileSize(pngPath) == 0
    saveScreenshot(pngPath)
    assert fileExists(pngPath)
    assert getFileSize(pngPath) > 0
    let png = readFile(pngPath)
    assert png.len >= 8
    assert ord(png[0]) == 0x89 and png[1] == 'P' and png[2] == 'N' and
      png[3] == 'G'
  except ErrorCode as e:
    discard e
    quit "FAILURE: twindow"
  let badPath = dir / path("no_such_dir") / path("out.png")
  try:
    saveScreenshot(badPath)
    assert false
  except ErrorCode as e:
    assert e == IOError

block kit_metadata:
  let b = kitBackends()
  assert b.sdl.major == 3
  assert b.net.major == 3
  assert b.ttf.major == 3
  assert b.al == (major: 2, minor: 9, patch: 9)
  assert $b.sdl == &(b.sdl.major, ".", b.sdl.minor, ".", b.sdl.patch)

block rects:
  # The right and bottom edges are outside an int rect and inside a float one.
  var r = SDL_Rect(x: 10, y: 20, w: 5, h: 5)
  var inside = SDL_Point(x: 10, y: 24)
  var right = SDL_Point(x: 15, y: 20)
  var bottom = SDL_Point(x: 10, y: 25)
  assert SDL_PointInRect(addr inside, addr r)
  assert not SDL_PointInRect(addr right, addr r)
  assert not SDL_PointInRect(addr bottom, addr r)
  var same = r
  var flat = SDL_Rect(x: 10, y: 20, w: 5, h: 0)
  assert SDL_RectsEqual(addr r, addr same)
  assert not SDL_RectsEqual(addr r, addr flat)
  assert SDL_RectEmpty(addr flat) and not SDL_RectEmpty(addr r)

  var rf = SDL_FRect(x: 10, y: 20, w: 5, h: 5)
  var edgeF = SDL_FPoint(x: 15, y: 25)
  var outsideF = SDL_FPoint(x: 15.5, y: 25)
  assert SDL_PointInRectFloat(addr edgeF, addr rf)
  assert not SDL_PointInRectFloat(addr outsideF, addr rf)
  var flatF = SDL_FRect(x: 10, y: 20, w: 5, h: 0)
  var negativeF = SDL_FRect(x: 10, y: 20, w: -1, h: 5)
  assert not SDL_RectEmptyFloat(addr flatF)
  assert SDL_RectEmptyFloat(addr negativeF)
  var sameF = rf
  assert SDL_RectsEqualFloat(addr rf, addr sameF)
  assert not SDL_RectsEqualFloat(addr rf, addr flatF)

block quit_peek:
  var ev = default(SDL_Event)
  ev.`type` = SDL_EVENT_QUIT
  ev.quit.`type` = SDL_EVENT_QUIT
  assert SDL_PushEvent(addr ev)
  assert not kitLoop(true)
  assert not kitLoop(false)

echo "ok"
