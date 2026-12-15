## KIT's texture service: static, image-backed and streaming SDL textures
## stored in a 1-based handle table whose entry 0 is a reserved empty texture.

{.feature: "assumeSync".}

import std/paths
import kit/ffi/[sdl_core, sdl_video, sdl_runtime]
import kit/private/sdllog
import kit/image
import kit/render
import kit/types

var textures: seq[nil ptr SDL_Texture] = @[]
var emptyTexture = SDL_Texture(format: 0, w: 0, h: 0,
  refcount: 0)

proc indexOf(t: Texture): int =
  result = int(uint32(t))

proc copy*(pixels: nil pointer; width, height: int;
    channels: int = 4): Texture =
  SDL_assert(channels >= 3)
  let fmt =
    if channels == 3: SDL_PIXELFORMAT_RGB24
    else: SDL_PIXELFORMAT_RGBA32
  var texture: nil ptr SDL_Texture = nil
  if pixels != nil:
    let surface = SDL_CreateSurfaceFrom(cint(width), cint(height), fmt, pixels,
      cint(width * channels))
    if surface == nil:
      sdlLog(&("Couldn't copy image: ", $SDL_GetError()))
      result = Texture(0)
    else:
      texture = SDL_CreateTextureFromSurface(render.handle(), surface)
      if texture == nil:
        sdlLog(&("Couldn't create static texture: ", $SDL_GetError()))
      SDL_DestroySurface(surface)
      if texture == nil:
        result = Texture(0)
      else:
        textures.add texture
        result = Texture(uint32(textures.len - 1))
  else:
    texture = SDL_CreateTexture(render.handle(), fmt,
      SDL_TEXTUREACCESS_STREAMING, cint(width), cint(height))
    if texture == nil:
      sdlLog(&("Couldn't create dynamic texture: ", $SDL_GetError()))
      result = Texture(0)
    else:
      textures.add texture
      result = Texture(uint32(textures.len - 1))

proc open*(path: Path): Texture =
  var img = image.open(path)
  result = Texture(0)
  if img.pixels != nil:
    let tx = copy(img.pixels, img.width, img.height, channels = img.channels)
    image.close(img)
    result = tx
  else:
    sdlLog(&("Couldn't create static texture `", $path, "`: ",
      $SDL_GetError()))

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

proc handle*(t: Texture): nil pointer =
  let idx = indexOf(t)
  if idx == 0:
    result = nil
  elif idx >= 0 and idx < textures.len:
    let texture = textures[idx]
    if texture == nil:
      result = nil
    else:
      result = cast[nil pointer](texture)
  else:
    result = nil

proc close*(t: var Texture) =
  let idx = indexOf(t)
  if idx > 0 and idx < textures.len:
    let texture = textures[idx]
    if texture != nil:
      SDL_DestroyTexture(texture)
      # KIT leaves the destroyed pointer in the handle table.
      textures[idx] = nil
  t = Texture(0)

textures.add(addr emptyTexture)
