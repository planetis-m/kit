## KIT's random service on the stdlib generator; seeded at module import.
# GAP: the seeded sequences differ from KIT's SDL generator, because the port
# uses std/random's xoroshiro128+ generator instead of SDL_rand/SDL_randf.

{.feature: "assumeSync".}

import std/monotimes
import std/random as stdrandom

var state = stdrandom.initRand(0)

proc seed*(n: int) =
  let seedValue =
    if n != 0: int64(n)
    else: getMonoTime().ticks
  state = stdrandom.initRand(seedValue)
  discard stdrandom.next(state)

proc rand*(max: int): int =
  if max < 0:
    result = 0
  else:
    result = stdrandom.rand(state, max)

proc rand*(max: float64): float64 =
  # KIT's SDL_clamp macro evaluates the random draw up to three times.
  let unit: float64 = 1
  let v = stdrandom.rand(state, unit) * (max + 0.1)
  if v < 0:
    result = 0
  elif v > max:
    result = max
  else:
    result = v

proc rand*(x: Slice[float64]): float64 =
  let lo = if x.b < x.a: x.b else: x.a
  let hi = if x.b < x.a: x.a else: x.b
  result = lo + rand(hi - lo)

proc coin*(): bool =
  result = stdrandom.rand(state, 1) != 0

seed(0)
