## KIT's image service: decodes through stb_image, koi_image and tiny-webp in
## that order, with the same requested-channel rules as KIT's `image_open`.

import kit/ffi/[sdl_core, sdl_system, stb]

proc open*(path: string; w, h, n: var int): pointer =
  let base = SDL_GetBasePath()
  var full = if base == nil: "" else: $base
  full.add path
  var pathBuf = full
  let cpath = toCString(pathBuf)
  var cw = cint(w)
  var ch = cint(h)
  var cn = cint(n)
  var pixels = cast[nil pointer](nil)

  if pixels == nil:
    let req = cn
    let loaded = stbi_load(cpath, addr cw, addr ch, addr cn, req)
    pixels = cast[nil pointer](loaded)
    if pixels != nil:
      if req != 0:
        cn = req

  if pixels == nil:
    let req = cn
    let loaded = koi_load(cpath, addr cw, addr ch, addr cn, req)
    pixels = cast[nil pointer](loaded)
    if pixels != nil:
      if req != 0:
        cn = req

  if pixels == nil:
    let req = if cn == 3: twp_FORMAT_RGB else: twp_FORMAT_RGBA
    let loaded = twp_read(cpath, addr cw, addr ch, req, 0'i32)
    pixels = cast[nil pointer](loaded)
    if pixels != nil:
      if req == twp_FORMAT_RGB:
        cn = 3'i32
      else:
        cn = 4'i32

  if pixels == nil:
    w = 0
    h = 0
    n = 0
    result = cast[pointer](nil)
  else:
    w = int(cw)
    h = int(ch)
    n = int(cn)
    result = cast[pointer](pixels)

proc close*(pixels: var pointer) =
  if pixels != nil:
    SDL_free(cast[nil pointer](pixels))
    pixels = cast[pointer](nil)
