## KIT's elapsed-time service, with the first call returning the absolute
## SDL_GetCurrentTime value and a module-init call to seed the clock.

{.feature: "assumeSync".}

import kit/ffi/sdl_core
import kit/dialog

var clockStart: SDL_Time = 0
var clockNow: SDL_Time = 0

proc elapsedDt(): uint64 =
  # KIT bug: the first call returns the absolute SDL_GetCurrentTime value
  # instead of a delta.
  if clockStart != 0:
    discard SDL_GetCurrentTime(addr clockNow)
    result = cast[uint64](clockNow - clockStart)
  else:
    let ok = SDL_GetCurrentTime(addr clockStart)
    sdlCheck(ok, "SDL_GetCurrentTime(t+0)")
    result = cast[uint64](clockStart)

proc ns*(): uint64 =
  result = elapsedDt()

proc us*(): uint64 =
  result = ns() div 1000'u64

proc ms*(): float64 =
  result = float64(ns()) / 1e6'f64

proc ss*(): float64 =
  result = float64(ns()) / 1e9'f64

proc mm*(): float64 =
  result = float64(int(ss() / 60.0'f64) mod 60)

proc hh*(): float64 =
  result = float64(int(ss() / 3600.0'f64) mod 24)

discard ns()
