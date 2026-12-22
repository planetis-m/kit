## Decoding through stb_image, into kit's `Image`.

import std/paths
import kit/ffi/stb
import kit/image
import errors

proc decodeImage*(bytes: string): Image {.raises.} =
  ## Decodes a PNG or JPEG file held in memory to RGBA, 8 bits per channel.
  ## Raises `FormatMismatch`. The caller closes the image.
  var w, h, channels = cint(0)
  let pixels = stbi_load_from_memory(cast[ptr uint8](readRawData(bytes)),
    cint(bytes.len), addr w, addr h, addr channels, 4)
  if pixels == nil:
    fail(FormatMismatch, "decode image: " & $stbi_failure_reason())
  result = Image(width: int(w), height: int(h), channels: 4,
    pixels: cast[nil pointer](pixels))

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
