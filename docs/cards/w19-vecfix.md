# Task card: w19-vecfix (inline vector ops, honest normalize)

You are `w19-vecfix`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, in `docs/PORTING.md` the sections
*Vector math (w16)* and *Vector follow-up (w19)* (your contract), and
`bench/README.md`. Then the skills `nimony-porting`, `nim-style-guide` and
`nim-testing`.

## Deliverable

1. `{.inline.}` on every vector operator and vector proc in
   `src/kit/ddcore.nim` (`Vec2/3/4`, `Mat4` `*`, `dot`, `cross`, `length`,
   `normalize`, `lerp` if present, `vec3`) and on the `Float2`/`Float4`
   operators in `src/kit/types.nim`.
2. `normalize` without the zero-length fallback; add `safeNormalize` as in
   the contract.
3. Go through every `normalize` call (ddcore, ddgizmo, demos, tests). For
   each, decide whether a zero (or near-zero) vector can reach it from
   caller input or geometry (e.g. a direction from two user points, a
   cross product of possibly parallel vectors, a camera forward equal to
   up). Those become `safeNormalize(v, vec3(0, 1, 0), 1e-8)` (or a better
   fallback if the site has an obvious one; say which). Constant or
   provably non-zero inputs keep `normalize`. List every call and your
   decision with a one-line reason.
4. Re-run `bench/` (`bench/README.md` has the commands) after updating
   `bench/ours_plugin.nim` and `bench/ours_noplugin.nim` with
   `{.inline.}` copies, and update the README table.
5. Exact float matching with KIT is no longer required. If
   `tests/tddcore.nim`/`tests/tddgizmo.nim` fail only because of rounding
   or the zero-vector change, loosen just those comparisons (closeness
   1e-5 relative for floats; pixel diffs bounded and explained) and report
   the measured differences. A real rendering change must still fail.

## You own

`src/kit/ddcore.nim`, `src/kit/ddgizmo.nim`, `src/kit/types.nim`,
`demos/demo11_*.nim`, `tests/tddcore.nim`, `tests/tddgizmo.nim`,
`tests/ttypes.nim`, `tests/tkit.nim`, `bench/`, and in `docs/PORTING.md`
the w19 section and the `ddcore`/`ddgizmo`/`types` manifest entries.

## Rules

- Natural code, no workarounds; Nimony problems get `# GAP: …`, a Gaps row
  and a draft with `nimony-bug-reporting`. No changes outside this card.
- Use `--nimcache:nimcache/w19-vecfix` (`-d:release`:
  `nimcache/w19-vecfix-rel`). Build and run the tests you touched, debug
  and release, compile every demo, run `sh tests/diff/compare.sh`. Don't
  run `tests/run.sh` or the demo scripts. Don't commit.

## Report

Procs made inline, the normalize call list with decisions, test changes
and measured differences, new bench numbers, files touched, commands run
and results.
