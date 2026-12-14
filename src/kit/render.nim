## KIT's render service: window+renderer creation, frame timing state shared
## with `kitapi`, clearing/presenting, queries and PNG saving.

{.feature: "assumeSync".}

import std/strutils
import kit/ffi/[sdl_core, sdl_input, sdl_video, stb]
import kit/[color as colors, dialog, display, os, types, window]
import "kit/kitapi" {.cyclic.}

var renderHandle: nil ptr SDL_Renderer = nil
var kitFps = 0
var kitDt = 0.0'f32
var kitFrequency = 0.0'f32
var videoInitTried = false

# Frame-timing state shared with kitapi.kit.loop.
proc timingFrequency*(): float32 =
  result = kitFrequency

proc setTimingFrequency*(v: float32) =
  kitFrequency = v

proc timingDt*(): float32 =
  result = kitDt

proc setTimingDt*(v: float32) =
  kitDt = v

proc setTimingFps*(v: int) =
  kitFps = v

proc open*(w, h: int; area: float32; flags: uint64): bool =
  result = false
  var videoOk = true
  if not videoInitTried:
    videoInitTried = true
    if SDL_WasInit(SDL_INIT_VIDEO) == 0'u32:
      if not SDL_Init(SDL_INIT_VIDEO):
        SDL_Log("Couldn't initialize SDL: %s", SDL_GetError())
        videoOk = false
  if videoOk:
    var physical = area
    if physical <= 0.0'f32:
      physical = 0.85'f32
    if physical > 5.0'f32:
      physical /= 100.0'f32
    let phyw = int(float32(display.width(0)) * physical)
    let phyh = int(float32(display.height(0)) * physical)
    var win {.noinit.}: nil ptr SDL_Window
    var ren {.noinit.}: nil ptr SDL_Renderer
    let windowFlags =
      SDL_WINDOW_RESIZABLE or SDL_WINDOW_TRANSPARENT or flags
    if not SDL_CreateWindowAndRenderer("", cint(phyw), cint(phyh),
        windowFlags, addr win, addr ren):
      SDL_Log("Couldn't create window+renderer: %s", SDL_GetError())
      result = false
    else:
      window.setHandle(win)
      renderHandle = ren
      kitFrequency = 1.0'f32
      discard SDL_SetRenderVSync(ren, 1'i32)
      let logicalW = if w != 0: w else: phyw
      let logicalH = if h != 0: h else: phyh
      discard SDL_SetRenderLogicalPresentation(ren, cint(logicalW),
        cint(logicalH), SDL_LOGICAL_PRESENTATION_LETTERBOX)
      var vsyncValue = cint(0)
      sdlCheck(SDL_GetRenderVSync(ren, addr vsyncValue),
        "SDL_GetRenderVSync(render.handle, &vsync)")
      let fullVersion = kitapi.version()
      let oneChar =
        if fullVersion.len > 0: substr(fullVersion, 0, 0) else: ""
      let namePtr = SDL_GetRendererName(ren)
      let rendererName = if namePtr == nil: "" else: $namePtr
      os.log(&(" \x08\x06Kit", oneChar, "\x07 (renderer=", rendererName,
        ", vsync=", int(vsyncValue), ", backends=", kitapi.backends(), ")"))
      result = true

proc vsync*(mode = -2): int =
  var outVsync = cint(mode)
  if mode >= -1:
    kitFrequency = float32(mode)
    let target =
      if kitFrequency < 0.0'f32: SDL_RENDERER_VSYNC_ADAPTIVE
      elif kitFrequency == 1.0'f32: 1'i32
      else: SDL_RENDERER_VSYNC_DISABLED
    discard SDL_SetRenderVSync(renderHandle, target)
  sdlCheck(SDL_GetRenderVSync(renderHandle, addr outVsync),
    "SDL_GetRenderVSync(render.handle, &mode)")
  result = int(outVsync)

proc fps*(): int =
  result = kitFps

proc delta*(): float32 =
  if kitDt > 1.0'f32:
    result = 1.0'f32
  else:
    result = kitDt

proc clear*(color: uint32) =
  discard SDL_SetRenderScale(renderHandle, 1.0'f32, 1.0'f32)
  discard SDL_SetRenderDrawColor(renderHandle, colors.r(color),
    colors.g(color), colors.b(color), colors.a(color))
  discard SDL_RenderClear(renderHandle)

proc present*() =
  discard SDL_SetRenderScale(renderHandle, 1.0'f32, 1.0'f32)
  discard SDL_RenderPresent(renderHandle)

proc size*(): Float2 =
  var w = cint(0)
  var h = cint(0)
  discard SDL_GetWindowDisplayScale(window.handle())
  if not SDL_GetWindowSize(window.handle(), addr w, addr h):
    w = 0'i32
    h = 0'i32
  result = float2(w, h)

proc save*(filePng: string): bool =
  result = false
  let r = renderHandle
  if r != nil:
    var w = cint(0)
    var h = cint(0)
    if SDL_GetRenderOutputSize(r, addr w, addr h):
      # KIT allocated a w*h*4 pixel buffer that it never used; the dead
      # allocation is dropped.
      let surface = SDL_RenderReadPixels(r, nil)
      if surface != nil:
        let rgba = SDL_ConvertSurface(surface, SDL_PIXELFORMAT_RGBA32)
        SDL_DestroySurface(surface)
        if rgba != nil:
          var path = filePng
          # KIT bug: ignores stbi_write_png's return value and reports
          # success even when the PNG cannot be written.
          discard stbi_write_png(toCString(path), rgba.w, rgba.h, 4'i32,
            rgba.pixels, rgba.pitch)
          SDL_DestroySurface(rgba)
          result = true

proc handle*(): nil ptr SDL_Renderer =
  result = renderHandle
