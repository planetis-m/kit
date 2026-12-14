# Task card: w1-demos (Wave 1C, demo ports)

You are `w1-demos`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it, especially the example program under *Layer 4* and the notes
after it), then the skills `nimony-porting`, `nimony-nim2-differences`,
`nim-style-guide`, `nim-testing`, `nimony-bug-reporting`,
`nimony-sso-strings`.

Every Wave 1 service is in the tree and committed; `import kit` gives all of
them plus the raw SDL3/SDL3_ttf bindings. Read `src/kit.nim` and the modules
you call. You do not edit anything under `src/`.

## You own

- `demos/<name>.nim`, one per KIT demo below, and `demos/mesh.nim` (port of
  the demo helper `demos/_mesh.h`)
- `demos/run.sh` (smoke runner)
- new files under `docs/bugs/`; rows appended to the Gaps table

## KIT source slice

`demos/00_entrypoints.c`, `01_empty.c`, `01_loop.c`, `01_tray.c`,
`01_triangle.c`, `01_undecorated.c`, `01_vsync.c`, `02_list.c`,
`03_audio.c`, `04_webcam.c`, `08_font.c`, and the helper `_mesh.h`. Art and
fonts stay in the KIT tree: refer to them by path relative to the KIT root,
exactly as the C demos do, and run the demos with the KIT root as the
working directory (the runner `cd`s there; it never writes there).

## Deliverable

- Each demo ports the C demo line for line: same entry points (with
  `app.main(fn, "<file>.c")`, keeping KIT's multiple-entry files like
  `00_entrypoints` and its `--main=N` selection), same calls, same output.
  End each file with `syncio.quit app.run()`. KIT demo idioms: `ONCE`
  becomes a module-level flag, `static` locals become module globals (with
  `{.feature: "assumeSync".}`), `if(ev.tick)` becomes `ev.tick > 0`.
- Raw SDL calls the demos make (tray, hit test, `SDL_RenderFillRect`,
  `TTF_*` text engine, …) go through the bindings `import kit` exports. If
  one is missing from `src/kit/ffi/`, do not declare it in your demo: list it
  in your report with the demo that needs it, and skip that part of the demo
  with a `# GAP:`-style comment `# MISSING BINDING: <name>` so the lead can
  route it to the binding's owner.
- `demos/run.sh [name…]`: builds each demo in debug and release
  (`--nimcache:nimcache/w1-demos[-rel]`, `-p:<repo>/src`), then runs each
  binary from the KIT root under `SDL_VIDEO_DRIVER=dummy
  SDL_AUDIO_DRIVER=dummy` with `timeout 3`. A demo passes when it builds and
  is either still running at the timeout (exit 124) or exits 0 by itself;
  any other exit or a crash fails. It prints `pass`/`FAIL` per demo and mode
  and a summary. `02_list` is run with an argument (`*.c`), and
  `00_entrypoints` with each of `--main=0` … `--main=3`.

## Acceptance

```sh
sh demos/run.sh
```

All demos pass in both modes. Report the summary, the list of missing
bindings, and, for each demo, anything you could not port exactly.

Depends on: all of Wave 1 (done). Budget: about 1,100 KIT lines of demo code.
