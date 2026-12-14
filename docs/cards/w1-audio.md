# Task card: w1-audio (Wave 1B, audio on MojoAL)

You are `w1-audio`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it), then the skills `nimony-porting`, `nimony-nim2-differences`,
`nimony-error-handling`, `nim-code-organization`, `nim-style-guide`,
`nim-testing`, `nimony-bug-reporting`, `nim-api-design`, `nim-c-bindings`,
`nim-c-wrappers`, `nimony-sso-strings`.

Already in the tree and frozen for you (read, import, never redeclare):
`src/kit/ffi/sdl_core.nim`, `src/kit/ffi/vendor.nim` (`kitDir`), and the
layer-1 modules from `w1-runtime` (`os` for `os.die`/`os.log`, `strings`,
`types` with the `Sample` and `Speaker` handle types,
`ffi/sdl_runtime.nim`). The binding pattern is in the brief's *Binding pattern* section.

## You own

- `src/kit/audio.nim`, `src/kit/speaker.nim`, `src/kit/listener.nim`
- `src/kit/ffi/al.nim`: OpenAL and decoder bindings (only what
  `kits/kit.al/kit.h` calls), compiled from glue in `src/kit/ffi/c/`:
  - `src/kit/ffi/c/mojoal.c`: compiles `kits/kit.al/3rd_mojoal.c` with
    `AL_LIBTYPE_STATIC` and the include path for `kits/kit.al/AL/`.
  - `src/kit/ffi/c/decoders.c`: the four decoders with the same
    implementation defines KIT uses (`kits/kit.al/kit.h` 64–90:
    `DR_WAV_IMPLEMENTATION`, `DR_MP3_IMPLEMENTATION` with the `DRMP3_*`
    allocator overrides, `DR_FLAC_IMPLEMENTATION`, `stb_vorbis` with its
    `error` rename).
- `tests/taudio.nim`, test fixtures under `tests/data/audio/` (generate
  them from the test, or copy small files from `kit/demos/art/` if any fit;
  do not add large files)

## KIT source slice

- `kits/kit.al/kit.h` (all of it: `al_open`/`al_close`, `al_audio_*`,
  `al_speaker_*`, `al_listener_*`, the `AL_CHECK` macro).
- `kit.c` 111–112 (`audio` façade and the startup `al_open` that dies on
  failure), 554 (`listener`), 808 (`speaker`).

## Deliverable

The `audio`, `speaker` and `listener` services of the API manifest, with
those signatures. Points to get right:

- `audio.nim` opens OpenAL at import (module top level), and calls
  `os.die("cannot init audio")` when `al_open` fails, as `kit.c:112`.
- The decoder order and the conversion to 16-bit PCM of `al_audio_new`;
  the OpenAL format choice, including the 32-bit and float extension checks.
- `AL_CHECK` logs only in debug builds (`NDEBUG` = `release or danger`), with
  the same message shape.
- Clamping in `volume`, `pitch`, `listener.volume`, `doppler`; the
  `audio3d` rule in `speaker.open` (relative when no component exceeds 1);
  `speaker.open()` behaves as KIT's `open(NULL)`; `playing`/`stopped`/
  `paused` return the speaker or 0; `close` stops, deletes and zeroes.
- `listener.orientation` negates the up vector (keep it; if that is a KIT
  bug, mark it) and `listener.model` maps names with `strstri`.
- Export from `ffi/al.nim` a binding of `alGetString` and `AL_VERSION`; the
  graphics agent needs them for `kit.backends()`.

## Tests (`tests/taudio.nim`)

With `SDL_AUDIO_DRIVER=dummy`: open a generated WAV (write a short 16-bit
mono and a stereo file from the test with the RIFF layout), check
`duration` in ms against the hand-computed value, open a missing file (0,
and the log line), speaker lifecycle (open, setters return the speaker,
play, `playing` non-zero, pause/`paused`, resume, stop/`stopped`, close sets
0), listener setters run without AL errors, `alGetString(AL_VERSION)` is
non-empty.

## Acceptance

```sh
SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w1-audio -p:src tests/taudio.nim
SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w1-audio-rel -p:src tests/taudio.nim
```

Both runs print `ok`.

Depends on: `w0-spike`, `w1-runtime` (both done). Budget: about 330 KIT
lines plus about 250 lines of FFI.
