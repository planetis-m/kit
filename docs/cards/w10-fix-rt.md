# Task card: w10-fix-rt (fix KIT bugs, drop C emulation)

You are `w10-fix-rt`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the section
*Nimony behaviour, not C behaviour* (new: your rule), *Command line* (its last paragraph is how demos are written) and the manifest
entries of your modules. Then the skills `nimony-porting`,
`nim-style-guide`, `nim-string-parsing` and `nim-testing`. KIT's source is
`/home/ageralis/Projects/kit` (read-only).

## Problem

Until now the port reproduced KIT's bugs on purpose (`# KIT bug: …`
comments) and emulated C behaviour. The rule is now: write what KIT meant,
in plain Nimony.

## Deliverable

In your files:

1. Every `# KIT bug` site: replace the reproduction with the behaviour KIT
   meant (read the KIT source around it to be sure what that is), and
   delete the comment. Where the fix is visible to someone comparing with
   KIT, leave one plain comment saying what KIT does differently.
2. C emulation that isn't marked: `atoi`/`atof`-style prefix parsing,
   stopping at an embedded NUL in a Nim string, truncation to C buffer
   sizes, reproduced unsigned wraparound or macro double evaluation,
   modulo-wrapped indices. Replace with plain Nimony (`parseInt`, full
   strings, …). Find them by reading your files, not only by grepping.
3. Rows in *C undefined behaviour* stay (that behaviour is already the
   nearest defined one); if a fix makes a row obsolete, delete it.
4. Update the tests of your modules: assertions that pinned a KIT bug now
   pin the fixed behaviour.
5. Differential tests against KIT's C (`tddcore`, `tddgizmo`, `tests/diff`):
   where a fix changes output (e.g. `ddcore`'s capacity check that wraps),
   adapt or drop that case from the comparison with a comment saying why;
   everything else must still match KIT exactly. Report the probe match
   count before and after (`tests/diff/compare.sh`).
6. `language.nim`: `.mo` files store NUL-terminated strings by format, so
   reading them up to the NUL is the file format, not C emulation; keep
   that, but fix any KIT bug there.

Don't fix anything that isn't a KIT bug or C emulation, and don't change
public signatures; if a fix would need a signature change, report it
instead.

## You own

`src/kit/{random,elapsed,dll,clipboard,locale,listener,language,ddcore,ddgizmo,strings,color,trace}.nim`; `demos/demo01_triangle.nim`, `demos/demo01_tray.nim`, `demos/demo10_sprite.nim`, `demos/sprite.nim`, `demos/demo11_dd.nim`, `demos/demo11_bvh.nim`, and any other demo with a `# KIT bug` that `w10-cli-data` did not handle (it did `demo00`, `demo02`, `demo03`, `demo08`).
Tests: `tests/trandom.nim`, `tests/tplatform.nim`, `tests/tddcore.nim`, `tests/tddgizmo.nim`, `tests/diff/probe.nim` and `tools/kitref/probe.c` (only entries for your modules), and any other test of these modules (`tstrings`, `tcolor`, `ttime`, `tlanguage`, `tdll`, `ttrace`… find them).
Plus deleting obsolete rows in *C undefined behaviour* for your files.

Everything else is not yours (the lead has already merged `w10-cli-data` and `w10-fix-io`).

## Rules

- Follow `nimony-porting`: natural code, no workarounds; a Nimony problem
  gets `# GAP: …`, a Gaps row and a draft with `nimony-bug-reporting`.
- Public procs do not raise.
- Use `--nimcache:nimcache/w10-fix-rt` (`-rel` for release). Don't run
  `tests/run.sh` or the demo scripts; the lead runs everything. Don't
  commit.

## Acceptance

```sh
for t in <the tests of your modules>; do
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w10-fix-rt -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w10-fix-rt-rel -p:src tests/$t.nim
done
grep -rn "KIT bug" <your files>   # no hits
```

Report: one line per fixed site (file:line, what KIT did, what the port
does now), C emulation removed, UB rows deleted, gaps, and the commands
with their output.
