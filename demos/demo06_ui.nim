import std/syncio
import kit
import kit/sdl

proc demo(ev: Event) =
  if ev.init:
    const Scale: float32 = 0.85
    let screen = displays()[0]
    let w1280 = screen.width
    let h800 = screen.height
    if not openRender(int(float32(w1280) * Scale),
        int(float32(h800) * Scale), area = Scale):
      quitApp(QuitFailure)
    openImGui()

  # events
  let emitPtr = ev.emit
  if emitPtr != nil:
    # consume imgui event
    let event = imguiEvent(emitPtr)
    if event != nil:
      # process remaining event
      if ev.kind == Quit:
        # if( dialog.prompt("Exit app", "Are you sure?", 2, "No", "Yes") == 2 )
        quitApp(QuitSuccess)

  # main loop
  if ev.tick > 0:
    clearRender(rgb(0, 0, 17))

    beginImGui()

    tick()
    demo(true)

    if button("this is a button"):
      info("clicked")

    finishImGui()

    presentRender()

  # bye
  if ev.quit:
    closeImGui()
    quitApp(QuitSuccess)

syncio.quit runApp(demo, "06_ui.c")
