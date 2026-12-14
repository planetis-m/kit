## KIT's archive service: files in SDL's title storage, filtered, sorted and
## without hidden entries or directories.

{.feature: "assumeSync".}

import std/[algorithm, strutils]
import kit/ffi/sdl_core
import kit/ffi/sdl_system
import kit/strings

var storage: StoragePtr = nil

proc cmpStri(x, y: string): int =
  result = cmpIgnoreCase(x, y)

proc listDir(filter: string; useFilter: bool): seq[string] =
  result = @[]
  if storage == nil:
    storage = SDL_OpenTitleStorage(nil, 0'u32)
    if storage == nil:
      let err = SDL_GetError()
      if err == nil:
        SDL_Log("Unable to open storage %s", "")
      else:
        SDL_Log("Unable to open storage %s", err)
  if storage != nil:
    var pattern: nil cstring = "*"
    if useFilter and filter.find("**") >= 0:
      pattern = nil
    var results = SDL_GlobStorageDirectory(storage, "", pattern, 0'u32, nil)
    if results != nil:
      var i = 0
      while results[i] != nil:
        let entry = $cast[cstring](results[i])
        let hidden = entry.len > 0 and entry[0] == '.'
        let filtered = useFilter and not strings.matchi(entry, filter)
        if not hidden and not filtered:
          var entryBuf = entry
          let entryC = toCString(entryBuf)
          var info {.noinit.}: SDL_PathInfo
          if not SDL_GetStoragePathInfo(storage, entryC, addr info):
            let err = SDL_GetError()
            if err == nil:
              SDL_Log("GetStoragePathInfo failed (%s): %s", entryC, "")
            else:
              SDL_Log("GetStoragePathInfo failed (%s): %s", entryC, err)
          elif info.`type` != SDL_PATHTYPE_DIRECTORY:
            result.add entry
        inc i
      SDL_free(cast[nil pointer](results))
    sort(result, cmpStri)

proc dir*(): seq[string] =
  result = listDir("", false)

proc dir*(filter: string): seq[string] =
  result = listDir(filter, true)
