## KIT's display service over SDL3 display queries. Monitor 0 is the primary
## display; other indices select from the cached SDL display list.

{.feature: "assumeSync".}

import kit/ffi/[sdl_core, sdl_video]
import kit/types

var displayIds: nil ptr SDL_DisplayID = nil
var displayIdCount = 0

proc displayId(index: int): SDL_DisplayID =
  if displayIds == nil:
    var count = cint(0)
    displayIds = SDL_GetDisplays(addr count)
    displayIdCount = int(count)
  var idx = index
  let divisor = displayIdCount + (if displayIdCount == 0: 1 else: 0)
  while idx < 0:
    idx += divisor
  if idx == 0:
    result = SDL_GetPrimaryDisplay()
  else:
    if displayIds == nil:
      # KIT dereferences the NULL display list here (undefined); fall back
      # to the primary display instead of crashing.
      result = SDL_GetPrimaryDisplay()
    else:
      let ids = cast[ptr UncheckedArray[SDL_DisplayID]](displayIds)
      result = ids[idx mod divisor]

func bitsPerPixel(format: SDL_PixelFormat): cint =
  let fourcc = format != 0'u32 and ((format shr 28) and 0x0F'u32) != 1'u32
  if fourcc:
    result = 0'i32
  else:
    result = cint((format shr 8) and 0xFF'u32)

proc count*(): int =
  var n = cint(0)
  let ids = SDL_GetDisplays(addr n)
  if ids != nil:
    SDL_free(cast[nil pointer](ids))
  result = int(n)

proc name*(monitor: int): string =
  let p = SDL_GetDisplayName(displayId(monitor))
  if p == nil:
    result = ""
  else:
    result = $p

proc width*(monitor: int): int =
  let mode = SDL_GetDesktopDisplayMode(displayId(monitor))
  if mode == nil:
    result = 0
  else:
    result = int(mode.w)

proc height*(monitor: int): int =
  let mode = SDL_GetDesktopDisplayMode(displayId(monitor))
  if mode == nil:
    result = 0
  else:
    result = int(mode.h)

proc bpp*(monitor: int): int =
  let mode = SDL_GetDesktopDisplayMode(displayId(monitor))
  if mode == nil:
    result = 0
  else:
    result = int(bitsPerPixel(mode.format))

proc hz*(monitor: int): float32 =
  let mode = SDL_GetDesktopDisplayMode(displayId(monitor))
  if mode == nil:
    result = 0.0'f32
  else:
    result = mode.refresh_rate

proc scale*(monitor: int): float32 =
  result = SDL_GetDisplayContentScale(displayId(monitor))

proc dpi*(monitor: int): float32 =
  result = scale(monitor) * 160.0'f32

proc workarea*(monitor: int): Float4 =
  var rect {.noinit.}: SDL_Rect
  if SDL_GetDisplayUsableBounds(displayId(monitor), addr rect):
    result = float4(rect.x, rect.y, rect.w, rect.h)
  else:
    result = float4(0, 0, 0, 0)
