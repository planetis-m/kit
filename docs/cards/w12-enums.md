# Task card: w12-enums (closed sets become enums, flags become bools)

You are `w12-enums`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the sections
*Names and service access* (its enum and bool bullets are your rule),
*Strings and C (w11)*, *API redesign (w11)* and *Enums and bools (w12)*,
and the manifest entries of the modules you change. Then the skills
`nimony-porting`, `nim-style-guide`, `nim-api-design` and `nim-testing`.
KIT's source is `/home/ageralis/Projects/kit` (read-only).

## Problem

KIT is C: a choice among a few options is an `int` (`gizmoMode == 0 …
elif gizmoMode == 1`), a string whose first letter counts (`font.align(f,
"c")`), or a sign bit; a yes/no is `1`/`0`. In Nimony a closed set is an
enum and a yes/no is a `bool`.

## Deliverable

1. Every site in *Enums and bools (w12)* in `docs/PORTING.md`.
2. Read every module under `src/kit/` (not `ffi/`) and every demo for more
   sites of the same kind: an integer, `char` or string parameter, field,
   result or local that only ever holds a few named choices; an `int`
   that is really a `bool`. Convert those too, and list each in your
   report. Leave real quantities alone: counts, indices, sizes, the number
   of the button a prompt returns, channel and finger counts, loop indices.
3. Enum style as `Key` (`docs/STYLE.md`): `{.pure.}`, unqualified
   PascalCase values, ordinals equal to the C constant where the value
   crosses into C (so the binding call is `cint(ord(x))` or a direct
   conversion, never a `case` table); an enum that never reaches C gets
   default ordinals.
4. A setter/getter that KIT folds into one proc taking an optional mode and
   returning the current one (`font.align(f, mode = ""): char`) becomes two
   overloads: `align(f: Font): Align` and `align(f: Font; a: Align)`.
5. C bindings keep their C types (`cint`, `uint32`); the conversion happens
   at the call.
6. Update every caller (library, demos, tests, `tests/diff/probe.nim` and
   `tools/kitref/probe.c`; a probe case whose label or argument type changes
   keeps comparing the same behaviour), and rewrite the manifest entries of
   the modules you change.

## You own

`src/kit/*.nim` (not `ffi/`), `src/kit/private/`, `demos/`, `tests/`,
`tests/diff/probe.nim`, `tools/kitref/probe.c`, and in `docs/PORTING.md`
the manifest entries you change plus Gaps rows for your files.

## Rules

- Follow `nimony-porting`: natural code, no workarounds; a Nimony problem
  gets `# GAP: …`, a Gaps row and a draft with `nimony-bug-reporting`.
  Check Nimony's docs first: documented behaviour is not a bug.
- Public procs do not raise. No single-use helper procs, no `case` tables
  that only map an enum back to the C constant it could equal.
- Don't change behaviour beyond the type: the same choices do the same
  thing.
- Use `--nimcache:nimcache/w12-enums` (`-d:release` builds in
  `nimcache/w12-enums-rel`). Build and run the tests of every module you
  touched, debug and release, compile every demo, and run
  `sh tests/diff/compare.sh`. Don't run `tests/run.sh` or the demo
  scripts; the lead runs everything. Don't commit.

## Report

Each site converted (before → after, file), the ones you found beyond the
list, files touched, gaps, commands run and results (probe line count).
