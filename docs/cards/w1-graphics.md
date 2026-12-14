# Task card: w1-graphics (Wave 1B, window, render, texture, webcam, frame loop)

You are `w1-graphics`, one of several agents porting KIT (a C game toolkit
on SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief;
read all of it), then the skills `nimony-porting`, `nimony-nim2-differences`,
`nimony-error-handling`, `nim-code-organization`, `nim-style-guide`,
`nim-testing`, `nimony-bug-reporting`, `nim-api-design`, `nim-c-bindings`,
`nim-c-wrappers`, `nimony-sso-strings`.

Already in the tree and frozen for you (read, import, never redeclare):
`src/kit/ffi/sdl_core.nim` (it already has window/renderer creation, clear,
present, surfaces and the shared video types), `src/kit/ffi/vendor.nim`,
`src/kit/ffi/sdl_runtime.nim`, and the layer-1 modules (`os`, `color`,
`dialog` for `sdlCheck`, `elapsed`, `file`, `types`). `w1-audio` provides
`ffi/al.nim` (`alGetString`, `AL_VERSION`); `w1-media` provides
`ffi/stb.nim` (`stbi_write_png`), `ffi/ttf.nim` (`TTF_Version`) and `image`
(`image.open`/`close`). Those three are being written in parallel with you:
write `render.save`, `texture.open` and `kit.backends` last, and if their
module is not there yet when you reach them, stop and say so in your report.
The binding pattern is in the brief's *Binding pattern* section.

## You own

- `src/kit/display.nim`, `window.nim`, `render.nim`, `kitapi.nim`,
  `texture.nim`, `webcam.nim` (under `src/kit/`)
- `src/kit/ffi/sdl_video.nim`: displays and display modes, the window
  calls (flags, title, icon, opacity, progress, aspect, position, size,
  min/max/restore, flash, grab, hit test), renderer calls (vsync, logical
  presentation, scale, draw colour, read pixels, output size, renderer name,
  rects, geometry, debug text, `SDL_ConvertEventToRenderCoordinates`),
  textures (create, from surface, lock/unlock, destroy), surfaces (create,
  from, convert), `SDL_LoadPNG`/`SDL_LoadBMP`, cameras, and tray — what
  `kit.c` and the Wave 1 demos call (grep `demos/0[0-48]_*.c`).
  `ffi/sdl_input.nim` (from `w1-input`) already declares `SDL_GetWindowSize`,
  `SDL_GetWindowFromEvent` and the cursor calls: import it, do not redeclare.
- `src/kit/ffi/net.nim`: `NET_Version` only, with `{.passL: "-lSDL3_net".}`.
- `tests/tdisplay.nim`, `tests/twindow.nim` (window + render + kit.loop),
  `tests/ttexture.nim` (texture + webcam)

## KIT source slice

`kit.c` 199–215 (display), 474–530 (`kit.loop`, `kit.version`,
`kit.backends`), 730–800 (render), 835–884 (texture), 927–1018 (webcam),
1020–1046 (window). `kit.h` 342–352, 416–424, 494–517.

## Deliverable

The `display`, `window`, `render`, `kitapi`, `texture` and `webcam` services
of the API manifest, with those signatures. Frame-timing state (`kit_fps`,
`kit_dt`, `kit_frequency`) lives in `render.nim` and is shared with
`kitapi.nim` through procs exported from `render.nim` for that purpose only.
Points to get right:

- `display`: the cached ID list and KIT's index rule (0 = primary, else
  `ids[index % count]`).
- `render.open`: SDL video init once; the `area` rules (≤ 0 → 0.85, > 5 →
  percent); window size from `display.width/height(0)`; flags
  `RESIZABLE | TRANSPARENT | flags`; vsync 1 and `kit_frequency = 1`;
  letterbox logical presentation; the startup log line
  `" \b\6Kit%.*s\7 (renderer=%s, vsync=%d, backends=%s)"` with exactly one
  character of the version, built with `&` and passed to `os.log`.
- `render.vsync`, `fps`, `delta` (clamped to 1), `clear` and `present`
  (render scale reset to 1), `size` (window size), `save` (read pixels,
  convert to RGBA32, `stbi_write_png`; keep KIT's unused buffer as a marked
  KIT bug only if it is observable, otherwise drop the dead allocation).
- `kit.loop`: the accumulator frame limiter for `kit_frequency > 1`, the
  half-second FPS windows, the window title rewrite to
  `"<title> | NN fps"` (title from `window.title()` or the app metadata name),
  the optional pump, and the `SDL_EVENT_QUIT` peek. `kit.version()` is
  `"0.0.0"`; `kit.backends()` has KIT's exact format.
- `window.*`: each setter applies only for a valid argument, syncs, and
  returns the queried state. Keep KIT's bugs: `flash` ignores `on` (always
  flashes), `icon` frees the surface with `SDL_free`, and any other you
  find; mark each.
- `texture`: index 0 is a reserved empty entry; `copy` creates a static
  texture from pixels or a streaming one when `pixels` is nil; `width`/
  `height` read the texture's fields; `handle(0)` is nil; `close` destroys
  and zeroes the caller's handle.
- `webcam`: lazy camera init (`os.die` on failure), first camera, NV12 spec
  only (skip YUY2), Y plane expanded to mirrored grey RGB into a streaming
  texture, created on the first frame.

## Tests

Under the dummy video driver: `display.count()` ≥ 1 and the index rule;
`render.open(320, 240, 0.5, 0)` succeeds; window setters and queries
(title round trip, `show`, `resizable`, `size`, `position`, `alpha`);
`render.clear`/`present` for a few `kit.loop(true)` frames; `kit.loop`
returns false after an `SDL_EVENT_QUIT` is pushed; the FPS title suffix
appears; `render.vsync` modes; `render.save` writes a PNG that
`file.exists`; `texture.copy` from an RGBA buffer (width, height, handle
non-nil, close zeroes); streaming texture; `webcam.count()` without a camera
(skip `capture` with `skip:` when there is none); `kit.backends()` shape.

## Acceptance

```sh
for t in tdisplay twindow ttexture; do
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w1-graphics -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w1-graphics-rel -p:src tests/$t.nim
done
```

All six runs print `ok`.

Depends on: `w0-spike`, `w1-runtime` (done); `w1-media`, `w1-audio` (in
parallel, see above). Budget: about 330 KIT lines plus about 450 lines of
FFI.
