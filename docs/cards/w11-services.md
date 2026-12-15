# Task card: w11-services

You are `w11-services`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the sections
*Names and service access*, *Strings and C (w11)*, *API redesign (w11)*,
*Nimony behaviour, not C behaviour*, *Command line* and the manifest entries
of your modules. Then the skills `nimony-porting`, `nim-style-guide`,
`nim-api-design`, `nimony-sso-strings`, `nimony-error-handling` and
`nim-testing`. KIT's source is `/home/ageralis/Projects/kit` (read-only);
Nimony's stdlib is `/home/ageralis/Projects/nimony/lib` (read-only).

The port is moving from KIT's C-shaped API to an idiomatic Nimony one. The
lead has written the contract; you implement your part of it.

## Deliverable

The rows of *API redesign (w11)* for: `clock` (replacing `elapsed` and
`sleep`), `kit` timing (`kitapi.nim`), `random`, `endian`, `thread.cores`,
`asserts`, `types.uint24`/`uint53`, `ui.clampf`/`clampi`/`floatabs`.

- `clock.nim` is a new module; delete `elapsed.nim` and `sleep.nim` and
  update `src/kit.nim`'s import/export lists for the modules you add or
  delete (only those lines).
- `clock.elapsed()` keeps `elapsed`'s rule that time starts at import.
  `clock.sleep(d)` keeps KIT's precise delay (`SDL_DelayPrecise`, it takes
  nanoseconds).
- In the files you own, also apply *Strings and C (w11)* (rules 3, 4, 6).

## You own

`src/kit/{clock,elapsed,sleep,kitapi,random,endian,thread,asserts,types,ui}.nim`,
the import/export lines of `src/kit.nim` for those modules, every caller of
the names you change (other library modules, `demos/`, `tests/`,
`tests/diff/probe.nim` and `tools/kitref/probe.c`), and the tests of your
modules (`ttime`, `trandom`, `tendian`, `tthread`, `ttypes`, `tos`, `tui`,
`tease`, … find them; rename `ttime` to `tclock` if it only tests `clock`).

## Rules

- Follow `nimony-porting`: natural code, no workarounds; a Nimony problem
  gets `# GAP: …`, a Gaps row and a draft with `nimony-bug-reporting`.
  Before calling something a Nimony bug, check the stdlib's doc comments and
  `doc/` in the Nimony checkout: documented behaviour is not a bug.
- Public procs do not raise. No single-use helper procs, no wrappers that
  only rename.
- Keep the behaviour of everything you do not rename; this is not a bug-fix
  pass.
- Rewrite the manifest entries of your modules in `docs/PORTING.md` to the
  new API. Don't edit other sections, except Gaps rows for your files.
- Use `--nimcache:nimcache/w11-services` (`-rel` for release). Build and run the
  tests of every module you touched, debug and release, compile every demo
  you touched, and run `sh tests/diff/compare.sh`. Don't run
  `tests/run.sh` or the demo scripts; the lead runs everything. Don't
  commit.

## Report

The exported API you changed (before → after), files touched, gaps, the
commands you ran and their results (including the probe line count).
