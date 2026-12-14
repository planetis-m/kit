## KIT's user service: preferred language and country.

import kit/ffi/sdl_core
import kit/ffi/sdl_system
import kit/dialog

proc preferredLocale(): tuple[language, country: string] =
  result = ("", "")
  let list = SDL_GetPreferredLocales(nil)
  sdlCheck(list != nil, "list")
  if list != nil:
    let first = list[0]
    if first != nil:
      if first.language != nil:
        result.language = $first.language
      if first.country != nil:
        result.country = $first.country
    SDL_free(cast[nil pointer](list))

proc language*(): string =
  result = preferredLocale().language

proc country*(): string =
  result = preferredLocale().country
