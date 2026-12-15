## KIT's dynamic library service: shared objects cached per file name.

{.feature: "assumeSync".}

import std/dynlib
import std/tables
import std/paths

var dlls = initTable[Path, LibHandle]()

proc load*(file: Path; name: string): nil pointer =
  result = nil
  var name = name
  var lib: LibHandle
  if dlls.hasKey(file):
    lib = dlls.getOrDefault(file)
  else:
    # GAP: std/dynlib loadLib takes a string path, because it has no Path
    # overload yet; see docs/bugs/std-path-overloads.md.
    lib = loadLib($file)
    dlls[file] = lib
  if lib != nil:
    result = symAddr(lib, toCString(name))

proc unload*(file: Path) =
  if dlls.hasKey(file):
    let lib = dlls.getOrDefault(file)
    if lib != nil:
      unloadLib(lib)
    # KIT keeps the cache entry with a null handle.
    dlls.del(file)
