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

proc boolean*(): bool =
  result = stdrandom.rand(state, 1) != 0

proc integer*(max: int): int =
  if max < 0:
    result = 0
  else:
    result = stdrandom.rand(state, max)

proc floating*(max: float64): float64 =
  # KIT bug: SDL_clamp is a macro that evaluates its argument (here a fresh
  # SDL_randf() draw) once per comparison and once for the result, so it can
  # consume one to three draws and return a value outside [0, max].
  let unit: float64 = 1
  let v1 = stdrandom.rand(state, unit) * (max + 0.1)
  if v1 < 0:
    result = 0
  else:
    let v2 = stdrandom.rand(state, unit) * (max + 0.1)
    if v2 > max:
      result = max
    else:
      let v3 = stdrandom.rand(state, unit) * (max + 0.1)
      result = v3

proc range*(min, max: float64): float64 =
  if max < min:
    result = range(max, min)
  else:
    result = min + floating(max - min)

seed(0)
