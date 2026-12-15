## KIT's folder service: user folders, base path, working directory and
## per-application storage.

import std/os as stdos
import kit/ffi/sdl_core
import kit/ffi/sdl_runtime
import kit/ffi/sdl_system

proc userFolder(folder: SDL_Folder): string =
  let path = SDL_GetUserFolder(folder)
  result = if path == nil: "" else: $path

proc home*(): string =
  result = userFolder(SDL_FOLDER_HOME)

proc desktop*(): string =
  result = userFolder(SDL_FOLDER_DESKTOP)

proc documents*(): string =
  result = userFolder(SDL_FOLDER_DOCUMENTS)

proc downloads*(): string =
  result = userFolder(SDL_FOLDER_DOWNLOADS)

proc music*(): string =
  result = userFolder(SDL_FOLDER_MUSIC)

proc pictures*(): string =
  result = userFolder(SDL_FOLDER_PICTURES)

proc shared*(): string =
  result = userFolder(SDL_FOLDER_PUBLICSHARE)

proc savedgames*(): string =
  result = userFolder(SDL_FOLDER_SAVEDGAMES)

proc screenshots*(): string =
  result = userFolder(SDL_FOLDER_SCREENSHOTS)

proc templates*(): string =
  result = userFolder(SDL_FOLDER_TEMPLATES)

proc videos*(): string =
  result = userFolder(SDL_FOLDER_VIDEOS)

proc working*(): string =
  result = ""
  try:
    result = stdos.getCurrentDir()
    stdos.normalizePathEnd(result, trailingSep = true)
  except ErrorCode as e:
    discard e
    result = ""

proc install*(): string =
  result = stdos.getAppDir()
  stdos.normalizePathEnd(result, trailingSep = true)

proc storage*(company, appname: string): string =
  var org = company
  var app = appname
  let path = SDL_GetPrefPath(toCString(org), toCString(app))
  result = ""
  if path != nil:
    result = $cast[cstring](path)
    SDL_free(path)
