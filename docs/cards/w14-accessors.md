# Task card: w14-accessors (read/write overloads, bool input queries, no out-parameters)

You are `w14-accessors`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the section
*Names and service access*, *Strings and C (w11)*, *Enums and bools (w12)*,
*Sets and options (w13)*, *Accessors and results (w14)* (your contract) and
the manifest entries of the modules you change. Then the skills
`nimony-porting`, `nim-style-guide`, `nim-api-design` and `nim-testing`.
KIT's source is `/home/ageralis/Projects/kit` (read-only).

## Deliverable

Every row of *Accessors and results (w14)*:

1. Split each proc that reads when given a magic default (`-1`, `-2`) into a
   read overload with no extra arguments and a write overload. Keep the
   write overload's result where KIT returns the new value and callers use
   it; otherwise no result.
2. `WindowState`, `Cursor` and the vsync mode as `{.pure.}` enums (ordinals
   equal to the C constants where they reach C). `mouse.cursor` no longer
   wraps with `mod`.
3. Input queries that mean yes or no return `bool`; analog values stay
   `float32`. Read each proc to decide which it is; list your decisions.
4. `ui`'s `*End` procs return nothing; drop the `discard` at callers.
5. `image.open` returns an `Image` object; `image.close` takes it (or its
   pixels) and frees manually as today. `ddcore.getViewport()` returns a
   tuple. `webcam.close` takes the id by value.
6. `fx.uniform` / `fx.setUniform` as in the table; no pointer into internal
   state.
7. Look for more of the same kinds in every module and demo (a reader proc
   with a magic default, a `float32`/`int` meaning yes or no, an out-
   parameter, a result that is always the same, a getter wrapping a plain
   variable that could be a public field) and fix those too; list them.
   Raw pointers and handles that exist so programs can call C (`handle()`,
   `setHandle`, `dll.load`, `thread.create`'s callback) stay as they are.
8. Update every caller (library, demos, tests, `tests/diff/probe.nim` and
   `tools/kitref/probe.c`; probe cases keep comparing the same behaviour),
   and rewrite the manifest entries of the modules you change.

## You own

`src/kit/*.nim` (not `ffi/`), `src/kit/private/`, `demos/`, `tests/`,
`tests/diff/probe.nim`, `tools/kitref/probe.c`, and in `docs/PORTING.md`
the manifest entries you change, rows you add to *Accessors and results
(w14)*, and Gaps rows for your files.

## Rules

- Follow `nimony-porting`: natural code, no workarounds; a Nimony problem
  gets `# GAP: …`, a Gaps row and a draft with `nimony-bug-reporting`.
  Check Nimony's docs first: documented behaviour is not a bug.
- Public procs do not raise. No single-use helper procs. Don't add options
  objects or other changes outside this card.
- Don't change behaviour beyond the types and the call shape.
- Use `--nimcache:nimcache/w14-accessors` (`-d:release` builds in
  `nimcache/w14-accessors-rel`). Build and run the tests of every module
  you touched, debug and release, compile every demo, and run
  `sh tests/diff/compare.sh`. Don't run `tests/run.sh` or the demo scripts;
  the lead runs everything. Don't commit.

## Report

Each change (before → after, file), the bool/float decisions, the extra
sites you found, files touched, gaps, commands run and results (probe line
count).
