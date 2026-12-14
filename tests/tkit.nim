## Façade smoke test: every service is reachable through `import kit` by
## its KIT name, including `kit.<x>` for the kit service.
import std/[syncio, assertions, strutils]
import kit
import kit/dd  # GAP: see docs/bugs/qualified-access-through-reexported-module.md

proc main() =
  assert color.hex("#fff") == 0xFFFFFFFF'u32
  assert strings.match("hello.c", "*.c")
  assert kit.version() == "0.0.0"
  assert ease.ping(1.0'f32, "linear") == 1.0'f32
  assert keyboard.down("escape") == 0.0'f32
  assert render.open(320, 240, 0.5'f32, 0'u64)
  assert display.count() >= 1
  render.clear(kitBlack)
  render.present()
  assert kit.loop(true)
  assert SDL_EVENT_QUIT == 0x100'u32
  assert kit.backends().startsWith("SDL3-")
  var e = default(Event)
  assert not e.init
  assert fx.handle() == nil
  assert imgui.open()
  imgui.begin()
  var flags = uiOpen
  if ui.window("tkit", flags) != 0:
    assert ui.button("b") == 0
    discard ui.windowEnd()
  imgui.finish()
  assert imgui.close()
  let ctx = dd.createContext(render.handle())
  assert ctx != nil
  dd.beginFrame(0.0, 320, 240)
  dd.color(dd.ddRed)
  dd.line(dd.dd3(0, 0, 0), dd.dd3(1, 1, 1))
  debugdraw.box(dd.dd3(0, 0, 0), dd.dd3(1, 1, 1))
  dd.endFrame()
  assert dd.getStats().linesSubmitted > 0
  dd.destroyContext(ctx)
  assert color.r(0x11223344'u32) == 68
  echo "ok"

main()
