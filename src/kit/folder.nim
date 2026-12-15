## KIT's folder service: user folders, base path and per-application storage.
## Home, config, data, cache and temp come from `std/appdirs`, re-exported.

import std/appdirs
import std/paths
import std/os as stdos
import kit/ffi/sdl_core
import kit/ffi/sdl_runtime
import kit/ffi/sdl_system

export appdirs

proc userFolder(folder: SDL_Folder): Path =
  result = path($SDL_GetUserFolder(folder))
  result.normalizePathEnd(trailingSep = false)

proc desktop*(): Path =
  result = userFolder(SDL_FOLDER_DESKTOP)

proc documents*(): Path =
  result = userFolder(SDL_FOLDER_DOCUMENTS)

proc downloads*(): Path =
  result = userFolder(SDL_FOLDER_DOWNLOADS)

proc music*(): Path =
  result = userFolder(SDL_FOLDER_MUSIC)

proc pictures*(): Path =
  result = userFolder(SDL_FOLDER_PICTURES)

proc shared*(): Path =
  result = userFolder(SDL_FOLDER_PUBLICSHARE)

proc savedgames*(): Path =
  result = userFolder(SDL_FOLDER_SAVEDGAMES)

proc screenshots*(): Path =
  result = userFolder(SDL_FOLDER_SCREENSHOTS)

proc templates*(): Path =
  result = userFolder(SDL_FOLDER_TEMPLATES)

proc videos*(): Path =
  result = userFolder(SDL_FOLDER_VIDEOS)

proc install*(): Path =
  # GAP: std/os getAppDir returns a string path, because it has no Path
  # result yet; see docs/bugs/std-path-overloads.md.
  result = path(stdos.getAppDir())
  result.normalizePathEnd(trailingSep = false)

proc storage*(company, appname: string): Path =
  var company = company
  var appname = appname
  let pref = SDL_GetPrefPath(toCString(company), toCString(appname))
  result = path($cast[cstring](pref))
  SDL_free(pref)
  result.normalizePathEnd(trailingSep = false)
