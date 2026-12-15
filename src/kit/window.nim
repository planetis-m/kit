## KIT's window service: each setter applies only for a valid argument and
## syncs the window; the readers query SDL state.

{.feature: "assumeSync".}

import std/paths
import kit/ffi/[sdl_core, sdl_input, sdl_video]
import kit/types

type
  WindowState* {.pure.} = enum
    Restored
    Minimized
    Maximized

var windowHandle: nil ptr SDL_Window = nil
var flashLast = false

proc setHandle*(w: nil ptr SDL_Window) =
  ## Internal: `render.open` stores the window it creates with the renderer.
  windowHandle = w

proc handle*(): nil ptr SDL_Window =
  result = windowHandle

proc icon*(pngfile: Path): Path =
  var file = $pngfile
  let icon = SDL_LoadPNG(toCString(file))
  if icon != nil:
    discard SDL_SetWindowIcon(windowHandle, icon)
    discard SDL_SyncWindow(windowHandle)
    # KIT frees the SDL_Surface with SDL_free instead of SDL_DestroySurface.
    SDL_DestroySurface(icon)
  result = pngfile

proc title*(): string =
  result = $SDL_GetWindowTitle(windowHandle)

proc title*(s: string): string =
  var s = s
  discard SDL_SetWindowTitle(windowHandle, toCString(s))
  discard SDL_SyncWindow(windowHandle)
  result = title()

proc show*(): bool =
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_HIDDEN) == 0

proc show*(on: bool): bool =
  if on:
    discard SDL_ShowWindow(windowHandle)
  else:
    discard SDL_HideWindow(windowHandle)
  discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_HIDDEN) == 0

proc ontop*(): bool =
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_ALWAYS_ON_TOP) != 0

proc ontop*(on: bool): bool =
  discard SDL_SetWindowAlwaysOnTop(windowHandle, on)
  discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_ALWAYS_ON_TOP) != 0

proc flash*(): bool =
  result = flashLast

proc flash*(on: bool): bool =
  if on:
    # KIT ignores `on` and always starts a flash, even for on == 0.
    let flags = SDL_GetWindowFlags(windowHandle)
    let operation: SDL_FlashOperation =
      if (flags and SDL_WINDOW_MINIMIZED) != 0: SDL_FLASH_UNTIL_FOCUSED
      else: SDL_FLASH_BRIEFLY
    flashLast = true
    discard SDL_FlashWindow(windowHandle, operation)
  else:
    flashLast = false
    discard SDL_FlashWindow(windowHandle, SDL_FLASH_CANCEL)
  discard SDL_SyncWindow(windowHandle)
  result = flashLast

proc confined*(): bool =
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_MOUSE_GRABBED) != 0

proc confined*(on: bool): bool =
  discard SDL_SetWindowMouseGrab(windowHandle, on)
  discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_MOUSE_GRABBED) != 0

proc decorated*(): bool =
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_BORDERLESS) == 0

proc decorated*(on: bool): bool =
  discard SDL_SetWindowBordered(windowHandle, on)
  discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_BORDERLESS) == 0

proc resizable*(): bool =
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_RESIZABLE) != 0

proc resizable*(on: bool): bool =
  discard SDL_SetWindowResizable(windowHandle, on)
  discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_RESIZABLE) != 0

proc fullscreen*(): bool =
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_FULLSCREEN) != 0

proc fullscreen*(on: bool): bool =
  discard SDL_SetWindowFullscreen(windowHandle, on)
  discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_FULLSCREEN) != 0

proc alpha*(): float32 =
  result = SDL_GetWindowOpacity(windowHandle)

proc alpha*(percent: float32): float32 =
  if percent >= 0 and percent <= 1:
    discard SDL_SetWindowOpacity(windowHandle, percent)
    discard SDL_SyncWindow(windowHandle)
  result = SDL_GetWindowOpacity(windowHandle)

proc progress*(): float32 =
  result = SDL_GetWindowProgressValue(windowHandle)

proc progress*(percent: float32): float32 =
  if percent >= 0 and percent <= 1:
    let state =
      if percent <= 0: SDL_PROGRESS_STATE_INDETERMINATE
      elif percent < 1: SDL_PROGRESS_STATE_NORMAL
      else: SDL_PROGRESS_STATE_NONE
    discard SDL_SetWindowProgressState(windowHandle, state)
    discard SDL_SetWindowProgressValue(windowHandle, percent)
    discard SDL_SyncWindow(windowHandle)
  result = SDL_GetWindowProgressValue(windowHandle)

proc aspect*(): float32 =
  var x = cint(0)
  var y = cint(0)
  discard SDL_GetWindowSize(windowHandle, addr x, addr y)
  let divisor = y + (if y == 0: 1'i32 else: 0'i32)
  result = float32(x) / float32(divisor)

proc aspect*(minRatio, maxRatio: float32) =
  if minRatio >= 0 and maxRatio >= 0:
    discard SDL_SetWindowAspectRatio(windowHandle, minRatio, maxRatio)
    discard SDL_SyncWindow(windowHandle)

proc position*(): Float2 =
  var wx = cint(0)
  var wy = cint(0)
  discard SDL_GetWindowPosition(windowHandle, addr wx, addr wy)
  result = float2(wx, wy)

proc position*(x, y: int): Float2 =
  if x >= 0 and y >= 0:
    discard SDL_SetWindowPosition(windowHandle, cint(x), cint(y))
    discard SDL_SyncWindow(windowHandle)
  result = position()

proc size*(): Float2 =
  var ww = cint(0)
  var wh = cint(0)
  discard SDL_GetWindowSize(windowHandle, addr ww, addr wh)
  result = float2(ww, wh)

proc size*(w, h: int): Float2 =
  if w > 0 and h > 0:
    discard SDL_SetWindowSize(windowHandle, cint(w), cint(h))
    discard SDL_SyncWindow(windowHandle)
  result = size()

proc maximize*(): WindowState =
  discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  if (flags and SDL_WINDOW_MINIMIZED) != 0:
    result = Minimized
  elif (flags and SDL_WINDOW_MAXIMIZED) != 0:
    result = Maximized
  else:
    result = Restored

proc maximize*(state: WindowState) =
  case state
  of Maximized:
    discard SDL_MaximizeWindow(windowHandle)
  of Restored:
    discard SDL_RestoreWindow(windowHandle)
  of Minimized:
    discard SDL_MinimizeWindow(windowHandle)
  discard SDL_RaiseWindow(windowHandle)
  discard SDL_SyncWindow(windowHandle)
