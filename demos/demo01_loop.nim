# This example code creates a window+renderer, and then clears the
# window to a different color every frame, so you'll effectively get a window
# that's smoothly fading between colors.
#
# This code is public domain. Feel free to use it for any purpose!

import std/[math, syncio]
import kit
import kit/sdl

proc demo(ev: Event) =
  if ev.init:
    if not render.open(640, 480, 0.75, 0): # 640x480 logical coords in a 75% window
      app.quit(-1)
  if ev.tick > 0:
    # choose the color for the frame we will draw, colors fade smoothly via sin() wave.
    let now = clock.seconds() # time in seconds
    let red = float32(0.5 + 0.5 * sin(now))
    let green = float32(0.5 + 0.5 * sin(now + PI * 2 / 3))
    let blue = float32(0.5 + 0.5 * sin(now + PI * 4 / 3))

    # clear the window to the draw color.
    render.clear(color.rgb(red * 255, green * 255, blue * 255))

    # bring the newly-cleared rendering on the screen.
    render.present()
  if ev.kind == SDL_EVENT_QUIT:
    app.quit(0)

app.main(demo, "01_loop.c")
syncio.quit app.run()
