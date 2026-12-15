import std/syncio
import kit
import kit/sdl

proc demo(ev: Event) {.raises.} =
  case ev
  of Init:
    openRender(640, 480, area = 0.75) # 640x480 logical coords in a 75% window
  of Tick:
    clearRender(Color(0xD32D4DFF))
    presentRender()
  else:
    discard

syncio.quit runApp(demo, "01_empty.c")
