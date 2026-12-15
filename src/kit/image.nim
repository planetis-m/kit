## KIT's image service merged with texture and webcam: image decoding through
## stb_image, koi_image and tiny-webp in that order, SDL textures in a 1-based
## handle table whose entry 0 is a reserved empty texture, and the first webcam
## with NV12 frames expanded from the Y plane into a mirrored grey RGB
## streaming texture.

{.feature: "assumeSync".}

import std/paths
import kit/ffi/[sdl_core, sdl_video, sdl_runtime, stb]
import kit/[dialog, folder, render, types]
import kit/private/[sdlcheck, sdllog]

type
  Image* = object
    width*, height*, channels*: int
    pixels*: nil pointer

proc loadImage*(path: Path; channels = 0): Image =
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

var textures: seq[nil ptr SDL_Texture] = @[]
var emptyTexture = SDL_Texture(format: 0, w: 0, h: 0,
  refcount: 0)

proc indexOf(t: Texture): int =
  result = int(uint32(t))

proc createTexture*(pixels: nil pointer; width, height: int;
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

proc loadTexture*(path: Path): Texture =
  var img = loadImage(path)
  result = Texture(0)
  if img.pixels != nil:
    let tx = createTexture(img.pixels, img.width, img.height,
      channels = img.channels)
    close(img)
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
      SDL_CloseCamera(camera)
      camDevices[id] = nil
  if id >= 0 and id < camTextures.len:
    if camTextures[id] != 0:
      var tex = Texture(camTextures[id])
      close(tex)
      camTextures[id] = uint32(tex)

proc captureWebcam*(camid: int): Texture =
  result = Texture(0)
  var id = camid
  if id >= 0:
    if not cameraInitTried:
      cameraInitTried = true
      if SDL_WasInit(SDL_INIT_CAMERA) == 0:
        if not SDL_Init(SDL_INIT_CAMERA):
          dialog.fatal("Cannot init webcam")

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
            var i = 0
            var found = false
            while i < specCount and not found:
              let spec = specs[i]
              if spec != nil:
                # KIT skips YUY2 (likely interleaved) and accepts NV12 only.
                if spec.format == SDL_PIXELFORMAT_YUY2:
                  discard
                elif spec.format == SDL_PIXELFORMAT_NV12:
                  chosen = spec
                  found = true
              inc i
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
          var y = 0
          while y < h:
            let rowBase = y * w * 3
            var x = 0
            while x < w:
              let v = src[y * srcPitch + (w - 1 - x)]
              let o = rowBase + x * 3
              dst[o] = v
              dst[o + 1] = v
              dst[o + 2] = v
              inc x
            inc y
          SDL_UnlockTexture(tex)
      else:
        texId = uint32(createTexture(nil, int(frame.w),
          int(frame.h), channels = 3))
      SDL_ReleaseCameraFrame(camera, frame)
    camTextures[id] = texId
    result = Texture(texId)

camDevices.add(nil)
camTextures.add(0)
