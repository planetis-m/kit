# Task card: w6-input-demos (demos to the input enums)

You are `w6-input-demos`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the section
*Names and service access* (the "Closed sets of names are enums" bullet is
your rule) and the `input` manifest entry (*Layer 3 services*). Then read
`src/kit/input.nim` for the `Key`, `MouseInput` and `GamepadInput` values,
and the skills `nim-style-guide` and `nimony-porting`.

## Problem

`keyboard`, `mouse` and `gamepad` now take enums instead of strings
(`keyboard.down(F11)`, `mouse.get(X)`, `gamepad.held(0, South)`). They are
`{.pure.}` enums written unqualified; Nimony picks the enum from the
parameter type. Qualify (`Key.Left`) only where nothing gives the type.
The demos still pass strings and no longer compile.

## Deliverable

Convert every string argument to `keyboard.*`, `mouse.*` and `gamepad.*`
calls in the demos to the enum value KIT's string meant:

- keyboard: KIT passed the string to `SDL_GetScancodeFromName` (case
  ignored), so `"escape"` → `Escape`, `"space"` → `Space`,
  `"left ctrl"` → `LeftCtrl`, `"w"` → `W`, `"F5"` → `F5`, `"1"` →
  `Digit1`.
- mouse: `"x"` → `X`, `"y"` → `Y`, `"wheel"` → `Wheel`, `"left"` →
  `Left`, `"right"` → `Right`, `"middle"` → `Middle`.
- gamepad: `"south"`/`"A"` → `South`, `"east"` → `East`, `"west"` →
  `West`, `"north"` → `North`, `"L1"` → `L1`, `"R1"` → `R1`, `"L2"` →
  `L2`, `"R2"` → `R2`, `"lx"` → `LX` (same for ly/rx/ry), `"^"` → `Up`,
  `"v"` → `Down`, `"<"` → `Left`, `">"` → `Right`.
- Names SDL doesn't know, so KIT never saw them fire: `"enter"` and
  `"Alt"`/`"alt"` (in `demo00_entrypoints`, `demo01_triangle`,
  `demo10_sprite`). Write what KIT meant — `Return`, and for Alt
  `(keyboard.held(LeftAlt) > 0 or keyboard.held(RightAlt) > 0)` —
  and mark the line `# KIT bug: "<name>" is not an SDL key name; KIT never
  sees it`. If you find another string SDL wouldn't resolve, do the same
  and list it.
- The `# NOT PORTED (Lua): input.bind(...)` comments quote KIT and stay as
  they are. Display labels (`keyPill("S", …)`) stay strings.

No other edits.

## You own

- every `demos/*.nim`

Read only: `src/`, `docs/`. If a demo only compiles after a change in
`src/`, stop and report it.

## Rules

- Follow `nimony-porting`: natural code, no workarounds; a Nimony problem
  gets `# GAP: …`, a Gaps row in `docs/PORTING.md` and a report.
- Use `--nimcache:nimcache/w6-input-demos` for single-file builds, e.g.
  `nimony c --nimcache:nimcache/w6-input-demos -p:src demos/demo07_input.nim`.
- Don't commit.

## Acceptance

```sh
for s in demos/run*.sh; do sh $s; done      # every demo passes
grep -rnE '(keyboard|mouse|gamepad)\.[a-z]+\([^)]*"' demos   # no hits
```

Report: each changed call grouped by file (old → new), the KIT-bug lines,
and the summary lines of the demo runs.
