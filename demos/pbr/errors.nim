## How the viewer's modules report a failure: kit's convention, where the raise
## site leaves the text in SDL's error string and raises an `ErrorCode`.

import kit/sdl

proc fail*(code: ErrorCode; msg: string) {.raises, noreturn.} =
  var msg = msg
  SDL_SetError("%s", toCString(msg))
  raise code
