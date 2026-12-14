import std/[assertions, syncio, paths]
from std/os import getAppDir
import kit/ffi/vendor
import kit/image

proc main() {.raises.} =
  # image.open prefixes paths with SDL_GetBasePath(), so pass the fixture
  # path relative to the running executable's directory.
  let fixture = kitDir & "/demos/art/tray.png"
  let rel = $relativePath(path(fixture), path(getAppDir()))

  var w = 0
  var h = 0
  var n = 0
  var pixels = image.open(rel, w, h, n)
  assert pixels != nil
  assert w == 16
  assert h == 16
  assert n == 4

  # KIT's requested-channel rules: n on input requests channels, and on
  # success n becomes the requested count when non-zero.
  var w3 = 0
  var h3 = 0
  var n3 = 3
  var px3 = image.open(rel, w3, h3, n3)
  assert px3 != nil
  assert w3 == 16
  assert h3 == 16
  assert n3 == 3

  # Missing file returns nil and zeroes the size/channel out-params.
  var mw = 7
  var mh = 8
  var mn = 9
  var missing = image.open(rel & ".missing", mw, mh, mn)
  assert missing == nil
  assert mw == 0
  assert mh == 0
  assert mn == 0

  image.close(pixels)
  assert pixels == nil
  image.close(px3)
  assert px3 == nil

  var none = cast[pointer](nil)
  image.close(none)
  assert none == nil

  echo "ok"

try:
  main()
except:
  quit "FAILURE: timage"
