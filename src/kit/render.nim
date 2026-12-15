## KIT's render service: window+renderer creation, frame timing queries,
## clearing/presenting and PNG saving.

{.feature: "assumeSync".}

import std/[colors, strutils]
import std/paths
import kit/ffi/[sdl_core, sdl_input, sdl_video, stb]
import kit/private/sdllog
import kit/[platform, window]
import kit/kitapi
import kit/private/[sdlcheck, timing]

type
  VsyncMode* {.pure.} = enum
    ## Renderer sync mode; ordinals equal the SDL_RENDERER_VSYNC_* values.
    Adaptive = -1
    Off = 0
    On = 1

  WindowFlag* {.pure.} = enum
    ## Window options a program can ask `render.open` for. Ordinals are the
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

var renderHandle: nil ptr SDL_Renderer = nil
var videoInitTried = false

proc setHandle*(r: nil ptr SDL_Renderer) =
  ## Set the renderer handle, as KIT code assigning `render.handle` does.
  renderHandle = r

proc open*(w, h: int; area: float32; flags: set[WindowFlag] = {}): bool =
  result = false
  var videoOk = true
  if not videoInitTried:
    videoInitTried = true
    if SDL_WasInit(SDL_INIT_VIDEO) == 0:
      if not SDL_Init(SDL_INIT_VIDEO):
        sdlLog(&("Couldn't initialize SDL: ", $SDL_GetError()))
        videoOk = false
  if videoOk:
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
      sdlLog(&("Couldn't create window+renderer: ", $SDL_GetError()))
      result = false
    else:
      window.setHandle(win)
      setHandle(ren)
      timing.frequency = 1
      discard SDL_SetRenderVSync(ren, 1)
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
      let rendererName = $SDL_GetRendererName(ren)
      log(&("Kit", oneChar, " (renderer=", rendererName,
        ", vsync=", int(vsyncValue), ", backends=", kitapi.backends(), ")"))
      result = true

proc vsync*(): int =
  var outVsync = cint(0)
  sdlCheck(SDL_GetRenderVSync(renderHandle, addr outVsync),
    "SDL_GetRenderVSync(render.handle, &mode)")
  result = int(outVsync)

proc vsync*(n: int): int =
  ## Sets the target refresh interval: 0 off, 1 on, -1 adaptive, N every
  ## Nth frame through the frame limiter, as KIT allows.
  if n >= -1:
    timing.frequency = float32(n)
    let freq = timing.frequency
    let target =
      if freq < 0: SDL_RENDERER_VSYNC_ADAPTIVE
      elif freq == 1: 1
      else: SDL_RENDERER_VSYNC_DISABLED
    discard SDL_SetRenderVSync(renderHandle, target)
  result = vsync()

proc vsync*(mode: VsyncMode): int =
  result = vsync(ord(mode))

proc fps*(): int =
  result = timing.fps

proc delta*(): float32 =
  let dt = timing.dt
  if dt > 1:
    result = 1
  else:
    result = dt

proc clear*(color: Color) =
  discard SDL_SetRenderScale(renderHandle, 1, 1)
  discard SDL_SetRenderDrawColor(renderHandle, r(color), g(color),
    b(color), a(color))
  discard SDL_RenderClear(renderHandle)

proc present*() =
  discard SDL_SetRenderScale(renderHandle, 1, 1)
  discard SDL_RenderPresent(renderHandle)

proc size*(): tuple[w, h: int] =
  var w = cint(0)
  var h = cint(0)
  discard SDL_GetWindowDisplayScale(window.handle())
  if not SDL_GetWindowSize(window.handle(), addr w, addr h):
    w = 0
    h = 0
  result = (int(w), int(h))

proc save*(filePng: Path): bool =
  var file = $filePng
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
          # KIT ignores stbi_write_png's result and reports success even
          # when the PNG cannot be written.
          result = stbi_write_png(toCString(file), rgba.w, rgba.h, 4,
            rgba.pixels, rgba.pitch) != 0
          SDL_DestroySurface(rgba)

proc handle*(): nil ptr SDL_Renderer =
  result = renderHandle
