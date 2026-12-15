# Task card: w13-sets-options (bit flags become sets; options-object proposals)

You are `w13-sets-options`, one of the agents working on the KIT → Nimony
port. Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the
section *Names and service access* (its last bullets, about enums, bools,
sets and options objects, are your rule), *Strings and C (w11)*, *API
redesign (w11)*, *Enums and bools (w12)* and the manifest entries of the
modules you change. Then the skills `nimony-porting`, `nim-style-guide`,
`nim-api-design` and `nim-testing`. KIT's source is
`/home/ageralis/Projects/kit` (read-only).

## Problem

KIT is C: several on/off choices are bits of one integer (`UiOpen or
UiMenus`, `(mask and (1'u64 shl g)) != 0`), and a proc with many settings
takes them as a row of bare positional numbers
(`render.open(640, 480, 0.75, 0)`). In Nimony the first is a `set`, the
second an options object or named parameters.

## Deliverable

1. Sets. Known sites:
   - `ui`: `UiOpen`, `UiMenus`, `UiCenter`, `UiTransparent`, `UiFullscreen`
     → `UiFlag {.pure.}` enum and `set[UiFlag]` for `ui.window(label;
     flags: var set[UiFlag])`, `ui.panel(label; flags: set[UiFlag])` and
     everything that tests them (`demo09_postfx`'s `postfxOpen = 1`
     becomes `{Open}`).
   - `render.open`'s `flags: uint64` (SDL window flags) → a set of a
     window-option enum covering the SDL window flags a program may pass;
     convert to `SDL_WindowFlags` at the call.
   - `ddcore` `Context.groupMask: uint64` → `set[0..63]` (or a named range
     type); `setGroupVisible` and the culling tests use `in`/`incl`/`excl`.
   - `ui.bitmask(label; numbits; bits: pointer)` → typed, no `pointer`:
     overloads over `var uint8`/`uint16`/`uint32`/`uint64`, or a `var` set.
   Then read every module under `src/kit/` (not `ffi/`) and every demo for
   more integers used as bit sets, and convert them too.
2. Options objects: proposals only, no code changes. The lead and the user
   decide each case. Look at the public procs whose real calls (in demos,
   tests and the library) read badly: bare numbers whose meaning a reader
   can't see, same-typed parameters a caller can swap. For each candidate
   write: the proc, two or three real calls as they read today, what they
   would read like as an options object and as named parameters, and your
   recommendation with the reason, including "leave it" when the change
   doesn't make the calls clearer. `render.open(640, 480, 0.75, 0)` is the
   first to look at; `render.open`'s flags become a set (item 1) either
   way. Don't propose anything for procs whose calls already read well.
3. C bindings keep their C types; conversions happen at the call.
4. Update every caller (library, demos, tests, `tests/diff/probe.nim` and
   `tools/kitref/probe.c`; probe cases keep comparing the same behaviour),
   and rewrite the manifest entries of the modules you change. Add rows for
   your set sites to a new table *Sets (w13)* placed after *Enums and bools
   (w12)* in `docs/PORTING.md`. The options proposals go in your report,
   not in `PORTING.md`.

## You own

`src/kit/*.nim` (not `ffi/`), `src/kit/private/`, `demos/`, `tests/`,
`tests/diff/probe.nim`, `tools/kitref/probe.c`, and in `docs/PORTING.md`
the manifest entries you change, the new table, and Gaps rows for your
files.

## Rules

- Follow `nimony-porting`: natural code, no workarounds; a Nimony problem
  gets `# GAP: …`, a Gaps row and a draft with `nimony-bug-reporting`.
  Check Nimony's docs first: documented behaviour is not a bug.
- Public procs do not raise. No single-use helper procs.
- Don't change behaviour beyond the types and the call shape.
- Use `--nimcache:nimcache/w13-sets-options` (`-d:release` builds in
  `nimcache/w13-sets-options-rel`). Build and run the tests of every module
  you touched, debug and release, compile every demo, and run
  `sh tests/diff/compare.sh`. Don't run `tests/run.sh` or the demo scripts;
  the lead runs everything. Don't commit.

## Report

Each set site (before → after, file), the options-object proposals,
files touched, gaps, commands run and results (probe line count).
