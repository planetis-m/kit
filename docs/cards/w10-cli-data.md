# Task card: w10-cli-data (command line via smartcli; drop json/xml)

You are `w10-cli-data`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the *Scope*
section, *Nimony behaviour, not C behaviour* and *Command line* (new: your
rules), and the manifest entries for `os`, `font.open` and `app.run`. Then
the skills `nimony-porting`, `nim-api-design`, `nim-style-guide`,
`nim-testing` and `nim-string-parsing`. Read
`/home/ageralis/Projects/nimony/lib/std/smartcli.nim` and its tests in
`/home/ageralis/Projects/nimony/tests/nimony/stdlib/tsmartcli_*.nim` (never
write there).

## Problem

The port copies KIT's command-line handling (`os.arg("--key=default")`,
`os.argc()`, modulo-wrapped `os.argv(i)`, C `atoi` prefix parsing) and
reads switches inside library code (`app` reads `--main`, `font` reads
`--sdf`). It also ports KIT's `json`/`xml` path-query services, with C
`atoi` and buffer truncation copied over, used only by their own tests.

## Deliverable

1. **Delete the `json` and `xml` services:** `src/kit/json.nim`,
   `src/kit/xml.nim`, `tests/tjson.nim`, `tests/txml.nim`; drop them from
   `src/kit.nim`'s imports/exports; remove their entries from
   `tests/diff/probe.nim` and `tools/kitref/probe.c` (and
   `tests/diff/known.txt` if listed there); remove their rows from
   `tests/acceptance.md`, and their rows from the Gaps and *C undefined
   behaviour* tables in `docs/PORTING.md`.
2. **Delete `os.arg`, `os.argc`, `os.argv`** from `src/kit/os.nim` with any
   helper only they use, their tests in `tests/tos.nim`, their probe
   entries (both sides), acceptance rows, and the `kit/kit.argcv.h` row in
   *C undefined behaviour*.
3. **`app.run(hints = ""; entry = -1): int`** exactly as the manifest says:
   the entry index replaces `atoiPrefix(os.arg("--main=-1"))` and the
   modulo; negative counts from the end; out of range → `SDL_Log` a clear
   message and return 1 without running anything; no entries → return 0.
   Delete `atoiPrefix` from `app.nim`. Update `tests/tapp*`/`tkit` if they
   cover this.
4. **`font.open(ptsize; files; sdf = false)`**: the parameter replaces the
   `os.arg("--sdf")` lookup; delete the `atoi` helper in `font.nim`.
   Update `tests/tfont.nim`.
5. **Demos parse their own options with `cliapp`** (from `std/smartcli`),
   then pass values on. Defaults come from the demo when an option is
   absent (`cliapp` leaves strings empty):
   - `demo00_entrypoints`: `--main=N` → `app.run(entry = …)` (parse N with
     `parseInt`; a malformed N is an error message and exit code 1).
   - `demo02_list`: optional positional `FILTER` (default `"*"`).
   - `demo03_audio`: `--audio=FILE` (default `demos/art/tada.wav`).
   - `demo08_font`: `--size=PT` (default 18), `--font=FILES` (KIT's
     default list), `--quality=N` (default 2), `--sdf`; drop the dead
     argv-skipping loop (KIT's demo never reads it). A malformed number is
     an error, not 0.
   - Any other demo that reads `os.arg`/`argc`/`argv`: same pattern.
   - `demos/run.sh`: keep passing the same options; since `cliapp` exits on
     unknown options, make sure every demo it runs accepts what it passes.
6. **KIT bugs and C emulation in your files**: fix them per the brief —
   write what KIT meant, delete the `# KIT bug` reproductions in
   `os.nim`, `app.nim`, `font.nim`, `demo00_entrypoints.nim`,
   `demo02_list.nim`, `demo03_audio.nim`, `demo08_font.nim` (e.g. the
   demo08 `text->h` after free: just read it while the surface is alive),
   and their tests.

## You own

`src/kit/{json,xml}.nim` (delete), `src/kit/{os,app,font}.nim`,
`src/kit.nim` (imports/exports only), `demos/demo00_entrypoints.nim`,
`demos/demo02_list.nim`, `demos/demo03_audio.nim`, `demos/demo08_font.nim`,
any other demo that reads the command line, `demos/run.sh`,
`tests/{tjson,txml}.nim` (delete), `tests/tos.nim`, `tests/tfont.nim`, the
`app` tests, `tests/diff/*`, `tools/kitref/probe.c`, `tests/acceptance.md`,
and the rows named above in `docs/PORTING.md` (plus new Gaps rows).

Another agent (`w10-fix-io`) is fixing KIT bugs in `input`, `touch`,
`gesture`, `ui`, `fx`, `webcam`, `window`, `render`, `texture`, `kitapi`
and their tests at the same time: don't touch those.

## Rules

- Follow `nimony-porting`: natural code, no workarounds. If `cliapp` can't
  express something a demo needs, or misbehaves, write the natural form,
  mark `# GAP: …`, add a Gaps row and draft a report with
  `nimony-bug-reporting`; report it.
- Public procs do not raise (*Errors* in the brief).
- `nimony c -r` rewrites `--key=value` to `--key:value` (see *Build and
  tests*); check what `cliapp` makes of that, and run demos with arguments
  from the built executable, as `demos/run.sh` does.
- Use `--nimcache:nimcache/w10-cli-data` (`-rel` for release). Don't run
  `tests/run.sh` or other agents' tests; the lead runs everything. Don't
  commit.

## Acceptance

```sh
for t in tos tfont tkit <app tests>; do
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w10-cli-data -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w10-cli-data-rel -p:src tests/$t.nim
done
sh demos/run.sh 00_entrypoints 02_list 03_audio 08_font
sh tests/diff/compare.sh            # or however it is run; report the match count
grep -rnE '\bos\.(arg|argc|argv)\b|atoi|kit/(json|xml)\b' --include=*.nim src demos tests   # no hits
```

Report: the new signatures, each demo's `cliapp` spec, what was deleted,
fixed KIT bugs (one line each), gaps, and the commands with their output.
