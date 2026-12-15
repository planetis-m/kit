# Demonstrates enabling/disabling renderer vsync correctly.

import std/[monotimes, strutils, syncio]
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
    if not openRender(1280, 720, area = 0.85):
      quitApp(QuitFailure)

    info("Renderer backend: ", SDL_GetRendererName(renderHandle()))

    # ------------------------------------------------------------
    # DISABLE VSYNC
    # ------------------------------------------------------------
    if not SDL_SetRenderVSync(renderHandle(), 0):
      error("SDL_SetRenderVSync failed: ", SDL_GetError())

    if SDL_GetRenderVSync(renderHandle(), addr vsync):
      info("Current vsync setting: ", int(vsync))
    else:
      error("SDL_GetRenderVSync failed: ", SDL_GetError())

    lastCounter = getMonoTime().ticks

  # --------------------------------------------------------
  # EVENTS
  # --------------------------------------------------------
  if ev.kind == Quit:
    quitApp(QuitSuccess)

  let event = ev.emit
  if event != nil:
    if ev.kind == KeyDown:
      # ESC quits
      if event.key.key == SDLK_ESCAPE:
        quitApp(QuitSuccess)

      # V toggles vsync
      if event.key.key == SDLK_V:
        var current: int32 = 0

        if SDL_GetRenderVSync(renderHandle(), addr current):
          let newValue: int32 = if current != 0: 0 else: 1

          if not SDL_SetRenderVSync(renderHandle(), newValue):
            error("Failed to set vsync: ", SDL_GetError())
          else:
            info("VSync changed to: ", int(newValue))

      # F toggles fullscreen
      if event.key.key == SDLK_F:
        let flags = SDL_GetWindowFlags(windowHandle())

        let fullscreen = (flags and SDL_WINDOW_FULLSCREEN) != 0

        discard SDL_SetWindowFullscreen(windowHandle(), not fullscreen)

        if fullscreen:
          info("Fullscreen: OFF")
        else:
          info("Fullscreen: ON")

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

      info("FPS: ", formatFloat(fps, ffDecimal, 2))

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
    discard SDL_SetRenderDrawColor(renderHandle(), 20, 20, 20,
      255)
    discard SDL_RenderClear(renderHandle())

    var rect = SDL_FRect(x: x, y: 300, w: 100, h: 100)

    discard SDL_SetRenderDrawColor(renderHandle(), 255, 80, 80,
      255)
    discard SDL_RenderFillRect(renderHandle(), addr rect)

    discard SDL_RenderPresent(renderHandle())

syncio.quit runApp(demo, "01_vsync.c")
