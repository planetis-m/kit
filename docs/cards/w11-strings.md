# Task card: w11-strings

You are `w11-strings`, one of the agents working on the KIT → Nimony port.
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

1. *Strings and C (w11)* in every file under `src/kit/` (not `ffi/`) that
   the earlier worker `w11-services` did not own: the parameter-shadowing
   `toCString` idiom, `$p` for C strings with every nil branch removed,
   `readRawData`/`beginStore` for bytes, and no variadic printf. Read each
   file; don't only grep.
2. The rows of *API redesign (w11)* for `os.die` → `dialog.fatal`,
   `dialog.loadfile`/`savefile`/`folder` → `openFile`/`saveFile`/
   `openFolder`, `dialog.sdlCheck` → `src/kit/private/`, and `strings`
   (`match` with `ignoreCase`, `count` deleted, `hash` → `fnv1a`).
3. Demos that call `os.die` are programs: they report with `quit(msg)`
   (see *Command line*), not `dialog.fatal`.

## You own

`src/kit/*.nim` except `clock`, `kitapi`, `random`, `endian`, `thread`,
`types`, `ui` (owned by `w11-services`, already merged); new files in
`src/kit/private/`; every caller of the names you change (library, `demos/`,
`tests/`, `tests/diff/probe.nim`, `tools/kitref/probe.c`), and the tests of
your modules (`tos`, `tstrings`, `tplatform`, `tdialog`, … find them). Don't
touch `src/kit/ffi/` or `src/kit.nim`.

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
- Use `--nimcache:nimcache/w11-strings` (`-rel` for release). Build and run the
  tests of every module you touched, debug and release, compile every demo
  you touched, and run `sh tests/diff/compare.sh`. Don't run
  `tests/run.sh` or the demo scripts; the lead runs everything. Don't
  commit.

## Report

The exported API you changed (before → after), files touched, gaps, the
commands you ran and their results (including the probe line count).
