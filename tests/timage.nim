import std/[assertions, paths, strutils, syncio]
from std/os import getAppDir
import kit/ffi/[sdl_core, sdl_video]
import kit/[files, image, render, types]

proc main() {.raises.} =
  # image.openImage prefixes paths with installFolder(), so pass the fixture
  # path relative to the running executable's directory.
  let fixture = absolutePath(path("tests/data/tray.png"))
  let rel = relativePath(fixture, installFolder())

  var img = openImage(rel)
  assert img.pixels != nil
  assert img.width == 16
  assert img.height == 16
  assert img.channels == 4

  # KIT's requested-channel rules: a requested channel count is honored and
  # reported back in the result.
  var img3 = openImage(rel, channels = 3)
  assert img3.pixels != nil
  assert img3.width == 16
  assert img3.height == 16
  assert img3.channels == 3

  # A missing file raises IOError.
  try:
    discard openImage(rel.changeFileExt("missing"))
    assert false
  except ErrorCode as e:
    assert e == IOError

  # The same file from memory, always as RGBA.
  var decoded = decodeImage(readFile($fixture))
  assert decoded.width == 16
  assert decoded.height == 16
  assert decoded.channels == 4
  let fromFile = cast[ptr UncheckedArray[uint8]](img.pixels)
  let fromMemory = cast[ptr UncheckedArray[uint8]](decoded.pixels)
  for i in 0 ..< 16 * 16 * 4:
    assert fromFile[i] == fromMemory[i]
  close(decoded)
  assert decoded.pixels == nil

  # Bytes that are no image raise FormatMismatch and say why.
  try:
    discard decodeImage("not an image")
    assert false
  except ErrorCode as e:
    assert e == FormatMismatch
    assert startsWith($SDL_GetError(), "decodeImage: ")

  close(img)
  assert img.pixels == nil
  close(img3)
  assert img3.pixels == nil

  var none = Image(width: 0, height: 0, channels: 0, pixels: nil)
  close(none)
  assert none.pixels == nil

  block render_open:
    openRender(320, 240, area = 0.5)

  block missing_texture:
    try:
      discard openTexture(rel.changeFileExt("missing"))
      assert false
    except ErrorCode as e:
      assert e == IOError

  block empty_texture:
    let zero = Texture(0)
    assert handle(zero) == nil
    assert zero.width == 0
    assert zero.height == 0
    var closed = zero
    close(closed)
    assert closed == Texture(0)

  block static_rgba_texture:
    var buf = default(array[4 * 4 * 4, uint8])
    for i in 0 ..< buf.len:
      buf[i] = uint8((i * 17) and 0xFF)
    let t = copyTexture(cast[pointer](addr buf[0]), 4, 4,
        channels = 4)
    assert t != Texture(0)
    assert t.width == 4
    assert t.height == 4
    assert handle(t) != nil
    var closed = t
    close(closed)
    assert closed == Texture(0)
    assert handle(t) == nil
    assert t.width == 0
    assert t.height == 0
    var closedAgain = t
    close(closedAgain)
    assert closedAgain == Texture(0)

  block static_rgb_texture:
    var buf = default(array[2 * 2 * 3, uint8])
    for i in 0 ..< buf.len:
      buf[i] = uint8(i * 31)
    let t = copyTexture(cast[pointer](addr buf[0]), 2, 2,
        channels = 3)
    assert t != Texture(0)
    assert t.width == 2
    assert t.height == 2
    assert handle(t) != nil
    var closed = t
    close(closed)
    assert closed == Texture(0)

  block streaming_texture:
    let t = copyTexture(nil, 8, 6, channels = 3)
    assert t != Texture(0)
    assert t.width == 8
    assert t.height == 6
    assert handle(t) != nil
    let sdlTex = cast[nil ptr SDL_Texture](handle(t))
    var pixels {.noinit.}: pointer
    var pitch = cint(0)
    assert SDL_LockTexture(sdlTex, nil, addr pixels, addr pitch)
    assert pixels != nil
    assert pitch >= cint(8 * 3)
    let bytes = cast[ptr UncheckedArray[uint8]](pixels)
    for i in 0 ..< 8 * 3:
      bytes[i] = 255
    SDL_UnlockTexture(sdlTex)
    var closed = t
    close(closed)
    assert closed == Texture(0)

  block open_image_texture:
    let fixture = absolutePath(path("tests/data/tray.png"))
    var rel = path("")
    try:
      rel = relativePath(fixture, path(getAppDir()))
    except ErrorCode as e:
      discard e
    let t = openTexture(rel)
    assert t != Texture(0)
    assert t.width == 16
    assert t.height == 16
    assert handle(t) != nil
    var closed = t
    close(closed)
    assert closed == Texture(0)

  block webcam_queries:
    let cams = webcamCount()
    assert cams >= 0
    if cams > 0:
      const Id = 0
      let frame = captureWebcam(Id)
      if frame == Texture(0):
        echo "skip: camera returned no frame"
      else:
        assert frame.width > 0
        assert frame.height > 0
        closeWebcam(Id)
    else:
      echo "skip: no camera"
      closeWebcam(0)

  echo "ok"

try:
  main()
except:
  quit "FAILURE: timage"
