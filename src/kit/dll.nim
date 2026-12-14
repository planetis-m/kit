## KIT's dynamic library service: shared objects cached per file name.

{.feature: "assumeSync".}

import std/tables
import kit/ffi/sdl_system

var dlls = initTable[string, SharedObjectPtr]()

proc load*(file, name: string): pointer =
  result = cast[pointer](nil)
  var lib: SharedObjectPtr = nil
  if dlls.hasKey(file):
    lib = dlls.getOrDefault(file)
  else:
    var fileC = file
    lib = SDL_LoadObject(toCString(fileC))
    dlls[file] = lib
  if lib != nil:
    var nameC = name
    let sym = SDL_LoadFunction(lib, toCString(nameC))
    if sym != nil:
      result = cast[pointer](sym)

proc unload*(file: string) =
  if dlls.hasKey(file):
    let lib = dlls.getOrDefault(file)
    SDL_UnloadObject(lib)
    # KIT bug: unload keeps the cache entry with a nil handle, so a later
    # load of the same file finds the entry and never reloads the library.
    dlls[file] = nil
