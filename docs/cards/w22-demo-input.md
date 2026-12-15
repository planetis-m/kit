# Task card: w22-demo-input (demos use kit's input, not raw SDL events)

You are `w22-demo-input`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, in `docs/PORTING.md` the manifest entry
of `input` and *Names and modules (w20)* rule 2, then the skills
`nim-style-guide` and `nim-testing`. KIT's demos are in
`/home/ageralis/Projects/kit/demos` (read-only).

## Goal

KIT's C demos test keys and mouse buttons on the raw SDL event
(`event.key.key == SDLK_ESCAPE`, `uint32(event.button.button) ==
SDL_BUTTON_LEFT`). Our port has `input` with its own enums for that. The
demos should show kit's API, not SDL's.

## Deliverable

In `demos/demo01_undecorated.nim`, `demos/demo01_vsync.nim`,
`demos/demo09_postfx.nim` and `demos/demo11_dd.nim`:

1. Replace every key and mouse-button test on a raw SDL event with kit's
   input queries on the tick: `keyDown(Escape)`, `keyDown(F)`,
   `mouseDown(Left)`, `mouseUp(Left)`, `mouseHeld(Left)`,
   `mousePosition()`, `mouseDelta()`, `mouseWheel()` (check `input.nim`
   for the exact names and enum members). No `SDLK_*`, `SDL_BUTTON_*` or
   `uint32(...)` casts remain for input.
2. Keep each demo's behaviour: the same keys do the same things, orbit
   and drag feel the same. Where a demo needs the SDL event for something
   input doesn't cover (window events, quit, ImGui's event pass-through),
   keep that part.
3. Don't change `src/`; if input lacks something a demo needs, say so in
   the report instead of adding API.

Leave `demo08_font` (KIT wrote it as a bare SDL program) and
`demo10_sprite` (prints raw key codes) as they are.

## You own

The four demo files above. Nothing else; another agent (`w21-contracts`)
is editing other demos and `src/` at the same time.

## Rules

- Natural code, no workarounds; a Nimony problem gets `# GAP: …` and a
  note in the report.
- Use `--nimcache:nimcache/w22-demo-input`. Compile the four demos in debug
  and release and run each briefly under `SDL_VIDEO_DRIVER=dummy` the way
  `demos/run*.sh` does (read the scripts; don't run them whole). Don't
  commit.

## Report

Per demo: what raw SDL input was replaced by what, anything input lacked,
commands run and results.
