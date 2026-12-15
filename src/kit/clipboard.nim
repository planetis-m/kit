## KIT's clipboard service on SDL's clipboard functions.

import kit/ffi/sdl_core
import kit/ffi/sdl_system
import kit/private/sdlcheck

proc set*(contents: string) =
  var contents = contents
  let ok = SDL_SetClipboardText(toCString(contents))
  sdlCheck(ok, "ok")

proc get*(): string =
  let raw = SDL_GetClipboardText()
  result = $raw
  SDL_free(cast[nil pointer](raw))

proc empty*(): bool =
  # KIT returns SDL_HasClipboardText() directly.
  result = not SDL_HasClipboardText()
