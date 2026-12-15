import std/[assertions, syncio, paths]
import kit/ffi/vendor
import kit/[folder, image]

proc main() {.raises.} =
  # image.open prefixes paths with folder.install(), so pass the fixture
  # path relative to the running executable's directory.
  let fixture = path(KitDir) / path("demos/art/tray.png")
  let rel = relativePath(fixture, folder.install())

  var img = image.open(rel)
  assert img.pixels != nil
  assert img.width == 16
  assert img.height == 16
  assert img.channels == 4

  # KIT's requested-channel rules: a requested channel count is honored and
  # reported back in the result.
  var img3 = image.open(rel, channels = 3)
  assert img3.pixels != nil
  assert img3.width == 16
  assert img3.height == 16
  assert img3.channels == 3

  # Missing file returns an empty Image.
  var missing = image.open(rel.changeFileExt("missing"))
  assert missing.pixels == nil
  assert missing.width == 0
  assert missing.height == 0
  assert missing.channels == 0

  image.close(img)
  assert img.pixels == nil
  image.close(img3)
  assert img3.pixels == nil

  var none = Image(width: 0, height: 0, channels: 0, pixels: nil)
  image.close(none)
  assert none.pixels == nil

  echo "ok"

try:
  main()
except:
  quit "FAILURE: timage"
