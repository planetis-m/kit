## KIT's render service: window+renderer creation, frame timing queries,
## clearing/presenting and PNG saving.

{.feature: "assumeSync".}

import std/[colors, paths, strutils]
import kit/ffi/[sdl_core, sdl_input, sdl_video, stb]
import kit/[kitapi, platform, window]
import kit/private/[sdlcheck, sdllog, timing]

type
  VsyncMode* {.pure.} = enum
    ## Renderer sync mode; ordinals equal the SDL_RENDERER_VSYNC_* values.
    Adaptive = -1
    Off = 0
    On = 1

  WindowFlag* {.pure.} = enum
    ## Window options a program can ask `openRender` for. Ordinals are the
    ## SDL_WINDOW_* bit positions, so a set converts with
    ## `cast[SDL_WindowFlags]`. The window is always resizable and
    ## transparent (KIT adds both), so those are not options.
    Fullscreen = 0
    OpenGl = 1
    Hidden = 3
    Borderless = 4
    Minimized = 6
    Maximized = 7
    MouseGrabbed = 8
    HighPixelDensity = 13
    AlwaysOnTop = 16
    Utility = 17
    KeyboardGrabbed = 20
    Vulkan = 28
    Metal = 29
    NotFocusable = 31

var renderHandlePtr: nil ptr SDL_Renderer = nil
var videoInitTried = false

proc renderHandle*(): nil ptr SDL_Renderer =
  result = renderHandlePtr

proc renderHandle*(r: nil ptr SDL_Renderer) =
  ## Set the renderer handle, as KIT code assigning render.handle does.
  renderHandlePtr = r

proc openRender*(w, h: int; area: float32; flags: set[WindowFlag] = {})
    {.raises.} =
  ## Opens the window and its renderer. Raises `Failure` when SDL can't.
  if not videoInitTried:
    videoInitTried = true
    if SDL_WasInit(SDL_INIT_VIDEO) == 0:
      if not SDL_Init(SDL_INIT_VIDEO):
        sdlFail(Failure, "openRender: " & $SDL_GetError())
  var physical = area
  if physical <= 0:
    physical = 0.85
  if physical > 5:
    physical /= 100
  let screens = displays()
  let screenW = if screens.len > 0: screens[0].width else: 0
  let screenH = if screens.len > 0: screens[0].height else: 0
  let phyw = int(float32(screenW) * physical)
  let phyh = int(float32(screenH) * physical)
  var win {.noinit.}: nil ptr SDL_Window
  var ren {.noinit.}: nil ptr SDL_Renderer
  let windowFlags =
    SDL_WINDOW_RESIZABLE or SDL_WINDOW_TRANSPARENT or
      cast[SDL_WindowFlags](flags)
  if not SDL_CreateWindowAndRenderer("", cint(phyw), cint(phyh),
      windowFlags, addr win, addr ren):
    sdlFail(Failure, "openRender: " & $SDL_GetError())
  windowHandle(win)
  renderHandle(ren)
  timing.frequency = 1
  discard SDL_SetRenderVSync(ren, 1)
  let logicalW = if w != 0: w else: phyw
  let logicalH = if h != 0: h else: phyh
  discard SDL_SetRenderLogicalPresentation(ren, cint(logicalW),
    cint(logicalH), SDL_LOGICAL_PRESENTATION_LETTERBOX)
  var vsyncValue = cint(0)
  sdlCheck(SDL_GetRenderVSync(ren, addr vsyncValue),
    "SDL_GetRenderVSync(render.handle, &vsync)")
  let fullVersion = kitVersion()
  let oneChar =
    if fullVersion.len > 0: substr(fullVersion, 0, 0) else: ""
  let rendererName = $SDL_GetRendererName(ren)
  info("Kit" & oneChar & " (renderer=" & rendererName & ", vsync=" &
    $int(vsyncValue) & ", backends=" & kitBackends() & ")")

proc renderVsync*(): int =
  var outVsync = cint(0)
  sdlCheck(SDL_GetRenderVSync(renderHandlePtr, addr outVsync),
    "SDL_GetRenderVSync(render.handle, &mode)")
  result = int(outVsync)

proc renderVsync*(n: int) =
  ## Sets the target refresh interval: 0 off, 1 on, -1 adaptive, N every
  ## Nth frame through the frame limiter, as KIT allows.
  if n >= -1:
    timing.frequency = float32(n)
    let freq = timing.frequency
    let target =
      if freq < 0: SDL_RENDERER_VSYNC_ADAPTIVE
      elif freq == 1: 1
      else: SDL_RENDERER_VSYNC_DISABLED
    discard SDL_SetRenderVSync(renderHandlePtr, target)

proc renderVsync*(mode: VsyncMode) =
  renderVsync(ord(mode))

proc renderFps*(): int =
  result = timing.fps

proc renderDelta*(): float32 =
  let dt = timing.dt
  if dt > 1:
    result = 1
  else:
    result = dt

proc clearRender*(color: Color) =
  discard SDL_SetRenderScale(renderHandlePtr, 1, 1)
  discard SDL_SetRenderDrawColor(renderHandlePtr, r(color), g(color),
    b(color), a(color))
  discard SDL_RenderClear(renderHandlePtr)

proc presentRender*() =
  discard SDL_SetRenderScale(renderHandlePtr, 1, 1)
  discard SDL_RenderPresent(renderHandlePtr)

proc renderSize*(): tuple[w, h: int] =
  var w = cint(0)
  var h = cint(0)
  discard SDL_GetWindowDisplayScale(windowHandle())
  if not SDL_GetWindowSize(windowHandle(), addr w, addr h):
    w = 0
    h = 0
  result = (int(w), int(h))

proc saveScreenshot*(filePng: Path) {.raises.} =
  ## Saves the renderer's output as a PNG. Raises `Failure` when the pixels
  ## can't be read back and `IOError` when the file can't be written.
  var file = $filePng
  let r = renderHandlePtr
  var w = cint(0)
  var h = cint(0)
  if r == nil or not SDL_GetRenderOutputSize(r, addr w, addr h):
    sdlFail(Failure, "saveScreenshot: no renderer")
  # KIT allocated a w*h*4 pixel buffer that it never used; the dead
  # allocation is dropped.
  let surface = SDL_RenderReadPixels(r, nil)
  if surface == nil:
    sdlFail(Failure, "saveScreenshot: " & $SDL_GetError())
  let rgba = SDL_ConvertSurface(surface, SDL_PIXELFORMAT_RGBA32)
  SDL_DestroySurface(surface)
  if rgba == nil:
    sdlFail(Failure, "saveScreenshot: " & $SDL_GetError())
  let ok = stbi_write_png(toCString(file), rgba.w, rgba.h, 4, rgba.pixels,
    rgba.pitch) != 0
  SDL_DestroySurface(rgba)
  if not ok:
    sdlFail(IOError, "saveScreenshot: " & file)
