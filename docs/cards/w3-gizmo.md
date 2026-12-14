# Task card: w3-gizmo (Wave 3A, debug draw gizmos)

You are `w3-gizmo`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it, especially *Layer 4: dd, debugdraw*, which gives the naming and
parameter mapping rules), then the skills `nimony-porting`,
`nimony-nim2-differences`, `nimony-error-handling`, `nim-code-organization`,
`nim-style-guide`, `nim-testing`, `nimony-bug-reporting`, `nim-api-design`,
`nim-c-bindings`, `nimony-sso-strings`.

## You own

- `src/kit/ddgizmo.nim`: port of `kits/kit.dd/dd3d.h` lines 272–385 (gizmo
  API: part IDs, `dd_gizmoDesc`, `dd_gizmoInput`, `dd_gizmoDelta`, update
  and draw functions) and 1731–2628 (geometry constants, pick state, math,
  colour, draw helpers, hover tests, translate/rotate/scale updates 3D and
  2D, draw).
- `tests/tddgizmo.nim`, and C glue for its reference build under `tests/c/`
  (name your files `tests/c/tddgizmo_*`)
- new files under `docs/bugs/`; rows appended to the Gaps and UB tables

## Coordination

`w3-dd` is writing `src/kit/ddcore.nim` (the rest of `dd3d.h`) in parallel;
you import it and never edit it. The gizmo implementation uses shared parts
of `dd3d.h` (context, camera, projection, colour stack, line push helpers).
Write your module against the names the brief's mapping rules give those
(e.g. `Context`, `Camera`, `Vec3`, the push helpers camelCased without the
`dd_`/`dd__` prefix). Port the pure parts first (constants, math, hover
tests, updates). When `ddcore.nim` exists and exports what you need, wire
the drawing; if something you need is not exported, do not copy it: list it
in your report with the line in `dd3d.h`, and the lead will route it.

## Acceptance: differential test against KIT's C

As for `w3-dd`: compile `dd3d.h` (`#define KIT_CODE 1`) from a glue file,
bind the C gizmo functions under non-clashing names, and drive C and Nim
with the same `GizmoDesc` and the same scripted `GizmoInput` sequences
(hover each axis and part, press, drag over several frames, release) for
translate, translate 2D, rotate, rotate 2D and scale. Compare after every
frame: the returned `GizmoDelta`, the written-back hot axis, and
`gizmoIsDragging()`, exactly; and the rendered pixels of the gizmo draws
on a software renderer (identical, or count and maximum difference). Then:

```sh
sh tests/run.sh tddgizmo
```

passes in debug and release.

Depends on: Waves 1–2 (done); `ddcore` (in parallel). Budget: about 1,000
lines of KIT code.
