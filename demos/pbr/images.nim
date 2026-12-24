## Panoramas through stb_image, into kit's `Image`.

import std/paths
import kit/ffi/stb
import kit/[errors, image]

proc openPanorama*(file: Path): Image {.raises.} =
  ## Reads a Radiance `.hdr` file as RGBA `float32` pixels, bottom row first.
  ## Raises `IOError`. The caller closes the image.
  var name = $file
  var w, h, channels = cint(0)
  stbi_set_flip_vertically_on_load(1)
  let pixels = stbi_loadf(toCString(name), addr w, addr h, addr channels, 4)
  stbi_set_flip_vertically_on_load(0)
  if pixels == nil:
    fail(IOError, "read " & name & ": " & $stbi_failure_reason())
  result = Image(width: int(w), height: int(h), channels: 4,
    pixels: cast[nil pointer](pixels))
