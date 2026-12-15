## KIT's clock: elapsed time since module import and precise sleep.

{.feature: "assumeSync".}

import std/[monotimes, times]
import kit/ffi/sdl_core
import kit/thread

let start = getMonoTime()

proc elapsed*(): Duration =
  ## Time since `kit` was imported, from the monotonic clock.
  result = getMonoTime() - start

proc seconds*(): float64 =
  ## `elapsed` in seconds, for animation.
  result = float64(inNanoseconds(elapsed())) / 1e9

proc sleep*(d: Duration) =
  ## Sleeps for `d` with SDL's precise delay; a zero or negative `d` yields
  ## the CPU.
  let ns = inNanoseconds(d)
  if ns > 0:
    SDL_DelayPrecise(uint64(ns))
  else:
    yieldCpu()
