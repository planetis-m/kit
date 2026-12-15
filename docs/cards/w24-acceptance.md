# Task card: w24-acceptance (rebuild the acceptance matrix for the current API)

You are `w24-acceptance`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, `docs/PORTING.md` (the API manifest and
the *w20d-names old → new* table) and the skill `nim-testing`.

## Goal

`tests/acceptance.md` was written in Wave 1. It lists module names, procs
and constants that have since been renamed, merged or deleted (`types.Black`,
`display.*`, `keyboard.down`, `render.open`, …) and its test/debug/release
columns are mostly empty. Rebuild it so it matches the current API and says
which test covers each public name.

## Deliverable

1. One section per current module in `src/kit/` (the modules `src/kit.nim`
   exports, plus `kit/sdl` if programs import it), one row per public name
   (proc, template, type, const, enum) as it is now. Get the list from the
   source (`grep` the exported `*` names), not from the old file.
2. Columns: `Item` (current name, unqualified), `KIT name` (from the
   *w20d-names old → new* table or the manifest; `—` if kit has none),
   `Covering test` (the `tests/t*.nim` file and block that exercises it;
   find it with `grep`), `Debug`, `Release`, `Notes`.
3. Fill `Debug`/`Release` by running each test file you cite once in each
   mode: `nimony c -r [-d:release] --nimcache:nimcache/w24-acceptance[-rel]
   -p:src tests/<t>.nim` with `SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy`.
   Write `ok`/`FAIL`. A name no test calls gets an empty test cell and
   `untested` in Notes.
4. A demos section: each `demos/demo*.nim`, the `demos/run*.sh` script that
   runs it, and its result from one run of that script's rule for it (read
   the scripts; build and run each demo once, don't run the scripts whole).
5. A short summary at the top: counts of tested/untested names per module,
   and the list of untested public names.

Don't change any test or source file. If you find a test that fails, report
it; don't fix it.

## You own

`tests/acceptance.md` only.

## Rules

Don't commit. Don't run `tests/run.sh` (other work may be running).

## Report

The summary, the untested names, any failing test, commands run.
