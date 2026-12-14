# Task card: w1-input (Wave 1A, raw input from kit.io)

You are `w1-input`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it), then the skills `nimony-porting`, `nimony-nim2-differences`,
`nimony-error-handling`, `nim-code-organization`, `nim-style-guide`,
`nim-testing`, `nimony-bug-reporting`, `nim-api-design`, `nim-c-bindings`,
`nim-c-wrappers`, `nimony-sso-strings`, `nim-string-parsing`.

`src/kit/ffi/sdl_core.nim` (shared SDL types including the full `SDL_Event`
union, init, errors, logging, events, time) already exists and is frozen:
read it first, import it, follow its binding style, and never redeclare a
symbol it declares. The binding pattern is in the brief's *Binding pattern* section.

## You own

- `src/kit/input.nim` (state storage, index/name tables, `pumpEvent`,
  `nextFrame`, gamepad and finger slot management; exports to its sibling
  modules what they need), `keyboard.nim`, `mouse.nim`, `gamepad.nim`,
  `rumble.nim`, `touch.nim`, `gesture.nim` (all under `src/kit/`)
- `src/kit/ffi/sdl_input.nim` (keyboard, mouse, gamepad, joystick, haptic,
  touch and cursor SDL bindings that `sdl_core` lacks)
- `src/kit/ffi/sdl_gesture.nim` plus `src/kit/ffi/c/sdl_gesture.c`, a glue
  file that defines `SDL_GESTURE_IMPLEMENTATION` and includes
  `3rd/3rd_sdl_gesture.h` from the KIT tree (path built from `kitDir`)
- `tests/tinput.nim` (keyboard, mouse, gamepad edges and repeat),
  `tests/ttouch.nim` (touch and gestures)

## KIT source slice

`kits/kit.io/kit.input.h`, without its Lua parts:

- Port: lines 1–466 (public API, constants, state, index helpers,
  accessors, keyboard, mouse, gamepad, rumble, touch, gesture) and 752–1083
  (gamepad management, finger slots, `input_init` without its Lua
  registration, `input_pump_event`, `input_next_frame`, self-tests).
- Do not port: lines 467–751 (the Lua VM, the expression rewriter, the Lua C
  callbacks and `input.bind`/`action`/`unbind`/`eval`), the Lua part of
  `input_init`, and the `minilua` include. `input` keeps only `pumpEvent` and
  `nextFrame`.

## Deliverable

The `input`, `keyboard`, `mouse`, `gamepad`, `rumble`, `touch` and `gesture`
services of the API manifest, with those signatures. Points to get right:

- Same virtual-key names and aliases, case handling, and per-frame state
  (`now`, `prev`, `down_frame`, `up_frame`) as the C, so `down`, `up`,
  `held`, `idle`, `tapped`, `repeat(delay)` and `any` return the same values
  frame by frame.
- `mouse.cursor` needs the window handle, which comes from the graphics
  agent's `window` module (not written yet). Implement every other member
  now; leave `cursor` out and say so in your report. The lead will send you a
  follow-up when `window.handle()` exists.
- Gestures are the vendored SDL gesture library, bound and compiled, not
  ported. `gesture.save`/`load` use `SDL_IOFromFile` like KIT.
- Port the self-tests (lines ~1011–1080) into your test files, and add
  synthetic-event tests: build `SDL_Event` values (key down/up, mouse button,
  motion, wheel, gamepad button/axis, finger down/motion/up), feed them to
  `input.pumpEvent`, call `input.nextFrame()` between frames, and check
  down/up/held/tapped/repeat and touch counts and deltas frame by frame.
  Tests must not need a real device; gamepad and rumble calls without a
  device must return KIT's "not connected" values.

## Acceptance

```sh
for t in tinput ttouch; do
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w1-input -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w1-input-rel -p:src tests/$t.nim
done
```

All four runs print `ok`.

Depends on: `w0-spike` (done). Budget: about 800 KIT lines of logic plus
about 250 lines of FFI; tell the lead if it grows past 1,100.
