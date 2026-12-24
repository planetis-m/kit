## How kit reports a failure, for programs and libraries that do the same: the
## reason stands in `SDL_GetError()` and a stdlib `ErrorCode` is raised.

import kit/ffi/sdl_core

proc fail*(code: ErrorCode; msg: string) {.raises, noreturn.} =
  ## Sets SDL's error string to `msg` and raises `code`, so whoever reports the
  ## error reads the step and the cause from `SDL_GetError()`.
  var msg = msg
  SDL_SetError("%s", toCString(msg))
  raise code
