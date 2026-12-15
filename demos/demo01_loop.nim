# This example code creates a window+renderer, and then clears the
# window to a different color every frame, so you'll effectively get a window
# that's smoothly fading between colors.
#
# This code is public domain. Feel free to use it for any purpose!

import std/[math, monotimes, syncio, times]
import kit
import kit/sdl

let startMono = getMonoTime()

proc demo(ev: Event) =
  if ev.init:
    if not openRender(640, 480, area = 0.75): # 640x480 logical coords in a 75% window
      quitApp(QuitFailure)
  if ev.tick > 0:
    # choose the color for the frame we will draw, colors fade smoothly via sin() wave.
    let now = float64(inNanoseconds(getMonoTime() - startMono)) / 1e9 # time in seconds
    let red = float32(0.5 + 0.5 * sin(now))
    let green = float32(0.5 + 0.5 * sin(now + PI * 2 / 3))
    let blue = float32(0.5 + 0.5 * sin(now + PI * 4 / 3))

    # clear the window to the draw color.
    clearRender(rgbaColor(red * 255, green * 255, blue * 255, 255))

    # bring the newly-cleared rendering on the screen.
    presentRender()
  if ev.kind == Quit:
    quitApp(QuitSuccess)

syncio.quit runApp(demo, "01_loop.c")
