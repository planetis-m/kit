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
    # choose the color for the frame we will draw, colors fade smoothly via sin() wave.
    let now = elapsed.ss() # time in seconds
    let red = float32(0.5'f64 + 0.5'f64 * SDL_sin(now))
    let green = float32(0.5'f64 + 0.5'f64 * SDL_sin(now + SDL_PI_D * 2.0'f64 / 3.0'f64))
    let blue = float32(0.5'f64 + 0.5'f64 * SDL_sin(now + SDL_PI_D * 4.0'f64 / 3.0'f64))

    # clear the window to the draw color.
    render.clear(color.rgb(red * 255.0'f32, green * 255.0'f32, blue * 255.0'f32))

    # bring the newly-cleared rendering on the screen.
    render.present()
  if ev.kind == SDL_EVENT_QUIT:
    app.quit(0)

app.main(demo, "01_loop.c")
syncio.quit app.run()
