# Task card: w1-platform (Wave 1B, platform services)

You are `w1-platform`, one of several agents porting KIT (a C game toolkit
on SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief;
read all of it), then the skills `nimony-porting`, `nimony-nim2-differences`,
`nimony-error-handling`, `nim-code-organization`, `nim-style-guide`,
`nim-testing`, `nimony-bug-reporting`, `nim-api-design`, `nim-c-bindings`,
`nim-c-wrappers`, `nimony-sso-strings`.

Already in the tree and frozen for you (read, import, never redeclare):
`src/kit/ffi/sdl_core.nim`, `src/kit/ffi/sdl_runtime.nim` (it already
declares `SDL_GetPrefPath`, among others) and the layer-1 modules
(`strings` for `matchi`, `dialog` for `sdlCheck`, `os`, `types`). The binding pattern is in the brief's *Binding pattern* section.

## You own

- `src/kit/archive.nim`, `battery.nim`, `clipboard.nim`, `dll.nim`,
  `folder.nim`, `user.nim`, `locale.nim` (under `src/kit/`)
- `src/kit/ffi/sdl_system.nim`: storage, path globbing, power, clipboard,
  shared objects, user folders, base path, current directory, preferred
  locales, date/time locale preferences
- `tests/tplatform.nim` (all seven services; split into several files if it
  grows past ~300 lines, named `tests/tplatform_<x>.nim`)

## KIT source slice

`kit.c` 68–103 (archive), 114–117 (battery), 119–122 (clipboard), 217–220
(dll), 246–260 (folder), 556–572 (locale), 922–925 (user). `kit/kit.string.h`
for `strvalid`; the stable-string map in `dll` becomes a `Table`.

## Deliverable

The seven services of the API manifest, with those signatures. Points to get
right:

- `archive.dir`: opens title storage once, globs `"*"` unless the filter
  contains `"**"`, hides entries starting with `.`, keeps files only, filters
  with `strings.matchi`, sorts case-insensitively as `array_sortstri` does,
  and logs SDL failures with KIT's messages. `dir()` is KIT's `filter = NULL`.
- `battery`: values clamp at 0 and `sdlCheck` on `SDL_POWERSTATE_ERROR`.
- `clipboard.empty()` returns `SDL_HasClipboardText()` (inverted meaning in
  KIT: keep it, marked).
- `dll`: caches the library per file name, including a failed (nil) load;
  `unload` unloads and stores nil.
- `folder.*`: `""` when SDL returns NULL.
- `locale`: KIT's date/time formats (date order from the locale preference,
  12/24-hour time with `hh % 12` and `am`/`pm`), `date()` = the first 10
  characters, `time()` = from index 11. Use Nimony's `std/times` for local
  time if it has it; otherwise bind libc `localtime` in `sdl_system.nim`.
- `user.language`/`country` from the first preferred locale.

## Tests

Deterministic checks where the value is known (a temp folder for `archive`
is not possible: title storage is the executable's folder, so test
`archive.dir("*.nim")`-style filters against files you know are there, or
explain); `folder.working()` equals the current directory; `dll.load` of
`libSDL3.so.0` and a symbol (non-nil) and of a missing library (nil);
`locale.date()`/`time()` shapes; `clipboard` set/get under the dummy video
driver (skip with `skip:` if the dummy driver has no clipboard).

## Acceptance

```sh
SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w1-platform -p:src tests/tplatform.nim
SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w1-platform-rel -p:src tests/tplatform.nim
```

Both runs print `ok` (and likewise for any `tplatform_<x>.nim`).

Depends on: `w0-spike`, `w1-runtime` (both done). Budget: about 120 KIT lines
plus about 200 lines of FFI.
