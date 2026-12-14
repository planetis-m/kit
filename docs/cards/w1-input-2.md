# Follow-up for w1-input: mouse.cursor and state access

Your input work is accepted and committed. `src/kit/window.nim` now exports
`handle(): nil ptr SDL_Window`. Two tasks:

1. Implement `mouse.cursor(shape = -1): int` as `kit.input.h` 320–337 does
   (system cursors created once, shape 0 hides the cursor and enables
   relative mouse mode on `window.handle()`, other shapes set the cursor and
   leave relative mode, the current shape is returned), with tests that run
   under the dummy video driver after `render.open`.
2. `input.nim` exports `keyboardStates()`, `mouseStates()` and
   `gamepadStates(gid)` as `ptr UncheckedArray[InputState]` casts of module
   arrays, only for the `any()` loops. That drops bounds checking for no
   reason. Replace them with checked access (for example an exported
   `keyboardAt(i): InputState`, or move the `any` scans into `input.nim`)
   and remove the casts.

Acceptance: `sh tests/run.sh tinput ttouch` passes. Same rules and report
format as before.

3. `SDL_GetWindowSize` in `ffi/sdl_input.nim` takes `w, h: ptr cint`, but
   C allows NULL for either (KIT's `demos/01_undecorated.c` passes `NULL`).
   Make both `nil ptr cint` and adjust your callers.
