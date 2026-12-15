import std/syncio
import kit
import kit/sdl

proc demo(ev: Event) =
  if ev.init:
    let scale: float32 = 0.85
    let screen = displays()[0]
    let w1280 = screen.width
    let h800 = screen.height
    if not render.open(int(float32(w1280) * scale),
        int(float32(h800) * scale), area = scale):
      app.quit(-1)
    imgui.open()

  # events
  let emitPtr = ev.emit
  if emitPtr != nil:
    # consume imgui event
    let event = imgui.event(emitPtr)
    if event != nil:
      # process remaining event
      if event.`type` == SDL_EVENT_QUIT:
        # if( dialog.prompt("Exit app", "Are you sure?", 2, "No", "Yes") == 2 )
        app.quit(0)

  # main loop
  if ev.tick > 0:
    render.clear(rgb(0, 0, 17))

    imgui.begin()

    ui.tick()
    ui.demo(true)

    if ui.button("this is a button"):
      info("clicked")

    imgui.finish()

    render.present()

  # bye
  if ev.quit:
    imgui.close()
    app.quit(0)

app.main(demo, "06_ui.c")
syncio.quit app.run()
