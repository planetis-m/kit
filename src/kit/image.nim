## KIT's image service merged with texture and webcam: image decoding through
## stb_image, koi_image and tiny-webp in that order, SDL textures in a 1-based
## handle table whose entry 0 is a reserved empty texture, and the first webcam
## with NV12 frames expanded from the Y plane into a mirrored grey RGB
## streaming texture.

{.feature: "assumeSync".}

import std/paths
import kit/ffi/[sdl_core, sdl_runtime, sdl_video, stb]
import kit/[errors, files, render, types]
import kit/private/sdlcheck

type
  Image* = object
    width*, height*, channels*: int
    pixels*: nil pointer

proc openImage*(path: Path; channels = 0): Image {.raises.} =
  ## Decodes an image file relative to `installFolder()`. Raises `IOError`
  ## when no decoder reads it.
  let full = installFolder() / path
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
    fail(IOError, "openImage: " & file)
  result = Image(width: int(cw), height: int(ch), channels: int(cn),
    pixels: pixels)

proc decodeImage*(bytes: string): Image {.raises.} =
  ## Decodes a PNG or JPEG file held in memory to RGBA, 8 bits per channel.
  ## Raises `FormatMismatch`.
  var w, h, channels = cint(0)
  let pixels = stbi_load_from_memory(cast[ptr uint8](readRawData(bytes)),
    cint(bytes.len), addr w, addr h, addr channels, 4)
  if pixels == nil:
    fail(FormatMismatch, "decodeImage: " & $stbi_failure_reason())
  result = Image(width: int(w), height: int(h), channels: 4,
    pixels: cast[nil pointer](pixels))

proc close*(img: var Image) =
  if img.pixels != nil:
    SDL_free(img.pixels)
    img.pixels = nil

var textures: seq[nil ptr SDL_Texture] = @[]
var emptyTexture = SDL_Texture(format: 0, w: 0, h: 0,
  refcount: 0)

proc indexOf(t: Texture): int =
  result = int(uint32(t))

proc copyTexture*(pixels: nil pointer; width, height: int;
    channels: int = 4): Texture {.raises.} =
  ## Raises `Failure` when SDL can't create the texture.
  SDL_assert(channels >= 3)
  let fmt =
    if channels == 3: SDL_PIXELFORMAT_RGB24
    else: SDL_PIXELFORMAT_RGBA32
  var texture: nil ptr SDL_Texture = nil
  if pixels != nil:
    let surface = SDL_CreateSurfaceFrom(cint(width), cint(height), fmt, pixels,
      cint(width * channels))
    if surface == nil:
      fail(Failure, "copyTexture: " & $SDL_GetError())
    texture = SDL_CreateTextureFromSurface(renderHandle(), surface)
    SDL_DestroySurface(surface)
    if texture == nil:
      fail(Failure, "copyTexture: " & $SDL_GetError())
    textures.add texture
    result = Texture(uint32(textures.len - 1))
  else:
    texture = SDL_CreateTexture(renderHandle(), fmt,
      SDL_TEXTUREACCESS_STREAMING, cint(width), cint(height))
    if texture == nil:
      fail(Failure, "copyTexture: " & $SDL_GetError())
    textures.add texture
    result = Texture(uint32(textures.len - 1))

proc openTexture*(path: Path): Texture {.raises.} =
  ## Raises `IOError` when the image can't be decoded and `Failure` when SDL
  ## can't create the texture.
  var img = openImage(path)
  defer: close(img)
  result = copyTexture(img.pixels, img.width, img.height,
    channels = img.channels)

proc sdlTexture(t: Texture): nil ptr SDL_Texture =
  ## nil for `Texture(0)`, a closed texture and an unknown handle.
  let idx = indexOf(t)
  if idx > 0 and idx < textures.len:
    result = textures[idx]
  else:
    result = nil

proc width*(t: Texture): int =
  let texture = sdlTexture(t)
  result = if texture != nil: int(texture.w) else: 0

proc height*(t: Texture): int =
  let texture = sdlTexture(t)
  result = if texture != nil: int(texture.h) else: 0

proc handle*(t: Texture): nil pointer =
  result = cast[nil pointer](sdlTexture(t))

proc close*(t: var Texture) =
  let idx = indexOf(t)
  if idx > 0 and idx < textures.len:
    let texture = textures[idx]
    if texture != nil:
      # KIT leaves the destroyed pointer in the handle table.
      textures[idx] = nil
      SDL_DestroyTexture(texture)
  t = Texture(0)

textures.add(addr emptyTexture)

var camDevices: seq[nil ptr SDL_Camera] = @[]
var camTextures: seq[uint32] = @[]
var cameraInitTried = false

proc webcamCount*(): int =
  var n = cint(0)
  let devices = SDL_GetCameras(addr n)
  if devices != nil:
    SDL_free(cast[nil pointer](devices))
  result = int(n)

proc closeWebcam*(camid: int) =
  let id = camid
  if id >= 0 and id < camDevices.len:
    let camera = camDevices[id]
    if camera != nil:
      camDevices[id] = nil
      SDL_CloseCamera(camera)
  if id >= 0 and id < camTextures.len:
    if camTextures[id] != 0:
      var tex = Texture(camTextures[id])
      camTextures[id] = 0
      close(tex)

proc captureWebcam*(camid: int): Texture {.raises.} =
  ## The latest frame of webcam `camid` as a texture; `Texture(0)` until the
  ## first frame arrives. Raises `Failure` when SDL's camera subsystem can't
  ## start.
  result = Texture(0)
  var id = camid
  if id >= 0:
    if not cameraInitTried:
      cameraInitTried = true
      if SDL_WasInit(SDL_INIT_CAMERA) == 0:
        if not SDL_Init(SDL_INIT_CAMERA):
          fail(Failure, "captureWebcam: " & $SDL_GetError())

    if id >= camDevices.len:
      setLen(camDevices, id + 1)
    if id >= camTextures.len:
      setLen(camTextures, id + 1)

    let existing = camDevices[id]
    if existing == nil:
      var devcount = cint(0)
      let devicesPtr = SDL_GetCameras(addr devcount)
      sdlCheck(devicesPtr != nil, "devices")
      let devcountInt = int(devcount)
      if devicesPtr != nil:
        if devcountInt > 0:
          let devices = cast[ptr UncheckedArray[SDL_CameraID]](devicesPtr)
          var numspecs = cint(0)
          let specs = SDL_GetCameraSupportedFormats(devices[0], addr numspecs)
          var chosen: nil ptr SDL_CameraSpec = nil
          let specCount = int(numspecs)
          if specs != nil and specCount > 0:
            for i in 0 ..< specCount:
              let spec = specs[i]
              # KIT skips YUY2 (likely interleaved) and accepts NV12 only.
              if spec != nil and spec.format == SDL_PIXELFORMAT_NV12:
                chosen = spec
                break
          if chosen != nil:
            camDevices[id] = SDL_OpenCamera(devices[0], chosen)
          # KIT never frees the SDL_CameraSpec list.
          if specs != nil:
            SDL_free(cast[nil pointer](specs))
        # KIT frees the device list only when at least one camera exists.
        SDL_free(cast[nil pointer](devicesPtr))

    let camera = camDevices[id]
    var texId = camTextures[id]
    var timestampNs: uint64 = 0
    let frame = SDL_AcquireCameraFrame(camera, addr timestampNs)
    if frame != nil:
      defer: SDL_ReleaseCameraFrame(camera, frame)
      if texId != 0:
        let tex = cast[nil ptr SDL_Texture](handle(Texture(texId)))
        var pixels {.noinit.}: pointer
        var pitch = cint(0)
        if SDL_LockTexture(tex, nil, addr pixels, addr pitch):
          let w = int(frame.w)
          let h = int(frame.h)
          # KIT indexes the Y plane as y*w and ignores frame.pitch.
          let srcPitch = int(frame.pitch)
          let src = cast[ptr UncheckedArray[uint8]](frame.pixels)
          let dst = cast[ptr UncheckedArray[uint8]](pixels)
          for y in 0 ..< h:
            let rowBase = y * w * 3
            for x in 0 ..< w:
              let v = src[y * srcPitch + (w - 1 - x)]
              let o = rowBase + x * 3
              dst[o] = v
              dst[o + 1] = v
              dst[o + 2] = v
          SDL_UnlockTexture(tex)
      else:
        texId = uint32(copyTexture(nil, int(frame.w),
          int(frame.h), channels = 3))
    camTextures[id] = texId
    result = Texture(texId)

camDevices.add(nil)
camTextures.add(0)
