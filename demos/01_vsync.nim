# Demonstrates enabling/disabling renderer vsync correctly.

import std/syncio
import kit

{.feature: "assumeSync".}

var vsync = -999'i32
var running = true
var lastCounter = 0'u64
var frequency = 0'u64
var frames = 0
var timerSec = 0.0'f64
var x = 0.0'f32
var speed = 800.0'f32

proc demo(ev: Event) =
  if ev.init:
    if not render.open(1280, 720, 0.85'f32, 0'u64):
      app.quit(-1)

    SDL_Log("Renderer backend: %s", SDL_GetRendererName(render.handle()))

    # ------------------------------------------------------------
    # DISABLE VSYNC
    # ------------------------------------------------------------
    if not SDL_SetRenderVSync(render.handle(), 0'i32):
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
      # GAP: the escape/V/F key handling is skipped, because the SDLK_* constants
      # are not bound in src/kit/ffi/sdl_input.nim.
      # MISSING BINDING: SDLK_ESCAPE
      # MISSING BINDING: SDLK_V
      # MISSING BINDING: SDLK_F
      discard event.key.key

  # --------------------------------------------------------
  # TIMING
  # --------------------------------------------------------
  if ev.tick > 0.0'f32:
    let now = SDL_GetPerformanceCounter()

    let dt = float64(now - lastCounter) / float64(frequency)

    lastCounter = now

    timerSec += dt
    inc frames

    # print FPS once per second
    if timerSec >= 1.0:
      let fps = float64(frames) / timerSec

      SDL_Log("FPS: %.2f", fps)

      timerSec = 0.0
      frames = 0

    # --------------------------------------------------------
    # SIMPLE ANIMATION
    # --------------------------------------------------------
    x += speed * float32(dt)

    if x > 1280.0'f32:
      x = -100.0'f32

    # --------------------------------------------------------
    # RENDER
    # --------------------------------------------------------
    discard SDL_SetRenderDrawColor(render.handle(), 20'u8, 20'u8, 20'u8,
      255'u8)
    discard SDL_RenderClear(render.handle())

    var rect = SDL_FRect(x: x, y: 300.0'f32, w: 100.0'f32, h: 100.0'f32)

    discard SDL_SetRenderDrawColor(render.handle(), 255'u8, 80'u8, 80'u8,
      255'u8)
    discard SDL_RenderFillRect(render.handle(), addr rect)

    discard SDL_RenderPresent(render.handle())

app.main(demo, "01_vsync.c")
syncio.quit app.run()
