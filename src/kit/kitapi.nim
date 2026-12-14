## KIT's `kit` service: version, backend versions and the frame loop.

{.feature: "assumeSync".}

import std/strutils
import kit/ffi/[al, net, sdl_core, sdl_video, ttf]
import kit/elapsed
import kit/window

var kitFps = 0
var kitDt = 0.0'f32
var kitFrequency = 0.0'f32

var loopThen = 0.0'f64
var loopAccumulator = 0.0'f64
var loopFps0 = 0'u32
var loopFps1 = 0'u32
var loopFpsCount = 0'u32
var loopOld = 0.0'f64
var loopHorizon = 0.0'f64
var loopInitialized = false

# Frame-timing state shared with render.vsync/fps/delta and kit.loop.
proc timingFrequency*(): float32 =
  result = kitFrequency

proc setTimingFrequency*(v: float32) =
  kitFrequency = v

proc timingDt*(): float32 =
  result = kitDt

proc setTimingDt*(v: float32) =
  kitDt = v

proc timingFps*(): int =
  result = kitFps

proc setTimingFps*(v: int) =
  kitFps = v

proc version*(): string =
  result = "0.0.0"

proc backends*(): string =
  let sdlVersion = int(SDL_GetVersion())
  let sdlMajor = sdlVersion div 1000000
  let sdlMinor = (sdlVersion div 1000) mod 1000
  let sdlMicro = sdlVersion mod 1000
  let netVersion = int(NET_Version())
  let netMajor = netVersion div 1000000
  let netMinor = (netVersion div 1000) mod 1000
  let netMicro = netVersion mod 1000
  let ttfVersion = int(TTF_Version())
  let ttfMajor = ttfVersion div 1000000
  let ttfMinor = (ttfVersion div 1000) mod 1000
  let ttfMicro = ttfVersion mod 1000
  let alPtr = alGetString(AL_VERSION)
  let alVersion = if alPtr == nil: "" else: $alPtr
  result = &("SDL3-", sdlMajor, ".", sdlMinor, ".", sdlMicro,
    " NET-", netMajor, ".", netMinor, ".", netMicro,
    " TTF-", ttfMajor, ".", ttfMinor, ".", ttfMicro,
    " AL-", alVersion)

proc loop*(pumps: bool): bool =
  let now = elapsed.ss()

  # frame limiter/locker: targetfps [-1=adaptive] [0=off] [1=vsync] [>1=Nth capped]
  if timingFrequency() > 1.0'f32:
    let dtRaw = now - loopThen
    loopThen = now
    var dt = dtRaw
    if dt > 1.0'f64:
      dt = 1.0'f64
    setTimingDt(float32(dt))
    loopAccumulator += float64(timingDt())
    let target = 1.0'f64 / float64(timingFrequency())
    if loopAccumulator < target:
      let sleepSec = target - loopAccumulator
      if sleepSec > 0.001'f64:
        SDL_DelayPrecise(uint64(sleepSec * 1000000000.0'f64))
    loopAccumulator -= target
    if loopAccumulator > 0.1'f64:
      loopAccumulator = 0.1'f64

  # frame counter + title
  if not loopInitialized:
    loopInitialized = true
    loopHorizon = now
    loopOld = now
  setTimingDt(float32(now - loopOld))
  loopOld = now
  while loopHorizon + 0.5'f64 < now:
    loopHorizon += 0.5'f64
    loopFps0 = loopFps1
    loopFps1 = loopFpsCount
    loopFpsCount = 0'u32
  if loopFpsCount == 0'u32:
    let fps = loopFps0 + loopFps1
    setTimingFps(int(fps))
    let wh = window.handle()
    if wh != nil:
      var title = window.title()
      if title.len == 0:
        let meta = SDL_GetAppMetadataProperty(SDL_PROP_APP_METADATA_NAME_STRING)
        if meta == nil:
          title = ""
        else:
          title = $meta
      # KIT bug: a title containing " |" is truncated at its first occurrence
      # when the FPS suffix is written.
      let sep = title.find(" |")
      var prefix = ""
      if sep > 0:
        prefix = substr(title, 0, sep - 1)
      elif sep < 0:
        prefix = title
      let suffix = if title.len > 0: " | " else: ""
      var fpsStr = ""
      if fps < 10'u32:
        fpsStr.add '0'
      fpsStr.addInt int64(fps)
      var newTitle = &(prefix, suffix, fpsStr, " fps")
      discard SDL_SetWindowTitle(wh, toCString(newTitle))
  inc loopFpsCount

  if pumps:
    SDL_PumpEvents()
  let count = SDL_PeepEvents(nil, 0'i32, SDL_PEEKEVENT, SDL_EVENT_QUIT,
    SDL_EVENT_QUIT)
  result = count <= 0'i32
