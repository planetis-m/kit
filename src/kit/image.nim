## KIT's image service: decodes through stb_image, koi_image and tiny-webp in
## that order, with the same requested-channel rules as KIT's `image_open`.

import std/paths
import kit/ffi/[sdl_core, stb]
import kit/folder

type
  Image* = object
    width*, height*, channels*: int
    pixels*: nil pointer

proc open*(path: Path; channels = 0): Image =
  let full = folder.install() / path
  var file = $full
  let cpath = toCString(file)
  var cw = cint(0)
  var ch = cint(0)
  var cn = cint(channels)
  var pixels: nil pointer = nil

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
    let loaded = twp_read(cpath, addr cw, addr ch, req, 0)
    pixels = cast[nil pointer](loaded)
    if pixels != nil:
      if req == twp_FORMAT_RGB:
        cn = 3
      else:
        cn = 4

  if pixels == nil:
    result = Image(width: 0, height: 0, channels: 0, pixels: nil)
  else:
    result = Image(width: int(cw), height: int(ch), channels: int(cn),
      pixels: pixels)

proc close*(img: var Image) =
  if img.pixels != nil:
    SDL_free(img.pixels)
    img.pixels = nil
