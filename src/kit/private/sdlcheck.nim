## KIT's `SDL_CHECK` for library code: in debug builds a failed call shows
## the KIT "Fatal" prompt with the expression, SDL's error and the trace; in
## release builds it does nothing.

import kit/ffi/sdl_core
import kit/[dialog, trace]

proc sdlCheck*(ok: bool; expr: string) =
  when not (defined(release) or defined(danger)):
    if not ok:
      discard prompt("Fatal", expr & "\n" & $SDL_GetError() & "\n\n" &
        trace(16), 1, "Ok")
