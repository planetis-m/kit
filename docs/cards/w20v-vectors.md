# Task card: w20v-vectors (one vector family)

You are `w20v-vectors`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the sections
*Vector math (w16)*, *Vector follow-up (w19)* and *Names and modules (w20)*,
rules 1a and 1c (your contract), and the manifest entries of the modules
you change. Then the skills `nimony-porting`, `nim-style-guide`,
`nim-api-design` and `nim-testing`. KIT's source is
`/home/ageralis/Projects/kit` (read-only).

## Deliverable

1. Every row of rule 1c. `Vec2/3/4` with their operators move to
   `src/kit/types.nim` unchanged (plugin pragma, `{.inline.}`); `ddcore`
   imports them. Delete `Float2/3/4` and the `float2/3/4` constructors.
2. Where C reads the vector (OpenAL `alSourcefv`/`alListenerfv`, shader
   uniforms), pass the vector's first field's address or the vector
   itself as the binding allows; no copying into arrays unless the binding
   requires it.
3. Update every caller in `src/kit/`, `demos/`, `tests/`,
   `tests/diff/probe.nim` (probe output must stay identical; touch
   `tools/kitref/probe.c` only if a case changes shape).
4. Rewrite the manifest entries you change; add your old → new rows to
   the w20 tables.
5. Rule 1a for every setter you touch.

Don't rename input procs (mouse/touch/gamepad, the next card) beyond their
vector types if they return `Float2` today: switch them to `Vec2` and stop.

## You own

`src/kit/*.nim` (not `ffi/` unless a binding signature must change),
`src/kit/private/`, `demos/`, `tests/`, `tests/diff/probe.nim`,
`tools/kitref/probe.c`, `src/kit.nim`, and in `docs/PORTING.md` the
manifest entries you change, rows in the w20 tables, and Gaps rows.

## Rules

- Natural code, no workarounds; Nimony problems get `# GAP: …`, a Gaps row
  and a draft with `nimony-bug-reporting` (check the docs first).
- No behaviour change beyond types and shapes. Public procs do not raise.
  No single-use helpers.
- Use `--nimcache:nimcache/w20v-vectors` (`-d:release`:
  `nimcache/w20v-vectors-rel`). Build and run the tests you touched, debug
  and release, compile every demo, run `sh tests/diff/compare.sh`. Don't
  run `tests/run.sh` or the demo scripts. Don't commit.

## Report

Old → new table, the ui widget and color3f/color4f decisions, how C
receives vectors, files touched, gaps, commands run and results.
