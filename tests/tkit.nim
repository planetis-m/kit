## Façade smoke test: every service is reachable through `import kit` by
## its KIT name, including `kit.<x>` for the kit service.
import std/[syncio, assertions, strutils]
import kit
import kit/sdl

proc main() =
  assert color.hex("#fff") == 0xFFFFFFFF'u32
  assert strings.match("hello.c", "*.c")
  assert kit.version() == "0.0.0"
  assert ease.ping(1, Linear) == 1
  assert keyboard.down(Escape) == 0
  assert render.open(320, 240, area = 0.5)
  assert display.count() >= 1
  render.clear(Black)
  render.present()
  assert kit.loop(true)
  assert SDL_EVENT_QUIT == 0x100
  assert kit.backends().startsWith("SDL3-")
  var e = default(Event)
  assert not e.init
  assert fx.handle() == nil
  assert imgui.open()
  imgui.begin()
  var flags: set[UiFlag] = {Open}
  if ui.window("tkit", flags):
    assert not ui.button("b")
    discard ui.windowEnd()
  imgui.finish()
  assert imgui.close()
  let ctx = createContext(render.handle())
  assert ctx != nil
  beginFrame(0, 320, 240)
  color(DdRed)
  line(dd3(0, 0, 0), dd3(1, 1, 1))
  box(dd3(0, 0, 0), dd3(1, 1, 1))
  endFrame()
  assert getStats().linesSubmitted > 0
  destroyContext(ctx)
  assert color.r(0x11223344) == 68
  echo "ok"

main()
