## Raw bindings for KIT's vendored image codecs: stb_image, stb_image_write,
## koi_image and tiny_webp. The four single-header implementations are
## compiled from `c/image_codecs.c` with the same allocator overrides as
## KIT's `kits.c`, so decoded buffers can be freed with `SDL_free`.

import kit/ffi/sdl_core

const VendorDir = "${path}/../../../vendor"

{.passL: "-lm".}
{.compile("c/image_codecs.c", "-idirafter " & VendorDir & "/3rd").}

type
  twp_format* = cint

const
  twp_FORMAT_RGBA* = 0'i32
  twp_FORMAT_RGB* = 1'i32
  twp_FORMAT_YUV* = 2'i32
  twp_FORMAT_YUVA* = 3'i32

proc stbi_load*(filename: cstring; x, y: ptr cint; channelsInFile: ptr cint;
    desiredChannels: cint): nil ptr uint8
  {.importc, cdecl.}
proc stbi_load_from_memory*(buffer: ptr uint8; len: cint; x, y: ptr cint;
    channelsInFile: ptr cint; desiredChannels: cint): nil ptr uint8
  {.importc, cdecl.}
proc stbi_loadf*(filename: cstring; x, y: ptr cint; channelsInFile: ptr cint;
    desiredChannels: cint): nil ptr float32 {.importc, cdecl.}
proc stbi_set_flip_vertically_on_load*(flag: cint) {.importc, cdecl.}
proc stbi_failure_reason*(): nil cstring {.importc, cdecl.}
proc stbi_image_free*(retvalFromStbiLoad: nil pointer) {.importc, cdecl.}

proc koi_load*(filename: cstring; x, y: ptr cint; channelsInFile: ptr cint;
    desiredChannels: cint): nil ptr uint8
  {.importc, cdecl.}
proc koi_image_free*(retvalFromKoiLoad: nil pointer) {.importc, cdecl.}

proc twp_read*(filePath: cstring; width, height: ptr cint;
    format: twp_format; flags: cint): nil ptr uint8
  {.importc, cdecl.}

proc stbi_write_png*(filename: cstring; w, h, comp: cint; data: nil pointer;
    strideInBytes: cint): cint {.importc, cdecl.}
