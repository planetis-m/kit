## KIT's dynamic library service: shared objects cached per file name.

{.feature: "assumeSync".}

import std/dynlib
import std/tables

var dlls = initTable[string, LibHandle]()

proc load*(file, name: string): nil pointer =
  result = nil
  var lib: LibHandle
  if dlls.hasKey(file):
    lib = dlls.getOrDefault(file)
  else:
    lib = loadLib(file)
    dlls[file] = lib
  if lib != nil:
    var nameBuf = name
    result = symAddr(lib, toCString(nameBuf))

proc unload*(file: string) =
  if dlls.hasKey(file):
    let lib = dlls.getOrDefault(file)
    if lib != nil:
      unloadLib(lib)
    # KIT keeps the cache entry with a null handle.
    dlls.del(file)
