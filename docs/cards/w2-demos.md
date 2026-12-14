# Task card: w2-demos (Wave 2B, demo ports)

You are `w2-demos`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it, especially the example program under *Layer 4* and the *Layer 4:
imgui, ui, fx* manifest), then the skills `nimony-porting`,
`nimony-nim2-differences`, `nim-style-guide`, `nim-testing`,
`nimony-bug-reporting`, `nimony-sso-strings`.

Wave 1 and Wave 2 services are committed; `import kit` gives every service
plus the raw SDL3, SDL_GPU and cimgui bindings. The Wave 1 demos in
`demos/demo0*.nim` and `demos/mesh.nim` (owner `w1-demos`) show the house
style: read two or three of them first, and `demos/run.sh`.

## You own

- `demos/demo06_imgui1.nim`, `demo06_imgui2.nim`, `demo06_ui.nim`,
  `demo07_input.nim`, `demo09_postfx.nim`, `demo10_sprite.nim`, and
  `demos/sprite.nim` (port of `demos/_sprite.h`)
- `demos/run2.sh` (smoke runner for your demos, same rules as
  `demos/run.sh`; copy its structure, do not edit `run.sh`)
- new files under `docs/bugs/`; rows appended to the Gaps table

## KIT source slice

`demos/06_imgui1.c`, `06_imgui2.c`, `06_ui.c`, `07_input.c`, `09_postfx.c`,
`10_sprite.c`, `_sprite.h` (and `_mesh.h`, already ported as `demos/mesh.nim`;
import it).

## Deliverable

Line-for-line ports, as in Wave 1: same entry points (`app.main(fn,
"<file>.c")`), same calls, same output, `syncio.quit app.run()` at the end.
Notes:

- `imgui.end`/`fx.end` are `imgui.finish`/`fx.finish`; `ui.window_end` is
  `ui.windowEnd`; `ui` members return `int` as in KIT.
- cimgui text functions are C varargs: pass `"%s"` and a `cstring`
  (`toCString` on a `var string`), and C `int` arguments as `cint` (Nim
  `int` is 64-bit). Never pass user text as the format.
- `07_input.c` uses `input.bind`/`input.action`/`input.eval`, which run on
  Lua and are out of scope (brief, *Scope*). Port the rest of the demo; where
  it calls those, leave a `# NOT PORTED (Lua): <the C line>` comment and
  skip that statement (and only what depends on its result).
- If a binding a demo needs is missing from `src/kit/ffi/`, do not declare
  it yourself: mark `# MISSING BINDING: <name>`, skip that part, and list it
  in your report.
- `09_postfx` uses `fx`; under the dummy driver `fx.open()` fails, and the
  demo must still run (as KIT's does) in that case.

## Acceptance

```sh
sh demos/run2.sh
```

Every demo builds and runs in debug and release under the dummy drivers
(still running at `timeout 3`, or exiting 0 by itself). Then run each demo
once on the real display, which this machine has (`DISPLAY=:0`,
`WAYLAND_DISPLAY=wayland-0`): `SDL_AUDIO_DRIVER=dummy timeout 5 <binary>`
from the KIT root, and report for each whether it stayed up for the 5
seconds without a crash or an SDL error line. Report the missing bindings
and, per demo, anything not ported exactly.

Depends on: `w2-ui`, `w2-fx` (done before you start). Budget: about 750 KIT
lines of demo code.
