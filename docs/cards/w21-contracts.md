# Task card: w21-contracts (prove bounds in hot loops with staticContracts)

You are `w21-contracts`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, `docs/PORTING.md` (the manifest entries
of the modules you change and the Gaps table), then the skills
`nimony-static-contracts` (your main reference: read it and every file in
its `references/`), `nimony-porting`, `nim-style-guide` and `nim-testing`.
In /home/ageralis/Projects/nimony (read-only; never build or write there)
read `doc/` on `staticContracts`, `requires`, `ensures`, `{.assert.}` and
`{.assume.}`.

## Goal

Indexing in per-frame and per-element loops carries no runtime bounds
check because the compiler proves it, not because checks are turned off.
Never `--boundchecks:off`, `-d:danger` or `{.push boundChecks: off.}`.

## Where (indexing counts in hot loops, highest first)

`src/kit/ddcore.nim` (line buffers, clipping, Hershey glyph strokes, label
layout, grid/ring/sphere generation), `src/kit/private/inputstate.nim`
(per-frame key/button/touch state arrays), `src/kit/ui.nim` and
`src/kit/imgui.nim` (per-frame widget arrays, bitmask loop), `src/kit/fx.nim`
(passes and uniforms), `src/kit/image.nim` (pixel and channel loops),
`src/kit/ddgizmo.nim`, `src/kit/private/trace.nim`, `demos/demo11_bvh.nim`,
`demos/demo10_sprite.nim`. Check every other module for loops over arrays
or strings too, and include what you find.

## Deliverable

1. For each module above: make every index in a loop or per-frame path
   provable, using the skill's shapes (named and guarded offsets,
   independent counters, templates instead of Boolean funcs, re-guard after
   `proc` calls on `var` state, `requires` on leaf helpers, `{.assert.}`
   for facts the code already ensures). `{.assume.}` only for a bound the
   code itself guarantees (never for input-decided values; guard those).
2. Add `{.feature: "staticContracts".}` to every module where all
   obligations prove. Where a module can't be fully proven yet, prove its
   hot procs and list what remains undecided and why.
3. Show the effect: for at least `ddcore`'s line push/clip/draw path, the
   `inputstate` update and the `image` pixel loop, compare the generated C
   before and after (in your nimcache) and say which index checks
   (`raiseIndexError`/bounds tests) disappeared from inner loops. Then time
   a representative workload (e.g. `tests/tddcore.nim`'s scenes or a small
   bench under `bench/` that pushes N lines, clips and draws) with
   `-d:release`, checks on, before and after.
4. Behaviour must not change: every existing test, the differential tests
   against KIT's C (`tddcore`, `tddgizmo`) and `sh tests/diff/compare.sh`
   must still pass. Proof-driven loop changes shift boundary behaviour:
   where you reshape a loop, add a test at the boundary (empty, one
   element, full buffer, last index).
5. A shape that should prove but doesn't, after checking the skill's
   references and Nimony's docs: write the natural code, `# GAP: …`, a
   Gaps row, and a draft with `nimony-bug-reporting` in `docs/bugs/` with a
   minimal probe file built outside the repo's sources.

## You own

The modules listed above and any other `src/kit/` module whose loops you
prove, `src/kit/private/`, `demos/`, `tests/`, `bench/`, `docs/bugs/` (new
drafts only), and in `docs/PORTING.md` a new section *Static contracts
(w21)* (what is proven, the measured effect, what remains) plus Gaps rows
for your files.

## Rules

- No API changes; no renames. Natural code, no workarounds. No single-use
  helpers (templates the skill asks for are fine).
- Use `--nimcache:nimcache/w21-contracts` (`-d:release`:
  `nimcache/w21-contracts-rel`); `nimony check` for proof iterations.
  Build and run the tests of every module you touched, debug and release,
  compile every demo, and run `sh tests/diff/compare.sh`. Don't run
  `tests/run.sh` or the demo scripts; the lead runs everything. Don't
  commit.

## Report

Per module: proven or partially proven (what remains and why); the C
before/after for the three paths; timings before/after; reshaped loops and
the boundary tests added; gaps and drafts; files touched; commands run and
results.
