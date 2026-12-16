## KIT's `kit` service: backend versions and the frame loop.

{.feature: "assumeSync".}

import std/[monotimes, times]
import kit/ffi/[net, sdl_core, sdl_video, ttf]
import kit/window
import kit/private/timing

type
  Version* = tuple[major, minor, patch: int]
    ## A backend's release number, as in `(major: 3, minor: 2, patch: 10)`.

let startMono = getMonoTime()

var loopThen: float64 = 0
var loopAccumulator: float64 = 0
var loopFps0: uint32 = 0
var loopFps1: uint32 = 0
var loopFpsCount: uint32 = 0
var loopOld: float64 = 0
var loopHorizon: float64 = 0
var loopInitialized = false

func `$`*(v: Version): string =
  ## `major.minor.patch`, as in `3.2.10`.
  result = &(v.major, ".", v.minor, ".", v.patch)

func toVersion(n: cint): Version =
  ## Decodes SDL's `SDL_VERSIONNUM` packing, `major * 1000000 + minor * 1000
  ## + patch`.
  let n = int(n)
  result = (major: n div 1_000_000, minor: n div 1000 mod 1000,
    patch: n mod 1000)

const MojoAlVersion: Version = (major: 2, minor: 9, patch: 9)
  ## The vendored `vendor/kits/kit.al/3rd_mojoal.c`.

proc kitBackends*(): tuple[sdl, net, ttf, al: Version] =
  ## The versions of SDL3, SDL3_net and SDL3_ttf as loaded at run time,
  ## and of the bundled OpenAL implementation, MojoAL.
  result = (sdl: toVersion(SDL_GetVersion()), net: toVersion(NET_Version()),
    ttf: toVersion(TTF_Version()), al: MojoAlVersion)

proc kitLoop*(pumps: bool): bool =
  let now = float64(inNanoseconds(getMonoTime() - startMono)) / 1e9

  # frame limiter/locker: targetfps [-1=adaptive] [0=off] [1=vsync] [>1=Nth capped]
  if timing.frequency > 1:
    let dtRaw = now - loopThen
    loopThen = now
    var frameDt = dtRaw
    if frameDt > 1:
      frameDt = 1
    timing.dt = float32(frameDt)
    loopAccumulator += float64(timing.dt)
    let target = 1 / float64(timing.frequency)
    if loopAccumulator < target:
      let sleepSec = target - loopAccumulator
      if sleepSec > 0.001:
        SDL_DelayPrecise(uint64(sleepSec * 1000000000))
    loopAccumulator -= target
    if loopAccumulator > 0.1:
      loopAccumulator = 0.1

  # frame counter + title
  if not loopInitialized:
    loopInitialized = true
    loopHorizon = now
    loopOld = now
  timing.dt = float32(now - loopOld)
  loopOld = now
  while loopHorizon + 0.5 < now:
    loopHorizon += 0.5
    loopFps0 = loopFps1
    loopFps1 = loopFpsCount
    loopFpsCount = 0
  if loopFpsCount == 0:
    let fps = loopFps0 + loopFps1
    timing.fps = int(fps)
    let wh = windowHandle()
    if wh != nil:
      var title = windowTitle()
      if title.len == 0:
        title = $SDL_GetAppMetadataProperty(
          SDL_PROP_APP_METADATA_NAME_STRING)
      if title.len > 0:
        title.add " | "
      if fps < 10:
        title.add '0'
      title.addInt int64(fps)
      title.add " fps"
      discard SDL_SetWindowTitle(wh, toCString(title))
  inc loopFpsCount

  if pumps:
    SDL_PumpEvents()
  let count = SDL_PeepEvents(nil, 0, SDL_PEEKEVENT, SDL_EVENT_QUIT,
    SDL_EVENT_QUIT)
  result = count <= 0
