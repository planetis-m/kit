# Task card: w5-consts (constants to PascalCase, whole repo)

You are `w5-consts`, one of several agents working on the KIT → Nimony port.
Read `AGENTS.md`, then in `docs/PORTING.md` the section *Names and service
access* (its naming bullet was just updated; it is your rule), then the
skills `nim-style-guide` and `nimony-porting`.

## Problem

Constants are camelCase (`kitBlack`, `ddCyan`, `uiOpen`, `maxPasses`,
`cursorKindCount`, `screenSize` …). The rule is now PascalCase for every
`const`, exported or private, in `src/`, `demos/`, `tests/` and `tools/`.

## Rules

- PascalCase: `maxPasses` → `MaxPasses`, `ddCyan` → `DdCyan`,
  `ddStippleDash` → `DdStippleDash`, `uiOpen` → `UiOpen`,
  `uint24Max` → `Uint24Max`.
- KIT's colour prefix `kit` is dropped: `kitBlack` → `Black`, `kitGray1` →
  `Gray1`, … `kitYellow` → `Yellow`. No other prefix is dropped.
- Leave alone: enum values (`ddGizmoAxisX`, `pkNode`), FFI constants named
  after C (`SDL_INIT_VIDEO`, `GL_…`, `AL_…`), `importc` constants, `let`/
  `var` values, procs, templates, types, and names already PascalCase.
- Rename every use, including qualified ones (`types.kitBlack`,
  `dd.ddCyan`) and the names in comments/doc comments that refer to the
  constant. In `docs/PORTING.md` update only the constant names in the API
  manifest code blocks (e.g. the `const kitBlack, …` line under `types`);
  don't touch its prose.
- A new name that collides with something already in scope ("ambiguous
  call", "redefinition", or a local that now shadows it): don't invent a
  workaround and don't rename the other thing. Stop on that constant, leave
  it unrenamed, and list it in your report with the compiler message.
- No behaviour change, and no other edits (literal suffixes are a separate
  task: don't touch them).

## You own

Every `*.nim` file in `src/`, `demos/`, `tests/`, `tools/`, plus the API
manifest code blocks in `docs/PORTING.md`. C files in `tests/c/` and
`tools/kitref/` are not yours.

## Build

Use `--nimcache:nimcache/w5-consts`. While working, compile single files:

```sh
nimony c --nimcache:nimcache/w5-consts -p:src tests/ttypes.nim
```

## Acceptance

```sh
sh tests/run.sh            # must match the lead's baseline (all pass/skip as before)
for s in demos/run*.sh; do sh $s; done   # every demo passes
grep -rnE '\bkit(Black|Gray1|Gray2|White|Navy|Purple|Teal|Brown|Blue|Red|Green|Orange|Cyan|Pink|Aqua|Yellow)\b' src demos tests tools docs/PORTING.md   # no hits
```

Report: the full old → new list per file, anything left unrenamed and why,
and the summary lines from the test and demo runs.
