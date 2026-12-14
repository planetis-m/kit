## KIT's assert service: SDL assertions plus a breakpoint helper.

import kit/ffi/sdl_runtime

proc enabled*(): bool =
  # KIT tests whether SDL_assert evaluates its argument. SDL_assert is a C
  # statement macro bound as a proc, so its argument is evaluated before the
  # call; report the SDL_ASSERT_LEVEL decision made in sdl_runtime.
  when defined(release) or defined(danger):
    result = false
  else:
    result = true

proc debug*(expr: bool): bool =
  SDL_assert(expr)
  result = expr

proc release*(expr: bool): bool =
  SDL_assert_release(expr)
  result = expr

proc breakpoint*() =
  cAbort()
