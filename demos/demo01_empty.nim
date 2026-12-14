import std/syncio
import kit

proc demo(ev: Event) =
  if ev.init:
    discard render.open(640, 480, 0.75'f32, 0'u64) # 640x480 logical coords in a 75% window
  if ev.tick > 0.0'f32:
    render.clear(0xFF4D2DD3'u32)
    render.present()
  if ev.kind == SDL_EVENT_QUIT:
    app.quit(0)

app.main(demo, "01_empty.c")
syncio.quit app.run()
