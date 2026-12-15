# Demonstrates enabling/disabling renderer vsync correctly.

import std/syncio
import kit

{.feature: "assumeSync".}

var vsync: int32 = -999
var running = true
var lastCounter: uint64 = 0
var frequency: uint64 = 0
var frames = 0
var timerSec: float64 = 0
var x: float32 = 0
var speed: float32 = 800

proc demo(ev: Event) =
  if ev.init:
    if not render.open(1280, 720, 0.85, 0):
      app.quit(-1)

    SDL_Log("Renderer backend: %s", SDL_GetRendererName(render.handle()))

    # ------------------------------------------------------------
    # DISABLE VSYNC
    # ------------------------------------------------------------
    if not SDL_SetRenderVSync(render.handle(), 0):
      SDL_Log("SDL_SetRenderVSync failed: %s", SDL_GetError())

    if SDL_GetRenderVSync(render.handle(), addr vsync):
      SDL_Log("Current vsync setting: %d", vsync)
    else:
      SDL_Log("SDL_GetRenderVSync failed: %s", SDL_GetError())

    lastCounter = SDL_GetPerformanceCounter()
    frequency = SDL_GetPerformanceFrequency()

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
            SDL_Log("Failed to set vsync: %s", SDL_GetError())
          else:
            SDL_Log("VSync changed to: %d", newValue)

      # F toggles fullscreen
      if event.key.key == SDLK_F:
        let flags = SDL_GetWindowFlags(window.handle())

        let fullscreen = (flags and SDL_WINDOW_FULLSCREEN) != 0

        discard SDL_SetWindowFullscreen(window.handle(), not fullscreen)

        if fullscreen:
          SDL_Log("Fullscreen: %s", "OFF")
        else:
          SDL_Log("Fullscreen: %s", "ON")

  # --------------------------------------------------------
  # TIMING
  # --------------------------------------------------------
  if ev.tick > 0:
    let now = SDL_GetPerformanceCounter()

    let dt = float64(now - lastCounter) / float64(frequency)

    lastCounter = now

    timerSec += dt
    inc frames

    # print FPS once per second
    if timerSec >= 1:
      let fps = float64(frames) / timerSec

      SDL_Log("FPS: %.2f", fps)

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
