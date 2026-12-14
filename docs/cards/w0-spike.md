# Task card: w0-spike (Wave 0, platform FFI spike)

You are `w0-spike`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief: its
Conventions, FFI rules, Gaps and Build sections apply to you), then the
skills `nimony-porting`, `nimony-nim2-differences`, `nimony-error-handling`,
`nim-c-bindings`, `nim-c-wrappers`, `nimony-sso-strings`, `nim-style-guide`,
`nim-testing`, `nimony-bug-reporting`.

## Goal

Prove the binding pattern every later agent reuses: create a window and
renderer, pump events, read time and the filesystem, run SDL's main
callbacks, and shut down cleanly. You deliver the shared low-level SDL3
binding module that the rest of the port imports.

## You own (create or edit only these)

- `src/kit/ffi/sdl_core.nim`
- `src/kit/ffi/vendor.nim`
- `tests/tspike.nim`, `tests/tspike_callbacks.nim`, `tests/tspike_compile.nim`
- `tests/c/tspike_glue.c`
- new files under `docs/bugs/`
- new rows in the Gaps and C undefined behaviour tables of `docs/PORTING.md`
  (append only; do not edit anything else there)

Read-only: everything else, including the KIT tree
`/home/ageralis/Projects/kit` and `/usr/include/SDL3/*.h` (SDL 3.4.20).

## Deliverable 1: `src/kit/ffi/sdl_core.nim`

Raw bindings, `importc` with `header: "<SDL3/SDL.h>"`, C names kept,
`{.passL: "-lSDL3".}` at the top. Bind what is listed here and nothing else;
other agents add their own domains in their own `ffi` modules.

- Init: `SDL_Init`, `SDL_InitSubSystem`, `SDL_QuitSubSystem`, `SDL_WasInit`,
  `SDL_Quit`, `SDL_InitFlags` and the `SDL_INIT_*` constants.
- Errors and memory: `SDL_GetError`, `SDL_ClearError`, `SDL_free`.
- Logging: `SDL_Log` (varargs), `SDL_LogMessage` (varargs),
  `SDL_SetLogOutputFunction` with its callback type, `SDL_LogPriority` and
  its constants.
- Hints and metadata: `SDL_SetHint`, `SDL_GetHint`, `SDL_SetAppMetadata`,
  `SDL_SetAppMetadataProperty`, `SDL_GetAppMetadataProperty`, and the
  `SDL_HINT_*` / `SDL_PROP_APP_METADATA_*` string constants KIT uses
  (`kit.c` 1053–1089 and 516).
- Environment: `SDL_getenv`.
- Events: the `SDL_Event` union (128 bytes) with at least the members
  `type`, `common`, `display`, `window`, `kdevice`, `key`, `edit`, `text`,
  `mdevice`, `motion`, `button`, `wheel`, `jdevice`, `gdevice`, `gaxis`,
  `gbutton`, `gtouchpad`, `gsensor`, `tfinger`, `pinch` (if SDL 3.4 has it),
  `drop`, `quit`, `user`, each member struct with all its fields, and the
  types those fields use (`SDL_Keycode`, `SDL_Scancode`, `SDL_Keymod`,
  `SDL_WindowID`, `SDL_MouseID`, `SDL_MouseButtonFlags`, `SDL_JoystickID`,
  `SDL_TouchID`, `SDL_FingerID`, `SDL_MouseWheelDirection`, …). All
  `SDL_EventType` constants (`SDL_EVENT_QUIT`, `SDL_EVENT_KEY_DOWN`, …) as
  `uint32` constants. `SDL_PumpEvents`, `SDL_PeepEvents` and `SDL_EventAction`,
  `SDL_PollEvent`, `SDL_PushEvent`, `SDL_RegisterEvents`.
- Main callbacks: `SDL_AppResult` and its constants, the four callback types
  (`SDL_AppInit_func`, `SDL_AppIterate_func`, `SDL_AppEvent_func`,
  `SDL_AppQuit_func`) and `SDL_EnterAppMainCallbacks`.
- Time: `SDL_GetTicks`, `SDL_GetTicksNS`, `SDL_GetPerformanceCounter`,
  `SDL_GetPerformanceFrequency`, `SDL_Delay`, `SDL_DelayNS`,
  `SDL_DelayPrecise`, `SDL_Time`, `SDL_GetCurrentTime`.
- Shared video types: opaque `SDL_Window`, `SDL_Renderer`, `SDL_Texture`
  (bind its public fields `format`, `w`, `h`, `refcount`), `SDL_Surface`
  (public fields `flags`, `format`, `w`, `h`, `pitch`, `pixels`), `SDL_Rect`,
  `SDL_FRect`, `SDL_Point`, `SDL_FPoint`, `SDL_Color`, `SDL_FColor`,
  `SDL_PixelFormat` with the constants KIT uses (`SDL_PIXELFORMAT_RGB24`,
  `SDL_PIXELFORMAT_RGBA32`, `SDL_PIXELFORMAT_NV12`, `SDL_PIXELFORMAT_YUY2`,
  `SDL_PIXELFORMAT_UNKNOWN`), `SDL_WindowFlags` and all `SDL_WINDOW_*` flag
  constants.
- Minimal window and renderer, enough for the spike:
  `SDL_CreateWindowAndRenderer`, `SDL_DestroyRenderer`, `SDL_DestroyWindow`,
  `SDL_SetRenderDrawColor`, `SDL_RenderClear`, `SDL_RenderPresent`,
  `SDL_DestroySurface`.
- Minimal filesystem, enough for the spike: `SDL_PathInfo`, `SDL_PathType`
  and its constants, `SDL_GetPathInfo`, `SDL_LoadFile`, `SDL_SaveFile`.

Pointers that SDL may return as NULL are `nil ptr T` / `nil pointer` /
`nil cstring` in the binding. Out-buffers the C call fills use `{.noinit.}`
at the call site.

## Deliverable 2: `src/kit/ffi/vendor.nim`

Exports `const kitDir* = "/home/ageralis/Projects/kit"`, the KIT root that
later agents use to `{.compile.}` vendored C in place.

## Deliverable 3: tests (each ends by printing `ok`)

- `tests/tspike.nim`: `SDL_Init(SDL_INIT_VIDEO)`, create a 320×240 window
  and renderer, clear and present a few frames while pumping and polling
  events, push an `SDL_EVENT_USER` event and read it back with
  `SDL_PollEvent` (check its `type` and `user.code`), read
  `SDL_GetTicksNS` twice and check it advanced across an `SDL_DelayNS`, write
  a file with `SDL_SaveFile` into `nimcache/w0-spike/tmp/`, check it with
  `SDL_GetPathInfo` (type file, right size) and read it back with
  `SDL_LoadFile` (same bytes; free with `SDL_free`), then destroy renderer
  and window and `SDL_Quit`. Also check `sizeof(SDL_Event) == 128` and the
  size of each bound member struct against C (`sizeof` on an `importc`
  type compares against the header when the C compiler builds it; if you
  can, add `{.emit.}`-free checks with `static: doAssert` only where Nimony
  supports it — otherwise runtime asserts).
- `tests/tspike_callbacks.nim`: run `SDL_EnterAppMainCallbacks` with four
  `{.cdecl.}` Nimony procs: init creates the window, iterate counts frames
  and returns `SDL_APP_SUCCESS` after 10, event records `SDL_EVENT_QUIT`,
  quit sets a flag. Pass Nimony's command-line arguments as `argc`/`argv`
  (find how the Nimony stdlib exposes them; if it cannot give a C `argv`,
  record a gap). Assert the frame count and that quit ran.
- `tests/tspike_compile.nim` with `tests/c/tspike_glue.c`: check that
  `{.compile.}` and `{.passC: "-I…".}` accept paths built from `kitDir`
  (`kitDir & "/3rd"`). The glue file defines `STB_IMAGE_IMPLEMENTATION`,
  includes `3rd_stb_image.h` from KIT's `3rd/` and is called through one
  binding (`stbi_failure_reason`, or loading a missing file and checking the
  NULL result). Report exactly which pragma forms worked and which did not.

## Acceptance (the lead re-runs these)

```sh
for t in tspike tspike_callbacks tspike_compile; do
  SDL_VIDEO_DRIVER=dummy nimony c -r --nimcache:nimcache/w0-spike -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w0-spike-rel -p:src tests/$t.nim
done
```

All six runs print `ok`. Also run `tests/tspike.nim` once without
`SDL_VIDEO_DRIVER=dummy` and report what happened (there may be no display;
that is fine, just report).

## Rules

- Follow `nimony-porting`: natural Nimony code; no workarounds, fallbacks,
  hand-rolled replacements or third-party Nim packages. If something Nimony
  lacks makes the code less accurate, write the natural code, mark
  `# GAP: <what>, because <why>`, add a Gaps row, and draft suspected
  compiler or stdlib bugs with `nimony-bug-reporting` under `docs/bugs/`.
- Bind C, don't port it. Never build or write inside the KIT tree or the
  Nimony checkout.
- Build only with your own `--nimcache:nimcache/w0-spike` (and
  `nimcache/w0-spike-rel`). If a build fails in a way that a solo rebuild
  fixes, say so.
- Do not commit. Do not edit files outside your ownership.
- Budget: 350–600 lines of FFI plus tests. If the event union needs more,
  keep going but say so.

## Report back

1. The files you created and the exported API of each, in one list.
2. How you bound `SDL_Event` (union pragma? field layout?) and anything about
   importc structs, varargs, callbacks, `nil` pointers or `cstring` that later
   agents must know. This becomes the binding pattern for everyone, so be
   concrete and include short code snippets.
3. Gaps recorded (with their Gaps rows) and bug drafts.
4. The exact commands you ran and their output (last lines).
