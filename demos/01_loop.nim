# This example code creates a window+renderer, and then clears the
# window to a different color every frame, so you'll effectively get a window
# that's smoothly fading between colors.
#
# This code is public domain. Feel free to use it for any purpose!

import std/syncio
import kit

proc demo(ev: Event) =
  if ev.init:
    if not render.open(640, 480, 0.75'f32, 0'u64): # 640x480 logical coords in a 75% window
      app.quit(-1)
  if ev.tick > 0.0'f32:
    # GAP: the elapsed-time fade color computation and render.clear(color.rgb(...))
    # are skipped, because SDL_sin and SDL_PI_D are not bound in src/kit/ffi/.
    # MISSING BINDING: SDL_sin
    # MISSING BINDING: SDL_PI_D
    render.present()
  if ev.kind == SDL_EVENT_QUIT:
    app.quit(0)

app.main(demo, "01_loop.c")
syncio.quit app.run()
