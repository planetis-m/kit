# Task card: w20d-app (names and modules)

You are `w20d-app`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the sections
*Names and service access*, *Accessors and results (w14)*, *Paths (w18)*,
*Names and modules (w20)* (your contract) and the manifest entries of the
modules you change. Then the skills `nimony-porting`, `nim-style-guide`,
`nim-api-design`, `nim-code-organization` and `nim-testing`. For naming
taste, raylib's API (one global window, verb-phrase names, resources as
values) is the reference the contract follows. KIT's source is
`/home/ageralis/Projects/kit` (read-only).

## Deliverable

1. Apply rules 2, 5 and 6: `app` (`app`, `window`, `render`, `timer`), clashes and qualifier-dependent names in `ease`, `fx`, `ui`, `imgui`, `dd` (`ddcore`, `ddgizmo`), `thread`, `types`; then the check of rule 6 over every demo.
Rule 1a: every window/render/fx setter returns nothing (`setWindowTitle`, `setFullscreen`, `setVsync`, `setPassEnabled` …); callers that used the echoed value call the getter.
2. Update `src/kit.nim` (the facade) for merged and deleted modules.
3. Rewrite every caller in `src/kit/`, `demos/`, `tests/` and
   `tests/diff/probe.nim` to the new names, without module qualifiers for
   the names you own. Tests of merged modules may merge too (one test file
   per new module); keep every assertion's meaning.
4. `tools/kitref/probe.c` only if a probe case changes shape; the probe
   output must stay identical (`sh tests/diff/compare.sh`).
5. Rewrite the manifest entries of the modules you change and add an
   old → new table for your modules to *Names and modules (w20)* (one row
   per public name, so a reader can find where a KIT call went).
6. In `types`: delete the `Uint24`/`Uint53` aliases and constants if nothing needs them, and replace the generic `rect`/`quat` constructors (KIT's casting macros) with `float32` parameters, as `vec2`/`vec3`/`vec4` already are.
6c. `fx`'s built-in full-screen vertex shader (`FullQuadSpv`, a hand-written byte table) becomes `staticRead` of a `.spv` file kept next to `fx.nim` (write the bytes out once, identical).
6b. Local `let`s that hold only a literal and name a fixed number (`let segs = 32` in `ddcore`/`ddgizmo`, `let w640 = 640` in `demo01_triangle`, and the like) become `const`.
6d. Rule 7 of *Names and modules (w20)*: `Pass` and `Webcam` handle types,
   `Duration` parameters with `milliseconds`/`seconds` in `types`, and
   `Event` as an object variant. Rewrite every callback in `demos/` and
   `tests/` to `case ev.kind`; keep each test's meaning.
7. Where the contract leaves a choice to you, pick, and give the reason in
   the report.

## You own

`src/kit/{app,window,render,timer,ease,fx,ui,imgui,dd,ddcore,ddgizmo,thread,types,kitapi}.nim`, and in `src/kit/{image,input,color}.nim` only the rule-7 changes,, `src/kit/private/`, the callers listed in 3, `src/kit.nim`, `tools/kitref/probe.c`,
and in `docs/PORTING.md` the manifest entries you change, your old → new
table and Gaps rows for your files.

## Rules

- Natural code, no workarounds; a Nimony problem gets `# GAP: …`, a Gaps
  row and a draft with `nimony-bug-reporting`. Check the docs first:
  documented behaviour is not a bug.
- Don't change behaviour beyond names, module placement and the shapes
  the contract states. Public procs do not raise. No single-use helpers.
- Don't rename what other w20 cards own unless a clash forces it; say so.
- Use `--nimcache:nimcache/w20d-app` (`-d:release`: `nimcache/w20d-app-rel`).
  Build and run the tests of every module you touched, debug and release,
  compile every demo, and run `sh tests/diff/compare.sh`. Don't run
  `tests/run.sh` or the demo scripts; the lead runs everything. Don't
  commit.

## Report

The old → new table (also in `docs/PORTING.md`), modules merged and
deleted, choices you made and why, clashes found, gaps, files touched,
commands run and results (probe line count).
