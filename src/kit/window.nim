## KIT's window service: each setter applies only for a valid argument,
## syncs the window, and returns the queried state.

{.feature: "assumeSync".}

import kit/ffi/[sdl_core, sdl_input, sdl_video]
import kit/types

var windowHandle: nil ptr SDL_Window = nil
var flashLast = 0

proc setHandle*(w: nil ptr SDL_Window) =
  ## Internal: `render.open` stores the window it creates with the renderer.
  windowHandle = w

proc handle*(): nil ptr SDL_Window =
  result = windowHandle

proc icon*(pngfile: string): string =
  var file = pngfile
  let icon = SDL_LoadPNG(toCString(file))
  if icon != nil:
    discard SDL_SetWindowIcon(windowHandle, icon)
    discard SDL_SyncWindow(windowHandle)
    # KIT bug: frees the SDL_Surface with SDL_free instead of
    # SDL_DestroySurface.
    SDL_free(cast[nil pointer](icon))
  result = pngfile

proc title*(): string =
  let p = SDL_GetWindowTitle(windowHandle)
  if p == nil:
    result = ""
  else:
    result = $p

proc title*(s: string): string =
  var value = s
  discard SDL_SetWindowTitle(windowHandle, toCString(value))
  discard SDL_SyncWindow(windowHandle)
  result = title()

proc show*(on = -1): bool =
  if on >= 0 and on <= 1:
    if on != 0:
      discard SDL_ShowWindow(windowHandle)
    else:
      discard SDL_HideWindow(windowHandle)
    discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_HIDDEN) == 0'u64

proc ontop*(on = -1): bool =
  if on >= 0 and on <= 1:
    discard SDL_SetWindowAlwaysOnTop(windowHandle, on != 0)
    discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_ALWAYS_ON_TOP) != 0'u64

proc flash*(on = -1): bool =
  if on >= 0 and on <= 1:
    # KIT bug: ignores `on` (for any valid 0/1 argument it always flashes,
    # briefly or until focused) and stores the flash operation in `last`.
    let flags = SDL_GetWindowFlags(windowHandle)
    if (flags and SDL_WINDOW_MINIMIZED) != 0'u64:
      flashLast = int(SDL_FLASH_UNTIL_FOCUSED)
    else:
      flashLast = int(SDL_FLASH_BRIEFLY)
    let operation = cast[SDL_FlashOperation](uint32(flashLast))
    discard SDL_FlashWindow(windowHandle, operation)
    discard SDL_SyncWindow(windowHandle)
  result = flashLast != 0

proc confined*(on = -1): bool =
  if on >= 0 and on <= 1:
    discard SDL_SetWindowMouseGrab(windowHandle, on != 0)
    discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_MOUSE_GRABBED) != 0'u64

proc decorated*(on = -1): bool =
  if on >= 0 and on <= 1:
    discard SDL_SetWindowBordered(windowHandle, on != 0)
    discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_BORDERLESS) == 0'u64

proc resizable*(on = -1): bool =
  if on >= 0 and on <= 1:
    discard SDL_SetWindowResizable(windowHandle, on != 0)
    discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_RESIZABLE) != 0'u64

proc fullscreen*(on = -1): bool =
  if on >= 0 and on <= 1:
    discard SDL_SetWindowFullscreen(windowHandle, on != 0)
    discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  result = (flags and SDL_WINDOW_FULLSCREEN) != 0'u64

proc alpha*(percent = -1'f32): float32 =
  if percent >= 0.0'f32 and percent <= 1.0'f32:
    discard SDL_SetWindowOpacity(windowHandle, percent)
    discard SDL_SyncWindow(windowHandle)
  result = SDL_GetWindowOpacity(windowHandle)

proc progress*(percent = -1'f32): float32 =
  if percent >= 0.0'f32 and percent <= 1.0'f32:
    let state =
      if percent <= 0.0'f32: SDL_PROGRESS_STATE_INDETERMINATE
      elif percent < 1.0'f32: SDL_PROGRESS_STATE_NORMAL
      else: SDL_PROGRESS_STATE_NONE
    discard SDL_SetWindowProgressState(windowHandle, state)
    discard SDL_SetWindowProgressValue(windowHandle, percent)
    discard SDL_SyncWindow(windowHandle)
  result = SDL_GetWindowProgressValue(windowHandle)

proc aspect*(minRatio = -1'f32; maxRatio = -1'f32): float32 =
  if minRatio >= 0.0'f32 and maxRatio >= 0.0'f32:
    discard SDL_SetWindowAspectRatio(windowHandle, minRatio, maxRatio)
    discard SDL_SyncWindow(windowHandle)
  var x = cint(0)
  var y = cint(0)
  discard SDL_GetWindowSize(windowHandle, addr x, addr y)
  let divisor = y + (if y == 0'i32: 1'i32 else: 0'i32)
  result = float32(x) / float32(divisor)

proc position*(x = -1; y = -1): Float2 =
  if x >= 0 and y >= 0:
    discard SDL_SetWindowPosition(windowHandle, cint(x), cint(y))
    discard SDL_SyncWindow(windowHandle)
  var wx = cint(x)
  var wy = cint(y)
  discard SDL_GetWindowPosition(windowHandle, addr wx, addr wy)
  result = float2(wx, wy)

proc size*(w = 0; h = 0): Float2 =
  if w > 0 and h > 0:
    discard SDL_SetWindowSize(windowHandle, cint(w), cint(h))
    discard SDL_SyncWindow(windowHandle)
  var ww = cint(w)
  var wh = cint(h)
  discard SDL_GetWindowSize(windowHandle, addr ww, addr wh)
  result = float2(ww, wh)

proc maximize*(sz = -1'f32): float32 =
  if sz >= 0.0'f32 and sz <= 1.0'f32:
    if sz >= 1.0'f32:
      discard SDL_MaximizeWindow(windowHandle)
    elif sz > 0.0'f32:
      discard SDL_RestoreWindow(windowHandle)
    else:
      discard SDL_MinimizeWindow(windowHandle)
    discard SDL_RaiseWindow(windowHandle)
  discard SDL_SyncWindow(windowHandle)
  let flags = SDL_GetWindowFlags(windowHandle)
  if (flags and SDL_WINDOW_MINIMIZED) != 0'u64:
    result = 0.0'f32
  elif (flags and SDL_WINDOW_MAXIMIZED) != 0'u64:
    result = 1.0'f32
  else:
    result = 0.5'f32
