## KIT's webcam service: first camera, NV12 frames expanded from the Y plane
## into a mirrored grey RGB streaming texture.

{.feature: "assumeSync".}

import kit/ffi/[sdl_core, sdl_video]
import kit/[dialog, texture, types]
import kit/private/sdlcheck

var camDevices: seq[nil ptr SDL_Camera] = @[]
var camTextures: seq[uint32] = @[]
var cameraInitTried = false

proc count*(): int =
  var n = cint(0)
  let devices = SDL_GetCameras(addr n)
  if devices != nil:
    SDL_free(cast[nil pointer](devices))
  result = int(n)

proc close*(camid: var int) =
  let id = camid
  if id >= 0 and id < camDevices.len:
    let camera = camDevices[id]
    if camera != nil:
      SDL_CloseCamera(camera)
      camDevices[id] = nil
  if id >= 0 and id < camTextures.len:
    if camTextures[id] != 0:
      var tex = Texture(camTextures[id])
      texture.close(tex)
      camTextures[id] = uint32(tex)
  camid = 0

proc capture*(camid: int): Texture =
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
        let tex = cast[nil ptr SDL_Texture](texture.handle(Texture(texId)))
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
        texId = uint32(texture.copy(nil, int(frame.w),
          int(frame.h), channels = 3))
      SDL_ReleaseCameraFrame(camera, frame)
    camTextures[id] = texId
    result = Texture(texId)

camDevices.add(nil)
camTextures.add(0)
