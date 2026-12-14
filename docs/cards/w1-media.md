# Task card: w1-media (Wave 1B, image decoding and TrueType fonts)

You are `w1-media`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it), then the skills `nimony-porting`, `nimony-nim2-differences`,
`nimony-error-handling`, `nim-code-organization`, `nim-style-guide`,
`nim-testing`, `nimony-bug-reporting`, `nim-api-design`, `nim-c-bindings`,
`nim-c-wrappers`, `nimony-sso-strings`.

Already in the tree and frozen for you (read, import, never redeclare):
`src/kit/ffi/sdl_core.nim`, `src/kit/ffi/vendor.nim` (`kitDir`),
`src/kit/ffi/sdl_runtime.nim`, and the layer-1 modules (`os` for `os.die`
and `os.arg`, `color`, `types` with the `Font` handle). The binding pattern is in the brief's *Binding pattern* section.

## You own

- `src/kit/image.nim`, `src/kit/font.nim`
- `src/kit/ffi/stb.nim` and its glue `src/kit/ffi/c/image_codecs.c`: compiles
  KIT's vendored `3rd/3rd_stb_image.h`, `3rd/3rd_koi_image.h`,
  `3rd/3rd_tiny_webp.h` and `3rd/3rd_stb_image_write.h` with the
  implementation defines KIT uses in `kits.c` (read `kits.c` for them and for
  any allocator overrides). Bind `stbi_load`, `koi_load`, `twp_read` and the
  `twp_FORMAT_*` constants, `stbi_write_png`, and whatever free function
  each decoder needs.
- `src/kit/ffi/ttf.nim`: SDL3_ttf bindings with `{.passL: "-lSDL3_ttf".}`:
  everything `kit.c` 262–314 calls, plus `TTF_Version`, plus what
  `demos/08_font.c` calls (`TTF_CreateRendererTextEngine`, `TTF_CreateText`,
  `TTF_DrawRendererText`, `TTF_GetTextSize`, `TTF_SetTextPosition`, …; grep
  the demo).
- `tests/timage.nim`, `tests/tfont.nim`, small fixtures in `tests/data/`
  (use a PNG and a TTF that already exist under `kit/demos/art/` or
  `kit/demos/res/` by path, rather than copying; generate tiny ones from the
  test where that is simpler)

## KIT source slice

`kit.c` 262–314 (`font`), 322–367 (`image`), and `kits.c` for the codec
defines.

## Deliverable

The `image` and `font` services of the API manifest, with those signatures.
Points to get right:

- `image.open` prefixes the path with `SDL_GetBasePath()` (the executable's
  folder) as KIT does, then tries stb, koi and tiny-webp in that order with
  KIT's `n` (requested channels) rules; on failure `w = h = n = 0` and nil.
  `image.close` frees with `SDL_free` and sets nil, as KIT (check that the
  decoders allocate with SDL's allocator per `kits.c`; if not, keep KIT's
  call and add a UB row).
- `font.open`: `TTF_Init` on first use (`os.die` on failure); files split on
  any of `,;|\t\n`; each loaded at `ptsize` (`os.die("cannot load truetype
  file")` on failure); later files added as fallbacks to the first; then
  direction LTR, kerning on, SDF from `os.arg("--sdf")`, hinting normal;
  handle 0 is reserved, handles count from 1.
- The style getters/setters, `align`, `direction` and `hinting` with KIT's
  character tables and their exact accepted characters; `spacing` sets only
  integral values (but SDL3_ttf 3.2.2, the installed version, has no
  `TTF_SetFontCharSpacing`/`TTF_GetFontCharSpacing`: KIT targets 3.3. Write
  the natural call against the API KIT uses; if it cannot link, record a gap
  with the version as the reason, and make `spacing` return 0); `bake` with the four quality levels and `INT_MAX` for a
  negative width; `close` closes all faces of the handle and zeroes it.

## Tests

`timage`: open a PNG fixture (dimensions and channel count), a missing file
(nil and zeros), `close` sets nil. `tfont`: open a TTF fixture, size get/set,
each style toggle and query, `align`/`direction`/`hinting` round trips
including an invalid mode (query only), `outline`, `spacing` with integral
and fractional input, `bake` at each quality returns a surface with
non-zero size (free it), fallback list with two files, `close` zeroes.

## Acceptance

```sh
for t in timage tfont; do
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w1-media -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w1-media-rel -p:src tests/$t.nim
done
```

All four runs print `ok`.

Depends on: `w0-spike`, `w1-runtime` (both done). `w1-graphics` waits for
your `ffi/stb.nim`, `ffi/ttf.nim` (`TTF_Version`) and `image.open`, so land
those first and keep their signatures as above. Budget: about 100 KIT lines
plus about 350 lines of FFI.
