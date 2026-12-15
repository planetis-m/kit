import std/syncio
import kit
import kit/sdl

proc demo(ev: Event) =
  if ev.init:
    let scale: float32 = 0.85
    let w1280 = display.width(0)
    let h800 = display.height(0)
    if not render.open(int(float32(w1280) * scale),
        int(float32(h800) * scale), area = scale):
      app.quit(-1)
    discard imgui.open()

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
    render.clear(color.hex("#001"))

    imgui.begin()

    ui.tick()
    discard ui.demo(true)

    if ui.button("this is a button"):
      os.log("clicked")

    imgui.finish()

    render.present()

  # bye
  if ev.quit:
    discard imgui.close()
    app.quit(0)

app.main(demo, "06_ui.c")
syncio.quit app.run()
