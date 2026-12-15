# Demonstrates enabling/disabling renderer vsync correctly.

import std/[monotimes, strutils, syncio]
import kit
import kit/sdl

{.feature: "assumeSync".}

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
    renderVsync(Off)

    info("Current vsync setting: ", renderVsync())

    lastCounter = getMonoTime().ticks

  # --------------------------------------------------------
  # EVENTS
  # --------------------------------------------------------
  if ev.kind == Quit:
    quitApp(QuitSuccess)

  # --------------------------------------------------------
  # TIMING
  # --------------------------------------------------------
  if ev.tick > 0:
    # ESC quits
    if keyDown(Escape):
      quitApp(QuitSuccess)
      return
    # V toggles vsync
    if keyDown(V):
      let newValue: int = if renderVsync() != 0: 0 else: 1

      renderVsync(newValue)
      info("VSync changed to: ", newValue)

    # F toggles fullscreen
    if keyDown(F):
      let fullscreen = windowFullscreen()

      windowFullscreen(not fullscreen)

      if fullscreen:
        info("Fullscreen: OFF")
      else:
        info("Fullscreen: ON")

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
    clearRender(rgb(20, 20, 20))

    var rect = SDL_FRect(x: x, y: 300, w: 100, h: 100)

    discard SDL_SetRenderDrawColor(renderHandle(), 255, 80, 80,
      255)
    discard SDL_RenderFillRect(renderHandle(), addr rect)

    presentRender()

syncio.quit runApp(demo, "01_vsync.c")
