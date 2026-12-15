import std/[assertions, colors, dirs, strutils, syncio, times]
import kit/ffi/[sdl_core, sdl_video, vendor]
import kit/[file, kitapi, render, clock, types, window]

try:
  createDir(path("nimcache/w1-graphics/tmp"))
except ErrorCode as e:
  discard e

block render_open:
  assert render.open(320, 240, area = 0.5)
  assert window.handle() != nil
  assert render.handle() != nil
  let r = render.handle()
  render.setHandle(nil)
  assert render.handle() == nil
  render.setHandle(r)
  assert render.handle() == r
  let sz = render.size()
  assert sz.w > 0 and sz.h > 0

block window_setters_and_queries:
  # title round trip
  assert window.title("Hello") == "Hello"
  assert window.title() == "Hello"

  # show/hide/resizable/size/position/alpha round trips
  assert window.show()
  assert not window.show(false)
  assert not window.show()
  assert window.show(true)
  assert window.show()

  assert window.resizable()
  discard window.resizable(true)
  assert window.resizable()

  let sz0 = window.size()
  assert sz0.w > 0 and sz0.h > 0
  window.size(200, 150)
  let sz1 = window.size()
  assert sz1.w == 200 and sz1.h == 150
  let sz2 = window.size()
  assert sz2.w == 200 and sz2.h == 150

  window.position(10, 20)
  let pos1 = window.position()
  assert pos1.x == 10 and pos1.y == 20
  let pos2 = window.position()
  assert pos2.x == 10 and pos2.y == 20

  let a0 = window.alpha()
  assert a0 >= 0 and a0 <= 1
  let a1 = window.alpha(0.5)
  assert a1 >= 0 and a1 <= 1
  let aq = window.alpha()
  assert aq == a1

  # fullscreen, decorated, ontop, confined, maximize, progress, aspect
  discard window.decorated()
  discard window.decorated(true)
  discard window.ontop()
  discard window.ontop(true)
  discard window.ontop(false)
  assert window.confined(false) == false
  assert window.confined(true)
  assert window.confined(false) == false
  assert window.fullscreen(true)
  assert not window.fullscreen(false)
  let maxState = window.maximize()
  assert maxState == Restored or maxState == Minimized or
    maxState == Maximized
  window.maximize(Maximized)
  window.maximize(Minimized)
  window.maximize(Restored)
  let prog = window.progress(0.5)
  assert prog >= 0 and prog <= 1
  assert window.progress(0) == 0
  assert window.progress(1) == 1
  assert window.progress() == 1
  window.aspect(1, 2)
  assert window.aspect() > 0

  # KIT ignores `on` and always starts a flash, even for on == 0.
  assert not window.flash()
  assert not window.flash(false)
  assert not window.flash()
  assert window.flash(true)
  assert window.flash()
  assert not window.flash(false)
  assert not window.flash()

  # icon returns the file name; missing files are ignored, valid ones load
  let missingIcon = path("missing-icon.png")
  assert window.icon(missingIcon) == missingIcon
  let fixture = path(KitDir) / path("demos/art/tray.png")
  assert window.icon(fixture) == fixture

block frame_loop:
  # Empty window title falls back to the SDL app metadata name.
  assert SDL_SetAppMetadata("KitWindowTest", "0.0.0", "com.example.kit")
  discard window.title("")
  assert window.title() == ""
  assert kitapi.loop(true)
  let title = window.title()
  assert title == "KitWindowTest | 00 fps"
  assert title.find(" | ") >= 0
  assert title.find(" fps") >= 0

  for i in 0 ..< 3:
    render.clear(rgb(0x33, 0x22, 0x11))
    render.present()
    assert kitapi.loop(true)
  assert window.title().find("KitWindowTest | ") >= 0
  assert window.title().find(" fps") >= 0

  # A second FPS window still keeps the title format after a rewrite.
  clock.sleep(initDuration(milliseconds = 520))
  render.clear(rgb(0x66, 0x55, 0x44))
  render.present()
  assert kitapi.loop(true)
  let later = window.title()
  assert later.find("KitWindowTest | ") >= 0
  assert later.find(" fps") >= 0

  # A title containing " |" keeps its text when the FPS suffix is written.
  discard window.title("App | Window")
  clock.sleep(initDuration(milliseconds = 520))
  assert kitapi.loop(true)
  let piped = window.title()
  assert piped.startsWith("App | Window | ")
  assert piped.endsWith(" fps")
  clock.sleep(initDuration(milliseconds = 520))
  assert kitapi.loop(true)
  let pipedAgain = window.title()
  assert pipedAgain.startsWith("App | Window | ")
  assert pipedAgain.endsWith(" fps")
  assert pipedAgain.find(" fps") == pipedAgain.rfind(" fps")

block vsync_modes:
  assert ord(VsyncMode.Adaptive) == -1
  assert ord(VsyncMode.Off) == 0
  assert ord(VsyncMode.On) == 1
  let initial = render.vsync()
  assert initial >= -1
  assert render.vsync(Off) == 0
  assert render.vsync() == 0
  assert render.vsync(1) == 1
  assert render.vsync() == 1
  assert render.vsync(2) == 0
  assert render.vsync() == 0
  discard render.vsync(Adaptive)
  assert render.vsync() >= -1
  assert render.vsync(1) == 1

block draw_color_and_blend_mode:
  assert SDL_SetRenderDrawColorFloat(render.handle(), 0.25, 0.5,
    0.75, 1)
  var cr: float32 = 0
  var cg: float32 = 0
  var cb: float32 = 0
  var ca: float32 = 0
  assert SDL_GetRenderDrawColorFloat(render.handle(), addr cr, addr cg,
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
  assert SDL_SetRenderDrawBlendMode(render.handle(), SDL_BLENDMODE_BLEND)
  var blendMode: SDL_BlendMode = 0
  assert SDL_GetRenderDrawBlendMode(render.handle(), addr blendMode)
  assert blendMode == SDL_BLENDMODE_BLEND
  assert SDL_SetRenderDrawBlendMode(render.handle(), SDL_BLENDMODE_NONE)
  assert SDL_GetRenderDrawBlendMode(render.handle(), addr blendMode)
  assert blendMode == SDL_BLENDMODE_NONE

block window_position_macros:
  assert SDL_WINDOWPOS_CENTERED == 0x2FFF0000
  assert SDL_WINDOWPOS_UNDEFINED == 0x1FFF0000
  assert SDL_WINDOWPOS_CENTERED_DISPLAY(1) == 0x2FFF0001
  assert SDL_WINDOWPOS_UNDEFINED_DISPLAY(1) == 0x1FFF0001
  assert SDL_SetWindowPosition(window.handle(), SDL_WINDOWPOS_CENTERED,
    SDL_WINDOWPOS_CENTERED)

block render_save:
  render.clear(rgb(0x99, 0x66, 0x33))
  render.present()
  let dir = path("nimcache/w1-graphics/tmp")
  let pngPath = dir / path("twindow.png")
  discard file.write(pngPath, "")
  assert file.exists(pngPath)
  assert file.size(pngPath) == 0
  assert render.save(pngPath)
  assert file.exists(pngPath)
  assert file.size(pngPath) > 0
  let png = file.read(pngPath)
  assert png.len >= 8
  assert ord(png[0]) == 0x89 and png[1] == 'P' and png[2] == 'N' and
    png[3] == 'G'
  let badPath = dir / path("no_such_dir") / path("out.png")
  assert not render.save(badPath)

block kit_metadata:
  assert kitapi.version() == "0.0.0"
  let b = kitapi.backends()
  assert b.find("SDL3-") == 0
  assert b.find(" NET-") > 0
  assert b.find(" TTF-") > 0
  assert b.find(" AL-") > 0

block quit_peek:
  var ev = default(SDL_Event)
  ev.`type` = SDL_EVENT_QUIT
  ev.quit.`type` = SDL_EVENT_QUIT
  assert SDL_PushEvent(addr ev)
  assert not kitapi.loop(true)
  assert not kitapi.loop(false)

echo "ok"
