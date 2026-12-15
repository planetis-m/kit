# Task card: w10-fix-io (fix KIT bugs, drop C emulation)

You are `w10-fix-io`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the section
*Nimony behaviour, not C behaviour* (new: your rule) and the manifest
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

Don't fix anything that isn't a KIT bug or C emulation, and don't change
public signatures; if a fix would need a signature change, report it
instead.

## You own

`src/kit/{input,touch,gesture,ui,fx,webcam,window,render,texture,kitapi}.nim`
Tests: `tests/tinput.nim`, `tests/ttouch.nim`, `tests/twindow.nim`, and any other test of these modules (`tui`, `tfx`, `twebcam`, `trender`, `ttexture`, `tkitapi`… find them; `tkit` is not yours).
Plus deleting obsolete rows in *C undefined behaviour* for your files.

Other agents work at the same time: `w10-cli-data` owns `os`, `app`, `font`, `json`, `xml`, `src/kit.nim`, `tkit`, the demos that read the command line, `tests/diff`; another agent will later own `random`, `elapsed`, `dll`, `clipboard`, `locale`, `listener`, `language`, `ddcore`, `strings`, `color`, `trace` and the other demos. Touch only your files.

## Rules

- Follow `nimony-porting`: natural code, no workarounds; a Nimony problem
  gets `# GAP: …`, a Gaps row and a draft with `nimony-bug-reporting`.
- Public procs do not raise.
- Use `--nimcache:nimcache/w10-fix-io` (`-rel` for release). Don't run
  `tests/run.sh` or the demo scripts; the lead runs everything. Don't
  commit.

## Acceptance

```sh
for t in <the tests of your modules>; do
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w10-fix-io -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w10-fix-io-rel -p:src tests/$t.nim
done
grep -rn "KIT bug" <your files>   # no hits
```

Report: one line per fixed site (file:line, what KIT did, what the port
does now), C emulation removed, UB rows deleted, gaps, and the commands
with their output.
