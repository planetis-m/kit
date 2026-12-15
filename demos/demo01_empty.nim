import std/syncio
import kit
import kit/sdl

proc demo(ev: Event) =
  if ev.init:
    discard render.open(640, 480, 0.75, 0) # 640x480 logical coords in a 75% window
  if ev.tick > 0:
    render.clear(0xFF4D2DD3'u32)
    render.present()
  if ev.kind == SDL_EVENT_QUIT:
    app.quit(0)

app.main(demo, "01_empty.c")
syncio.quit app.run()
