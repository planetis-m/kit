# Task card: w3-dd (Wave 3A, debug draw core)

You are `w3-dd`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it, especially *Layer 4: dd, debugdraw*, which gives the naming and
parameter mapping rules), then the skills `nimony-porting`,
`nimony-nim2-differences`, `nimony-error-handling`, `nim-code-organization`,
`nim-style-guide`, `nim-testing`, `nimony-bug-reporting`, `nim-api-design`,
`nim-c-bindings`, `nimony-sso-strings`.

Waves 1 and 2 are in the tree and frozen for you (`ffi/sdl_core`,
`ffi/sdl_video`, `render`, …): import them, never redeclare.

## You own

- `src/kit/ddcore.nim`: port of `kits/kit.dd/dd3d.h` lines 1–271 (public
  API: math types, camera, colours, groups, depth fade, style, frame,
  primitives, timed primitives, text, stats), 386–453 (inline math helpers:
  vec3, mat4, look-at, perspective) and the implementation 455–1730 (through
  the Hershey 3D labels). `w3-gizmo` ports the rest (gizmos) in
  `ddgizmo.nim` and imports your module: export what the gizmo
  implementation uses from the shared part (context, camera, projection,
  colour stack, push helpers); list those exports in your report.
- `src/kit/debugdraw.nim`: KIT's `debugdraw` service, 24 one-line members.
- `tests/tddcore.nim`, and C glue for its reference build under `tests/c/`
- new files under `docs/bugs/`; rows appended to the Gaps and UB tables

## Deliverable

`ddcore` behaving exactly as `dd3d.h`: same capacities, same clipping,
culling, depth fade, stipple and thickness geometry, same stats counters,
same Hershey glyph data (copy the table), same timed-line expiry. Follow the
brief's mapping rules; anything the rules do not settle, decide the natural
Nim way and list it in your report.

## Acceptance: differential test against KIT's C

`dd3d.h` compiles on its own (`#define KIT_CODE 1` before including it).
Build it into the test from a glue file in `tests/c/` and bind the C
functions under Nim names that do not clash (e.g. `c_dd_line` via
`importc: "dd_line"`). Then, on one software renderer (`render.open` under
`SDL_VIDEO_DRIVER=dummy`, or an `SDL_CreateSoftwareRenderer` on a surface),
draw the same scenes with C and with Nim, and compare:

- `getStats()` field by field after each scene (exact);
- the rendered pixels (`SDL_RenderReadPixels`) of each scene: report
  identical, or the count and maximum difference of differing pixels;
- the math helpers (look-at, perspective, projection of points) bit for bit.

Scenes: every primitive, every timed primitive across expiry, groups on and
off, depth fade on, a thick and a stippled style, 2D text and a 3D label,
lines crossing the near plane and lines entirely outside (clipped / culled
counters). Then:

```sh
sh tests/run.sh tddcore
```

passes in debug and release.

Depends on: Waves 1–2 (done). Budget: about 1,700 lines of KIT code.
