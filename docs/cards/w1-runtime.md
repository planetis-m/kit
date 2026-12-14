# Task card: w1-runtime (Wave 1A, core runtime, layer 1)

You are `w1-runtime`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it), then the skills `nimony-porting`, `nimony-nim2-differences`,
`nimony-error-handling`, `nim-code-organization`, `nim-style-guide`,
`nim-testing`, `nimony-bug-reporting`, `nim-api-design`, `nim-c-bindings`,
`nim-c-wrappers`, `nimony-sso-strings`, `nim-string-parsing`.

`src/kit/ffi/sdl_core.nim` (shared SDL types, init, errors, logging, hints,
events, time, minimal filesystem) already exists and is frozen: read it
first, import it, follow its binding style, and never redeclare a symbol it
declares. The binding pattern is in the brief's *Binding pattern* section.

## You own

- `src/kit/types.nim`, `asserts.nim`, `color.nim`, `palette.nim`,
  `endian.nim`, `elapsed.nim`, `sleep.nim`, `random.nim`, `strings.nim`,
  `thread.nim`, `timer.nim`, `trace.nim`, `dialog.nim`, `os.nim`, `file.nim`
  (all under `src/kit/`)
- `src/kit/ffi/sdl_runtime.nim` (SDL bindings for your services that
  `sdl_core` lacks: asserts, rand, swaps and byte order, threads, timers,
  message boxes, file/folder dialogs, `SDL_GetSystemRAM`, `SDL_GetPlatform`,
  `SDL_OpenURL`, `SDL_GetPrefPath`, CPU info) and, if you need them, libc
  bindings (`backtrace`, `backtrace_symbols`, `statvfs`) there too
- `tests/ttypes.nim`, `tcolor.nim` (color + palette), `tendian.nim`,
  `ttime.nim` (elapsed + sleep), `trandom.nim`, `tstrings.nim`,
  `tthread.nim` (thread + timer), `tos.nim` (os + trace + dialog, without
  showing a modal), `tfile.nim`

## KIT source slice

- `kit.h` lines 26–90 (units, colours, data types, uint24/53) and the
  declarations of your services.
- `kit.c`: 105–109 assert, 124–137 color, 139–197 dialog, 222–230 elapsed,
  232–238 endian, 240–244 file, 624–627 palette, 629–719 os, 721–728 random,
  802–806 sleep, 810–833 string, 886–894 thread, 896–900 timer.
- `kit/kit.string.h` (`strmatch`, `strmatchi`, `strcnt`),
  `kit/kit.string.strstri.h` (used by `dialog.prompt`), `kit/kit.hash.h`
  (`hash` of a string only), `kit/kit.argcv.h` (`arg`, `argc`, `argv`),
  `kit/kit.trace.h` (the Linux `backtrace` path only).

## Deliverable

Every Layer 1 service in the API manifest, with the signatures given there.
Points to get right:

- `types`: KIT's `P(0xRRGGBB)` colour packing; the union aliases as
  templates; `int2`, `float2`, … constructors; `==` and `$` for the handle
  types.
- `asserts`: KIT forces `SDL_ASSERT_LEVEL` 2 in debug and 0 under `NDEBUG`
  before including SDL (`kit.h` 8–14). Reproduce it with `{.passC.}` in
  `ffi/sdl_runtime.nim` under `when defined(release) or defined(danger)`.
  `SDL_assert` is a statement macro: bind it as a `void` proc.
  `asserts.enabled()` reports whether `SDL_assert` evaluates its argument.
- `color`: `hex` reads characters up to index 8 of a NUL-terminated string;
  past the end of a Nim string treat the character as NUL (record it in the
  UB table if a shorter input would read past KIT's terminator). Keep the
  `uint8` arithmetic of `hsva` exactly. Float-to-`uint8` conversion of values
  outside 0..255 is C UB: pick the nearest defined behaviour and record it.
- `palette`: KIT resizes to `index`, then writes `palette_[index]` (one past
  the end). Do not reproduce the overflow; record it as UB.
- `elapsed`: keep KIT's quirk that the first call returns the absolute
  `SDL_GetCurrentTime` value; the module calls it once at import, as the
  `AUTORUN` does.
- `random`: seeds with `0` at import. Port the `AUTOTEST` (`kit.c:728`).
- `strings`: `match`/`matchi` exactly as the recursive C (including `?` not
  matching `.`); `hash` with the same fnv1a values as `kit.hash.h`.
- `os.log`: install the SDL log output function once (`os_logger`: ANSI
  colour bytes `\1`..`\7`, `!` prefix for trace+blink, thread id, timestamp),
  then log the message with format `"%s"` so `%` in the text is safe. KIT
  then calls `puts(SDL_GetError())` after every log line: keep it, marked
  as a KIT bug.
- `os.arg`/`argc`/`argv`: semantics of `kit.argcv.h`, reading the Nimony
  process arguments.
- `os.beep`, `os.storage`: use the Nimony stdlib where it offers the call
  (process spawning, `statvfs`); otherwise bind libc.
- `os.die` and `dialog.fatal` use `trace(16)`.
- `dialog.prompt`: up to 5 buttons, negative `buttons` = severe, `!` prefix
  adds the call stack, title keyword detection with `strstri`. `loadfile`,
  `savefile` and `folder` fill a `FileSlot` from SDL's callback.
- `sdlCheck(ok, expr)` in `dialog.nim`, as the brief's Errors section says.
- `thread.create` takes a `{.cdecl.}` C callback. `timer.once`/`every` pass
  the Nimony proc as the SDL timer userdata, as KIT does.

## Acceptance

```sh
for t in ttypes tcolor tendian ttime trandom tstrings tthread tos tfile; do
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w1-runtime -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w1-runtime-rel -p:src tests/$t.nim
done
```

All 18 runs print `ok`. Tests check concrete values computed by hand from the
C source (for example `color.hex("#102")`, `color.hsv(…)`, `strings.match`
on `*`/`?` cases, `strings.hash("hello")`, `os.arg("--main=-1")` with no
argument given, `file.write` then `file.read`/`size`/`exists`).

Depends on: `w0-spike` (done). Budget: about 600 KIT lines of logic plus
about 300 lines of FFI; tell the lead if it grows past 1,000.
