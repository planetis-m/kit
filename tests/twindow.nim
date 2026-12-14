import std/[assertions, dirs, strutils, syncio]
import kit/ffi/[sdl_core, sdl_video, vendor]
import kit/[file, kitapi, render, sleep, types, window]

try:
  createDir(path("nimcache/w1-graphics/tmp"))
except ErrorCode as e:
  discard e

block render_open:
  assert render.open(320, 240, 0.5'f32, 0'u64)
  assert window.handle() != nil
  assert render.handle() != nil
  let r = render.handle()
  render.setHandle(nil)
  assert render.handle() == nil
  render.setHandle(r)
  assert render.handle() == r
  let sz = render.size()
  assert sz.x > 0.0'f32 and sz.y > 0.0'f32

block window_setters_and_queries:
  # title round trip
  assert window.title("Hello") == "Hello"
  assert window.title() == "Hello"

  # show/hide/resizable/size/position/alpha round trips
  assert window.show()
  assert not window.show(0)
  assert not window.show()
  assert window.show(1)
  assert window.show()

  assert window.resizable()
  discard window.resizable(1)
  assert window.resizable()
  assert window.resizable(2) == window.resizable()

  let sz0 = window.size()
  assert sz0.x > 0.0'f32 and sz0.y > 0.0'f32
  let sz1 = window.size(200, 150)
  assert sz1.x == 200.0'f32 and sz1.y == 150.0'f32
  let sz2 = window.size()
  assert sz2.x == 200.0'f32 and sz2.y == 150.0'f32
  let sz3 = window.size(0, 0)
  assert sz3.x == sz2.x and sz3.y == sz2.y

  let pos1 = window.position(10, 20)
  assert pos1.x == 10.0'f32 and pos1.y == 20.0'f32
  let pos2 = window.position()
  assert pos2.x == 10.0'f32 and pos2.y == 20.0'f32
  let pos3 = window.position(-1, -1)
  assert pos3.x == pos2.x and pos3.y == pos2.y

  let a0 = window.alpha()
  assert a0 >= 0.0'f32 and a0 <= 1.0'f32
  let a1 = window.alpha(0.5'f32)
  assert a1 >= 0.0'f32 and a1 <= 1.0'f32
  let aq = window.alpha()
  assert aq == a1
  assert window.alpha(-1.0'f32) == a1

  # fullscreen, decorated, ontop, confined, maximize, progress, aspect
  discard window.decorated()
  discard window.decorated(1)
  discard window.ontop()
  discard window.ontop(1)
  discard window.ontop(0)
  assert window.confined(0) == false
  assert window.confined(1)
  assert window.confined(0) == false
  assert window.fullscreen(1)
  assert not window.fullscreen(0)
  let maxState = window.maximize()
  assert maxState >= 0.0'f32 and maxState <= 1.0'f32
  discard window.maximize(1.0'f32)
  discard window.maximize(0.0'f32)
  discard window.maximize(0.5'f32)
  let prog = window.progress(0.5'f32)
  assert prog >= 0.0'f32 and prog <= 1.0'f32
  assert window.progress(0.0'f32) == 0.0'f32
  assert window.progress(1.0'f32) == 1.0'f32
  discard window.aspect(1.0'f32, 2.0'f32)
  assert window.aspect() > 0.0'f32

  # KIT bug: flash ignores `on` (a valid 0/1 always flashes) and returns the
  # stored last flash state.
  assert not window.flash()
  assert window.flash(0)
  assert window.flash()

  # icon returns the file name; missing files are ignored, valid ones load
  assert window.icon("missing-icon.png") == "missing-icon.png"
  let fixture = kitDir & "/demos/art/tray.png"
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
    render.clear(0xFF112233'u32)
    render.present()
    assert kitapi.loop(true)
  assert window.title().find("KitWindowTest | ") >= 0
  assert window.title().find(" fps") >= 0

  # A second FPS window still keeps the title format after a rewrite.
  sleep.ms(520.0'f64)
  render.clear(0xFF445566'u32)
  render.present()
  assert kitapi.loop(true)
  let later = window.title()
  assert later.find("KitWindowTest | ") >= 0
  assert later.find(" fps") >= 0

block vsync_modes:
  let initial = render.vsync()
  assert initial >= -1
  assert render.vsync(0) == 0
  assert render.vsync(-2) == 0
  assert render.vsync(1) == 1
  assert render.vsync() == 1
  assert render.vsync(2) == 0
  assert render.vsync() == 0
  discard render.vsync(-1)
  assert render.vsync() >= -1
  assert render.vsync(1) == 1

block draw_color_and_blend_mode:
  assert SDL_SetRenderDrawColorFloat(render.handle(), 0.25'f32, 0.5'f32,
    0.75'f32, 1.0'f32)
  var cr = 0.0'f32
  var cg = 0.0'f32
  var cb = 0.0'f32
  var ca = 0.0'f32
  assert SDL_GetRenderDrawColorFloat(render.handle(), addr cr, addr cg,
    addr cb, addr ca)
  assert cr > 0.2'f32 and cr < 0.3'f32
  assert cg > 0.45'f32 and cg < 0.55'f32
  assert cb > 0.7'f32 and cb < 0.8'f32
  assert ca > 0.95'f32

  assert SDL_BLENDMODE_NONE == 0x00000000'u32
  assert SDL_BLENDMODE_BLEND == 0x00000001'u32
  assert SDL_BLENDMODE_BLEND_PREMULTIPLIED == 0x00000010'u32
  assert SDL_BLENDMODE_ADD == 0x00000002'u32
  assert SDL_BLENDMODE_ADD_PREMULTIPLIED == 0x00000020'u32
  assert SDL_BLENDMODE_MOD == 0x00000004'u32
  assert SDL_BLENDMODE_MUL == 0x00000008'u32
  assert SDL_BLENDMODE_INVALID == 0x7FFFFFFF'u32
  assert SDL_SetRenderDrawBlendMode(render.handle(), SDL_BLENDMODE_BLEND)
  var blendMode: SDL_BlendMode = 0'u32
  assert SDL_GetRenderDrawBlendMode(render.handle(), addr blendMode)
  assert blendMode == SDL_BLENDMODE_BLEND
  assert SDL_SetRenderDrawBlendMode(render.handle(), SDL_BLENDMODE_NONE)
  assert SDL_GetRenderDrawBlendMode(render.handle(), addr blendMode)
  assert blendMode == SDL_BLENDMODE_NONE

block window_position_macros:
  assert SDL_WINDOWPOS_CENTERED == 0x2FFF0000'i32
  assert SDL_WINDOWPOS_UNDEFINED == 0x1FFF0000'i32
  assert SDL_WINDOWPOS_CENTERED_DISPLAY(1'u32) == 0x2FFF0001'i32
  assert SDL_WINDOWPOS_UNDEFINED_DISPLAY(1'u32) == 0x1FFF0001'i32
  assert SDL_SetWindowPosition(window.handle(), SDL_WINDOWPOS_CENTERED,
    SDL_WINDOWPOS_CENTERED)

block render_save:
  render.clear(0xFF336699'u32)
  render.present()
  let pngPath = "nimcache/w1-graphics/tmp/twindow.png"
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
