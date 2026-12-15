# Task card: w20a-media (names and modules)

You are `w20a-media`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the sections
*Names and service access*, *Accessors and results (w14)*, *Paths (w18)*,
*Names and modules (w20)* (your contract) and the manifest entries of the
modules you change. Then the skills `nimony-porting`, `nim-style-guide`,
`nim-api-design`, `nim-code-organization` and `nim-testing`. For naming
taste, raylib's API (one global window, verb-phrase names, resources as
values) is the reference the contract follows. KIT's source is
`/home/ageralis/Projects/kit` (read-only).

## Deliverable

1. Apply rules 1, 1b and 5 for `image` (`image`, `texture`, `webcam`), `font`, `audio` (`audio`, `speaker`, `listener`) and `color` (`color`, `palette`), and rule 1b everywhere a color crosses the API (this card may change the color type in `ddcore` and `ui` too).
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
6. Where the contract leaves a choice to you, pick, and give the reason in
   the report.

## You own

`src/kit/{image,texture,webcam,font,audio,speaker,listener,color,palette}.nim` (merge into `image`, `font`, `audio`, `color`; delete the merged files), the callers listed in 3, `src/kit.nim`, `tools/kitref/probe.c`,
and in `docs/PORTING.md` the manifest entries you change, your old → new
table and Gaps rows for your files.

## Rules

- Natural code, no workarounds; a Nimony problem gets `# GAP: …`, a Gaps
  row and a draft with `nimony-bug-reporting`. Check the docs first:
  documented behaviour is not a bug.
- Don't change behaviour beyond names, module placement and the shapes
  the contract states. Public procs do not raise. No single-use helpers.
- Don't rename what other w20 cards own unless a clash forces it; say so.
- Use `--nimcache:nimcache/w20a-media` (`-d:release`: `nimcache/w20a-media-rel`).
  Build and run the tests of every module you touched, debug and release,
  compile every demo, and run `sh tests/diff/compare.sh`. Don't run
  `tests/run.sh` or the demo scripts; the lead runs everything. Don't
  commit.

## Report

The old → new table (also in `docs/PORTING.md`), modules merged and
deleted, choices you made and why, clashes found, gaps, files touched,
commands run and results (probe line count).
