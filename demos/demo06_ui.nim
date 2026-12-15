import std/syncio
import kit
import kit/sdl

proc demo(ev: Event) {.raises.} =
  case ev
  of Init:
    const Scale: float32 = 0.85
    let screen = displays()[0]
    let w1280 = screen.width
    let h800 = screen.height
    openRender(int(float32(w1280) * Scale),
      int(float32(h800) * Scale), area = Scale)
    openImGui()

  # events
  of Sdl(emit):
    discard imguiEvent(emit)

  # main loop
  of Tick:
    clearRender(rgb(0, 0, 17))

    beginImGui()

    tick()
    demo(true)

    if button("this is a button"):
      info("clicked")

    finishImGui()

    presentRender()

  # bye
  of Quit:
    closeImGui()
    quitApp(QuitSuccess)
  of Step: discard

syncio.quit runApp(demo, "06_ui.c")
