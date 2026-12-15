# Task card: w11-facade

You are `w11-facade`, one of the agents working on the KIT → Nimony port.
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

The rows of *API redesign (w11)* for `kit`'s exports, `input`'s engine
state, `debugdraw` and `ddgizmo`'s names.

1. `src/kit.nim` exports no `ffi` module. New `src/kit/sdl.nim` imports and
   exports the SDL binding modules (`sdl_core`, `sdl_runtime`, `sdl_system`,
   `sdl_video`, `sdl_input`, `sdl_gesture`, `sdl_gpu`, `ttf`, … whatever
   `kit.nim` exported). Every demo that calls SDL adds `import kit/sdl`;
   one that calls cimgui adds `import kit/ffi/cimgui`. Where a demo uses SDL
   only for something KIT already offers (`SDL_EVENT_QUIT` when the event
   has `ev.quit`, `SDL_Log` when `os.log` does it), use KIT's and drop the
   import.
2. Move `input`'s engine state (the list in the table) to
   `src/kit/private/` (one module, e.g. `private/inputstate.nim`); the
   library modules that use it import it from there. `input` keeps the
   enums.
3. Delete `debugdraw.nim`; callers use `dd`'s procs. Then check whether
   `kit` can export `dd` so programs need no extra `import kit/dd` (the
   Gaps row about qualified access through a re-exported module): if
   unqualified calls work through the façade, export it and drop the
   extra imports; if not, keep them and the row.
4. `ddgizmo`: drop the `gizmo` prefix from its exported procs.
5. In the files you own, also apply *Strings and C (w11)*.

## You own

`src/kit.nim`, `src/kit/sdl.nim` (new), `src/kit/private/` (new files),
`src/kit/{input,keyboard,mouse,gamepad,rumble,touch,gesture,app,dd,ddcore,ddgizmo,debugdraw}.nim`
(for imports and the renames; `w11-strings` already applied the string
rules to most of them), every demo under `demos/`, and the tests and probe
entries of your modules (`tinput`, `tkeyboard`, `ttouch`, `tddcore`,
`tddgizmo`, `tdebugdraw`, …).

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
- Use `--nimcache:nimcache/w11-facade` (`-rel` for release). Build and run the
  tests of every module you touched, debug and release, compile every demo
  you touched, and run `sh tests/diff/compare.sh`. Don't run
  `tests/run.sh` or the demo scripts; the lead runs everything. Don't
  commit.

## Report

The exported API you changed (before → after), files touched, gaps, the
commands you ran and their results (including the probe line count).
