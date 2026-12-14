## KIT's file service on SDL's file helpers.

import kit/ffi/sdl_core

proc read*(url: string): string =
  var u = url
  let pathC = toCString(u)
  var dataSize {.noinit.}: csize_t
  let data = SDL_LoadFile(pathC, addr dataSize)
  result = ""
  if data != nil:
    let n = int(dataSize)
    if n > 0:
      let dst = beginStore(result, n)
      if dst != nil:
        copyMem(dst, data, n)
      endStore(result)
    SDL_free(data)

proc write*(url: string; data: string): bool =
  var u = url
  let pathC = toCString(u)
  if data.len == 0:
    result = SDL_SaveFile(pathC, nil, csize_t(0))
  else:
    let src = cast[nil pointer](readRawData(data))
    result = SDL_SaveFile(pathC, src, csize_t(data.len))

proc exists*(url: string): bool =
  var u = url
  let pathC = toCString(u)
  var info {.noinit.}: SDL_PathInfo
  if SDL_GetPathInfo(pathC, addr info):
    result = info.`type` == SDL_PATHTYPE_FILE
  else:
    result = false

proc size*(url: string): int =
  var u = url
  let pathC = toCString(u)
  var info {.noinit.}: SDL_PathInfo
  result = 0
  if SDL_GetPathInfo(pathC, addr info):
    if info.`type` == SDL_PATHTYPE_FILE:
      result = int(info.size)
