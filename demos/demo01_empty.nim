import std/syncio
import kit
import kit/sdl

proc demo(ev: Event) =
  if ev.init:
    discard render.open(640, 480, area = 0.75) # 640x480 logical coords in a 75% window
  if ev.tick > 0:
    render.clear(Color(0xD32D4DFF))
    render.present()
  if ev.kind == Quit:
    app.quit(0)

app.main(demo, "01_empty.c")
syncio.quit app.run()
