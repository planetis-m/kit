## KIT's sleep service; a non-positive delay yields the CPU.

import kit/ffi/sdl_core
import kit/thread

proc ns*(n: float64) =
  if n > 0.0'f64:
    SDL_DelayNS(uint64(n))
  else:
    yieldCpu()

proc us*(u: float64) =
  ns(u * 1000.0'f64)

proc ms*(m: float64) =
  us(m * 1000.0'f64)

proc ss*(s: float64) =
  ms(s * 1000.0'f64)
