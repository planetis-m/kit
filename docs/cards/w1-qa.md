# Task card: w1-qa (Wave 1A, test harness, acceptance matrix, KIT reference build)

You are `w1-qa`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it), then the skills `nimony-porting`, `nim-testing`,
`nimony-nim2-differences`, `nim-style-guide`, `nimony-bug-reporting`.

Other agents are writing the modules under `src/kit/` and their own
`tests/t<module>.nim` right now. You do not write or fix those. You build
the harness around them and a way to compare the port against KIT itself.

## You own

- `tests/run.sh`
- `tests/acceptance.md`
- `tools/kitref/` (scripts and C probe sources; build outputs go to
  `build/kitref/`, which git ignores)
- `tests/diff/` (Nimony twins of the C probes, and the comparison script)

## Deliverable 1: `tests/run.sh`

Runs every `tests/t*.nim` (or the ones named on the command line) in debug
and in release, with `SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy`,
`--nimcache:nimcache/qa` and `nimcache/qa-rel`, `-p:src`. A test passes when
it exits 0 and its last output line is `ok`; `skip: <reason>` as the last line
counts as skipped. Prints one line per test and mode (`pass`/`FAIL`/`skip`)
and a summary, exits non-zero on any failure, and keeps each failing test's
full output in `nimcache/qa/logs/<test>-<mode>.log`. Plain POSIX `sh` or
`bash`, no other dependencies.

## Deliverable 2: `tests/acceptance.md`

One row per service member in the API manifest of `docs/PORTING.md`
(Wave 1 services), and one row per Wave 1 demo (`00_entrypoints`, all
`01_*`, `02_list`, `04_webcam`, `08_font`), with columns: item, owner,
covering test (empty for now), debug, release, notes. Fill in the owners
from the brief's module table. Also list, per demo, which services and raw
SDL calls it uses (grep `demos/*.c`), so the demo ports can be planned.

## Deliverable 3: KIT reference build and differential probes

The goal is to compare the port byte for byte against KIT on the same
inputs, for the pure functions that do not need a window.

1. `tools/kitref/build.sh`: build KIT from its sources into `build/kitref/`
   with `gcc`/`g++` against the system SDL3, SDL3_ttf and SDL3_net
   (`pkg-config sdl3 sdl3-ttf sdl3-net`). Never write inside the KIT tree,
   and make sure the include path picks the system SDL3 headers, not
   KIT's `3rd/SDL3` copy. Find the smallest set of KIT translation units
   that links (read `kit.c`, `kits.c`, `kits.h`, `docs/CMakeLists.txt`; ImGui
   may need `3rd/hey_imgui.cc` compiled with `g++`). If KIT cannot be built
   on Linux without changing its sources, stop, and report exactly what
   fails.
2. `tools/kitref/probe.c`: a C program linked against that build that prints
   one line per probe, `name<TAB>value`, for: `color.hex` on `#rgb`,
   `#rgba`, `#rrggbb`, `#rrggbbaa` and invalid inputs; `color.hsv`/`hsva`/
   `rgb`/`rgba` on a grid of inputs; `color.r/g/b/a`; the 16 `KIT_*` colour
   constants; `strmatch`/`strmatchi` on a table of `*`/`?`/`.` cases;
   `strcnt`; `hash` of a few strings; `endian.swap*`; `ease.ping` for every
   curve name at t = 0, 0.1, …, 1 (print floats with `%.9g`); `json` and
   `xml` queries on documents both parsers accept; `os.arg` on a few argv
   shapes (run the probe with arguments). Keep the probe's `main` from being
   rewritten by KIT's `main` macro (read `kit.h` 527–531).
3. `tests/diff/probe.nim`: the Nimony twin, printing the same lines through
   the port's modules. It will not compile until the modules land; write it
   against the API manifest and leave it.
4. `tests/diff/compare.sh`: builds and runs both, and diffs the output.

## Acceptance

```sh
sh tests/run.sh            # runs whatever tests exist now; report its output
sh tools/kitref/build.sh   # builds the reference, or reports why not
build/kitref/probe | head
```

Depends on: nothing (other agents land in parallel). Budget: about 400
lines of scripts and probes.
