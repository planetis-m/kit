import std/[assertions, dirs, paths, syncio]
from std/os import getAppDir
import kit/ffi/[sdl_core, sdl_video, vendor]
import kit/[render, texture, types, webcam]

try:
  createDir(path("nimcache/w1-graphics/tmp"))
except ErrorCode as e:
  discard e

block render_open:
  assert render.open(320, 240, area = 0.5)

block empty_texture:
  let zero = Texture(0)
  assert texture.handle(zero) == nil
  assert texture.width(zero) == 0
  assert texture.height(zero) == 0
  var closed = zero
  texture.close(closed)
  assert closed == Texture(0)

block static_rgba_texture:
  var buf = default(array[4 * 4 * 4, uint8])
  for i in 0 ..< buf.len:
    buf[i] = uint8((i * 17) and 0xFF)
  let t = texture.copy(cast[pointer](addr buf[0]), 4, 4,
      channels = 4)
  assert t != Texture(0)
  assert texture.width(t) == 4
  assert texture.height(t) == 4
  assert texture.handle(t) != nil
  var closed = t
  texture.close(closed)
  assert closed == Texture(0)
  assert texture.handle(t) == nil
  assert texture.width(t) == 0
  assert texture.height(t) == 0
  var closedAgain = t
  texture.close(closedAgain)
  assert closedAgain == Texture(0)

block static_rgb_texture:
  var buf = default(array[2 * 2 * 3, uint8])
  for i in 0 ..< buf.len:
    buf[i] = uint8(i * 31)
  let t = texture.copy(cast[pointer](addr buf[0]), 2, 2,
      channels = 3)
  assert t != Texture(0)
  assert texture.width(t) == 2
  assert texture.height(t) == 2
  assert texture.handle(t) != nil
  var closed = t
  texture.close(closed)
  assert closed == Texture(0)

block streaming_texture:
  let t = texture.copy(nil, 8, 6, channels = 3)
  assert t != Texture(0)
  assert texture.width(t) == 8
  assert texture.height(t) == 6
  assert texture.handle(t) != nil
  let sdlTex = cast[nil ptr SDL_Texture](texture.handle(t))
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
  texture.close(closed)
  assert closed == Texture(0)

block open_image_texture:
  let fixture = KitDir & "/demos/art/tray.png"
  var rel = ""
  try:
    rel = $relativePath(path(fixture), path(getAppDir()))
  except ErrorCode as e:
    discard e
  let t = texture.open(rel)
  assert t != Texture(0)
  assert texture.width(t) == 16
  assert texture.height(t) == 16
  assert texture.handle(t) != nil
  var closed = t
  texture.close(closed)
  assert closed == Texture(0)

block webcam_queries:
  let cams = webcam.count()
  assert cams >= 0
  if cams > 0:
    var id = 0
    let frame = webcam.capture(id)
    if frame == Texture(0):
      echo "skip: camera returned no frame"
    else:
      assert texture.width(frame) > 0
      assert texture.height(frame) > 0
      webcam.close(id)
      assert id == 0
  else:
    echo "skip: no camera"
    var id = 0
    webcam.close(id)
    assert id == 0

echo "ok"
