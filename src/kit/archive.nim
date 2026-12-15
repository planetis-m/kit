## KIT's archive service: files in SDL's title storage, filtered, sorted and
## without hidden entries or directories.

{.feature: "assumeSync".}

import std/[algorithm, strutils]
import std/paths
import kit/ffi/sdl_core
import kit/private/sdllog
import kit/ffi/sdl_system
import kit/strings

var storage: StoragePtr = nil

proc dir*(filter = "*"): seq[Path] =
  ## Files in title storage whose path matches `filter` (`*` and `?`, case
  ## ignored). A filter containing `**` also searches subdirectories.
  result = @[]
  if storage == nil:
    storage = SDL_OpenTitleStorage(nil, 0)
    if storage == nil:
      sdlLog(&("Unable to open storage ", $SDL_GetError()))
      return
  let pattern: nil cstring = if "**" in filter: nil else: "*"
  var count = cint(0)
  let entries = SDL_GlobStorageDirectory(storage, "", pattern, 0, addr count)
  if entries == nil:
    return
  for i in 0 ..< int(count):
    let entry = cast[cstring](entries[i])
    let name = $entry
    if not name.startsWith(".") and match(name, filter, ignoreCase = true):
      var info {.noinit.}: SDL_PathInfo
      if not SDL_GetStoragePathInfo(storage, entry, addr info):
        sdlLog(&("GetStoragePathInfo failed (", name, "): ",
          $SDL_GetError()))
      elif info.`type` != SDL_PATHTYPE_DIRECTORY:
        result.add path(name)
  SDL_free(cast[nil pointer](entries))
  sort(result, proc (a, b: Path): int = cmpIgnoreCase($a, $b))
