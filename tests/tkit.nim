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
  assert not keyboard.down(Escape)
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
  imgui.open()
  imgui.begin()
  var flags: set[UiFlag] = {Open}
  if ui.window("tkit", flags):
    assert not ui.button("b")
    ui.windowEnd()
  imgui.finish()
  imgui.close()
  let created = createContext(render.handle())
  assert created != nil
  beginFrame(0, 320, 240)
  color(DdRed)
  line(vec3(0, 0, 0), vec3(1, 1, 1))
  box(vec3(0, 0, 0), vec3(1, 1, 1))
  endFrame()
  assert ctx.stats.linesSubmitted > 0
  destroyContext(created)
  assert color.r(0x11223344) == 68
  echo "ok"

main()
