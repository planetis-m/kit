import std/syncio
import kit
import kit/sdl

proc demo(ev: Event) {.raises.} =
  if ev.init:
    openRender(640, 480, area = 0.75) # 640x480 logical coords in a 75% window
  if ev.tick > 0:
    clearRender(Color(0xD32D4DFF))
    presentRender()
  if ev.kind == Quit:
    quitApp(QuitSuccess)

syncio.quit runApp(demo, "01_empty.c")
