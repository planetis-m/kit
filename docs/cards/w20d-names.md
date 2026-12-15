# Task card: w20d-names (one naming pass over the whole API)

You are `w20d-names`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the section
*Names and modules (w20)* (your contract; **rule 2 is the naming rule and
overrules every earlier name**, including the w20a–c old → new tables),
*Accessors and results (w14)*, *Paths (w18)* and the manifest entries of
the modules you change. Then the skills `nimony-porting`, `nim-style-guide`,
`nim-api-design` and `nim-testing`. KIT's source is
`/home/ageralis/Projects/kit` (read-only); use it for KIT's words.

## Deliverable

1. Rename every public name in `src/kit/` to rule 2: KIT's verb or property
   word plus the noun it acts on, at most two words; no bare short names
   without a receiver, no `load`/`pressed`/`set…`/`is…` vocabulary. Names
   on a value (receiver) stay short. This includes the names w20a–c already
   committed (`loadTexture` → `openTexture`, `pressed(k)` → `keyDown(k)`,
   `setClipboardText` → `clipboardText(s)`, …).
2. **Add no API.** Every new public name replaces an old one; no extra
   overloads, no `$`/`==`, no list wrappers. Setters return nothing
   (rule 1a); callers that used an echoed value call the getter.
3. Modules: `app`, `window`, `render`, `timer` stay separate modules (no
   merge). Other modules stay as they are now.
4. `app`: `quitApp(code)` called with `QuitSuccess`/`QuitFailure` from
   `std/syncio` (no new constants; KIT's `-1` becomes `QuitFailure`),
   `runApp`, `reloadApp`. `Event`
   keeps its fields and its `EventKind` enum; build each event in one
   object constructor (`event = Event(frame: event.frame + 1, tick: delta())`),
   never `default(Event)` plus assignments. Demos test `ev.kind == Quit`
   and read `ev.emit` only for event data.
5. Rule 7 of *Names and modules (w20)*: `addPass` returns `Pass`
   (`distinct int`) with `pass.enabled`/`pass.enabled = on` and
   `pass.uniform(slot)`/`pass.setUniform(v, slot)`; `rumble`,
   `rumbleTriggers`, the device rumble, `once`, `every` take
   `std/times.Duration`, and `types` adds `milliseconds(n: int)` and
   `seconds(n: int)` returning `Duration`. Palette index is `int`.
   Webcams keep KIT's shape under rule 2 names.
6. Cleanups: in `types`, delete `Uint24`/`Uint53` if nothing needs them, and
   give `rect`/`quat` `float32` parameters (like `vec2`); `fx`'s
   `FullQuadSpv` byte table becomes `staticRead` of a `.spv` file next to
   `fx.nim` (identical bytes); local `let`s that hold only a literal become
   `const`; group and sort imports.
7. Rewrite every caller in `src/kit/`, `demos/`, `tests/` and
   `tests/diff/probe.nim`; no module qualifiers for kit names. Keep each
   test's meaning. `tools/kitref/probe.c` only if a probe name changes;
   the probe output must stay identical (`sh tests/diff/compare.sh`).
8. In `docs/PORTING.md`: rewrite the manifest entries you change and add
   one table *w20d-names old → new* with one row per public name, KIT name
   in the first column, so a reader can find where any KIT call went.
   Where rule 2 leaves a choice, pick the plainest noun and list it under
   "Choices" in your report.

## You own

`src/`, `demos/`, `tests/`, `tools/kitref/probe.c`, and in
`docs/PORTING.md` the manifest, your table and Gaps rows.

## Rules

- Natural code, no workarounds; a Nimony problem gets `# GAP: …`, a Gaps
  row and a draft with `nimony-bug-reporting`. Check the docs first:
  documented behaviour is not a bug.
- Don't change behaviour beyond names and the shapes listed above. Public
  procs do not raise. No single-use helpers.
- Use `--nimcache:nimcache/w20d-names` (`-d:release`: `nimcache/w20d-names-rel`).
  Build and run every test you touched, debug and release, compile every
  demo, and run `sh tests/diff/compare.sh`. Don't run `tests/run.sh` or
  the demo scripts; the lead runs everything. Don't commit.

## Report

The old → new table, choices made and why, gaps, files touched, commands
run and results (probe line count).
