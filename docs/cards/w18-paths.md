# Task card: w18-paths (Path everywhere, std/appdirs, no string paths)

You are `w18-paths`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the sections
*Names and service access*, *Strings and C (w11)*, *Accessors and results
(w14)*, *Paths (w18)* (your contract) and the manifest entries of the
modules you change. Then the skills `nimony-porting`, `nim-style-guide`,
`nim-api-design`, `nimony-error-handling` and `nim-testing`. In
/home/ageralis/Projects/nimony (read-only; never build or write there) read
`lib/std/paths.nim`, `lib/std/appdirs.nim`, `lib/std/dirs.nim`,
`lib/std/files.nim` and how `lib/std` and `src/` use `Path`. KIT's source
is `/home/ageralis/Projects/kit` (read-only).

## Deliverable

1. Every row of *Paths (w18)*. Every public proc, result and field in
   `src/kit/` that holds a file or folder location takes or returns `Path`.
2. Joining with `/`; no `& "/"`, no trailing-separator conventions, no
   hand-written splitting of paths (`splitFile`, `extractFilename`,
   `changeFileExt`, `parentDir` instead).
3. `folder`: use `std/appdirs` where it covers a folder (home, and add
   config, data, cache and temp only by re-exporting or pointing callers at
   `std/appdirs`, not by wrapping). SDL keeps the folders the stdlib lacks.
   Delete wrappers that only rename a stdlib proc.
4. `font.open` takes `openArray[Path]`; callers pass an array.
5. Errors keep the existing contract (public procs do not raise): where a
   stdlib proc raises, handle it as the module does today.
6. Update every caller (library, demos, tests, `tests/diff/probe.nim`,
   `tools/kitref/probe.c` if a probe case changes shape; probe output must
   stay identical) and rewrite the manifest entries you change.
7. If `std/paths`/`dirs`/`files`/`appdirs` lacks something natural code
   needs (e.g. `fileExists` on a `Path`), use `$p` at that one call, note it
   in your report, and check whether it is a documented choice before
   drafting a report with `nimony-bug-reporting` (a missing overload is a
   feature request, not a bug; draft it as such in `docs/bugs/`).

Don't touch `ddcore`, `ddgizmo`, `dd`, `types` vector code or the vector
tests: another card owns them next.

## You own

`src/kit/*.nim` (not `ffi/`, not `ddcore.nim`/`ddgizmo.nim`/`dd.nim`),
`src/kit/private/`, `demos/`, `tests/` (not `tddcore.nim`/`tddgizmo.nim`),
`tests/diff/probe.nim`, `tools/kitref/probe.c`, `docs/bugs/` (new drafts
only), and in `docs/PORTING.md` the manifest entries you change, rows you
add to *Paths (w18)*, and Gaps rows for your files.

## Rules

- Natural code, no workarounds. No single-use helpers. No changes outside
  this card.
- Use `--nimcache:nimcache/w18-paths` (`-d:release` builds in
  `nimcache/w18-paths-rel`). Build and run the tests of every module you
  touched, debug and release, compile every demo, and run
  `sh tests/diff/compare.sh`. Don't run `tests/run.sh` or the demo scripts;
  the lead runs everything. Don't commit.

## Report

Each change (before → after, file), the stdlib procs now used, wrappers
deleted, places that still pass `$p` and why, gaps and drafts, files
touched, commands run and results (probe line count).
