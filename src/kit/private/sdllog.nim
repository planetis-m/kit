## Library diagnostics, sent to SDL's logger as KIT does with `SDL_Log`, so a
## program that redirects SDL's log output gets them. `os.log` is the
## program-facing console log with KIT's formatting; this is not.

import kit/ffi/sdl_core

proc sdlLog*(msg: string) =
  var msg = msg
  SDL_Log("%s", toCString(msg))

proc sdlFail*(code: ErrorCode; msg: string) {.raises, noreturn.} =
  ## Sets SDL's error string to `msg` and raises `code`. A raising public
  ## proc calls this, so whoever reports the error reads the step and the
  ## cause from `SDL_GetError()`.
  var msg = msg
  SDL_SetError("%s", toCString(msg))
  raise code
