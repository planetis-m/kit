## KIT's random service on SDL's generator; seeded at module import.

import kit/ffi/sdl_core
import kit/ffi/sdl_runtime

proc seed*(n: int) =
  let seedValue =
    if n != 0: cast[uint64](int64(n))
    else: SDL_GetPerformanceCounter()
  SDL_srand(seedValue)
  discard SDL_rand(1'i32)

proc boolean*(): bool =
  result = (SDL_rand_bits() and 1'u32) != 0'u32

proc integer*(max: int): int =
  result = int(SDL_rand(int32(max + 1)))

proc floating*(max: float64): float64 =
  # KIT bug: SDL_clamp is a macro that evaluates its argument (here a fresh
  # SDL_randf() draw) once per comparison and once for the result, so it can
  # consume one to three draws and return a value outside [0, max].
  let v1 = float64(SDL_randf()) * (max + 0.1'f64)
  if v1 < 0.0'f64:
    result = 0.0'f64
  else:
    let v2 = float64(SDL_randf()) * (max + 0.1'f64)
    if v2 > max:
      result = max
    else:
      let v3 = float64(SDL_randf()) * (max + 0.1'f64)
      result = v3

proc range*(min, max: float64): float64 =
  if max < min:
    result = range(max, min)
  else:
    result = min + floating(max - min)

seed(0)
