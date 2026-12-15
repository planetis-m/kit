## Façade smoke test: every service is reachable through `import kit` by
## its new name, without module qualifiers.
import std/[assertions, strutils, syncio]
import kit
import kit/sdl

proc main() {.raises.} =
  assert parseColor("#fff") == colWhite
  assert kitVersion() == "0.0.0"
  assert easePing(1, Linear) == 1
  assert not keyDown(Escape)
  openRender(320, 240, area = 0.5)
  assert displays().len >= 1
  clearRender(colBlack)
  presentRender()
  assert kitLoop(true)
  assert SDL_EVENT_QUIT == 0x100
  assert kitBackends().startsWith("SDL3-")
  let e = default(Event)
  case e
  of Init:
    assert e.frame == 0
  else:
    assert false, "an Event defaults to Init"
  assert fxHandle() == nil
  openImGui()
  beginImGui()
  var flags: set[UiFlag] = {Open}
  if window("tkit", flags):
    assert not button("b")
    windowEnd()
  finishImGui()
  closeImGui()
  let created = createContext(renderHandle())
  assert created != nil
  beginFrame(0, 320, 240)
  color(DdRed)
  line(vec3(0, 0, 0), vec3(1, 1, 1))
  box(vec3(0, 0, 0), vec3(1, 1, 1))
  endFrame()
  assert ctx.stats.linesSubmitted > 0
  destroyContext(created)
  assert r(Color(0x11223344)) == 0x11
  echo "ok"

try:
  main()
except:
  quit "FAILURE: tkit"
