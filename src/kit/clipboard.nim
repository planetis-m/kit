## KIT's clipboard service on SDL's clipboard functions.

import kit/ffi/sdl_core
import kit/ffi/sdl_system
import kit/dialog

proc set*(contents: string) =
  var text = contents
  let ok = SDL_SetClipboardText(toCString(text))
  sdlCheck(ok, "ok")

proc get*(): string =
  let raw = SDL_GetClipboardText()
  result = ""
  if raw != nil:
    result = $raw
    SDL_free(cast[nil pointer](raw))

proc empty*(): bool =
  # KIT returns SDL_HasClipboardText() directly.
  result = not SDL_HasClipboardText()
