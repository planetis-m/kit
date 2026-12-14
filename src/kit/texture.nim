## KIT's texture service: static, image-backed and streaming SDL textures
## stored in a 1-based handle table whose entry 0 is a reserved empty texture.

{.feature: "assumeSync".}

import kit/ffi/[sdl_core, sdl_video, sdl_runtime]
import kit/image
import kit/render
import kit/types

var textures: seq[nil ptr SDL_Texture] = @[]
var emptyTexture = SDL_Texture(format: 0'u32, w: 0'i32, h: 0'i32,
  refcount: 0'i32)

proc indexOf(t: Texture): int =
  result = int(uint32(t))

proc copy*(pixels: pointer; w, h, n: int): Texture =
  SDL_assert(n >= 3)
  let fmt =
    if n == 3: SDL_PIXELFORMAT_RGB24
    else: SDL_PIXELFORMAT_RGBA32
  var texture: nil ptr SDL_Texture = nil
  if pixels != nil:
    let surface = SDL_CreateSurfaceFrom(cint(w), cint(h), fmt, pixels,
      cint(w * n))
    if surface == nil:
      SDL_Log("Couldn't copy image: %s", SDL_GetError())
      result = Texture(0'u32)
    else:
      texture = SDL_CreateTextureFromSurface(render.handle(), surface)
      if texture == nil:
        SDL_Log("Couldn't create static texture: %s", SDL_GetError())
      SDL_DestroySurface(surface)
      if texture == nil:
        result = Texture(0'u32)
      else:
        textures.add texture
        result = Texture(uint32(textures.len - 1))
  else:
    texture = SDL_CreateTexture(render.handle(), fmt,
      SDL_TEXTUREACCESS_STREAMING, cint(w), cint(h))
    if texture == nil:
      SDL_Log("Couldn't create dynamic texture: %s", SDL_GetError())
      result = Texture(0'u32)
    else:
      textures.add texture
      result = Texture(uint32(textures.len - 1))

proc open*(path: string): Texture =
  var w = 0
  var h = 0
  var n = 0
  var pixels = image.open(path, w, h, n)
  result = Texture(0'u32)
  if pixels != nil:
    let tx = copy(pixels, w, h, n)
    image.close(pixels)
    result = tx
  else:
    var pathBuf = path
    SDL_Log("Couldn't create static texture `%s`: %s", toCString(pathBuf),
      SDL_GetError())

proc width*(t: Texture): int =
  let idx = indexOf(t)
  if idx >= 0 and idx < textures.len:
    let texture = textures[idx]
    if texture == nil:
      result = 0
    else:
      result = int(texture.w)
  else:
    result = 0

proc height*(t: Texture): int =
  let idx = indexOf(t)
  if idx >= 0 and idx < textures.len:
    let texture = textures[idx]
    if texture == nil:
      result = 0
    else:
      result = int(texture.h)
  else:
    result = 0

proc handle*(t: Texture): pointer =
  let idx = indexOf(t)
  if idx == 0:
    result = cast[pointer](nil)
  elif idx >= 0 and idx < textures.len:
    let texture = textures[idx]
    if texture == nil:
      result = cast[pointer](nil)
    else:
      result = cast[pointer](texture)
  else:
    result = cast[pointer](nil)

proc close*(t: var Texture) =
  let idx = indexOf(t)
  if idx != 0:
    let p = handle(t)
    if p != nil:
      SDL_DestroyTexture(cast[nil ptr SDL_Texture](p))
    # KIT bug: the destroyed pointer stays in the handle table, so another
    # copy of this handle still points at freed memory.
    t = Texture(0'u32)

textures.add(addr emptyTexture)
