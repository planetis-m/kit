# Demonstrates enabling/disabling renderer vsync correctly.

import std/[syncio, monotimes, strutils]
import kit
import kit/sdl

{.feature: "assumeSync".}

var vsync: int32 = -999
var running = true
var lastCounter: int64 = 0
var frames = 0
var timerSec: float64 = 0
var x: float32 = 0
var speed: float32 = 800

proc demo(ev: Event) =
  if ev.init:
    if not render.open(1280, 720, area = 0.85):
      app.quit(-1)

    os.log(&("Renderer backend: ", $SDL_GetRendererName(render.handle())))

    # ------------------------------------------------------------
    # DISABLE VSYNC
    # ------------------------------------------------------------
    if not SDL_SetRenderVSync(render.handle(), 0):
      os.log(&("SDL_SetRenderVSync failed: ", $SDL_GetError()))

    if SDL_GetRenderVSync(render.handle(), addr vsync):
      os.log(&("Current vsync setting: ", int(vsync)))
    else:
      os.log(&("SDL_GetRenderVSync failed: ", $SDL_GetError()))

    lastCounter = getMonoTime().ticks

  # --------------------------------------------------------
  # EVENTS
  # --------------------------------------------------------
  let event = ev.emit
  if event != nil:
    if event.`type` == SDL_EVENT_QUIT:
      app.quit(0)

    if event.`type` == SDL_EVENT_KEY_DOWN:
      # ESC quits
      if event.key.key == SDLK_ESCAPE:
        app.quit(0)

      # V toggles vsync
      if event.key.key == SDLK_V:
        var current: int32 = 0

        if SDL_GetRenderVSync(render.handle(), addr current):
          let newValue: int32 = if current != 0: 0 else: 1

          if not SDL_SetRenderVSync(render.handle(), newValue):
            os.log(&("Failed to set vsync: ", $SDL_GetError()))
          else:
            os.log(&("VSync changed to: ", int(newValue)))

      # F toggles fullscreen
      if event.key.key == SDLK_F:
        let flags = SDL_GetWindowFlags(window.handle())

        let fullscreen = (flags and SDL_WINDOW_FULLSCREEN) != 0

        discard SDL_SetWindowFullscreen(window.handle(), not fullscreen)

        if fullscreen:
          os.log("Fullscreen: OFF")
        else:
          os.log("Fullscreen: ON")

  # --------------------------------------------------------
  # TIMING
  # --------------------------------------------------------
  if ev.tick > 0:
    let now = getMonoTime().ticks

    let dt = float64(now - lastCounter) / 1e9

    lastCounter = now

    timerSec += dt
    inc frames

    # print FPS once per second
    if timerSec >= 1:
      let fps = float64(frames) / timerSec

      os.log(&("FPS: ", formatFloat(fps, ffDecimal, 2)))

      timerSec = 0
      frames = 0

    # --------------------------------------------------------
    # SIMPLE ANIMATION
    # --------------------------------------------------------
    x += speed * float32(dt)

    if x > 1280:
      x = -100

    # --------------------------------------------------------
    # RENDER
    # --------------------------------------------------------
    discard SDL_SetRenderDrawColor(render.handle(), 20, 20, 20,
      255)
    discard SDL_RenderClear(render.handle())

    var rect = SDL_FRect(x: x, y: 300, w: 100, h: 100)

    discard SDL_SetRenderDrawColor(render.handle(), 255, 80, 80,
      255)
    discard SDL_RenderFillRect(render.handle(), addr rect)

    discard SDL_RenderPresent(render.handle())

app.main(demo, "01_vsync.c")
syncio.quit app.run()
