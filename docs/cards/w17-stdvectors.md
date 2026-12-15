# Task card: w17-stdvectors (ddcore vectors on std/vectors)

You are `w17-stdvectors`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the sections
*Vector math (w16)* and *Vector types on std/vectors (w17)* (your contract)
and the manifest entries of `ddcore`, `ddgizmo` and `dd`. Then the skills
`nimony-porting`, `nim-style-guide`, `nim-api-design` and `nim-testing`, and
in /home/ageralis/Projects/nimony (read-only; never build or write there)
`lib/std/vectors.nim`, `lib/std/broadcast.nim`,
`tests/nimony/stdlib/tvectors.nim` and `lib/std/deps/avoidtemps.nim`.

## Deliverable

1. `Vec2`, `Vec3`, `Vec4` in `src/kit/ddcore.nim` become aliases of
   `std/vectors`' `Vec2[float32]`, `Vec3[float32]`, `Vec4[float32]`. Delete
   ddcore's own vector operators and vector procs; use the stdlib's
   (`+ - += -=`, `dot`, `cross`, `length`, `normalize`/`safeNormalize`,
   `lerp`, `distance`, …). Scalars are the stdlib's `*!` and `/!`
   (`p + dir *! s`). `normalize` with KIT's zero-vector fallback becomes
   `safeNormalize(v, vec3(0'f32, 1, 0), 1e-8)` where the fallback matters,
   plain `normalize` where the input can't be zero.
2. Construction through `vec2`/`vec3`/`vec4` (the stdlib's), not object
   constructors. Re-export what callers need (`export vectors` or the used
   symbols) so `import kit/dd` is enough to do vector maths; if callers also
   need `std/math` for the operators to resolve, say so in the report and
   in the manifest.
3. `Mat4` stays ddcore's own type with `*` (`Mat4 * Mat4`, `Mat4 * Vec4`).
4. Exact matching with KIT's floats is no longer required. In
   `tests/tddcore.nim` and `tests/tddgizmo.nim`:
   - `sameBits` comparisons become a closeness check (relative 1e-5, or
     absolute 1e-6 near zero);
   - pixel comparisons tolerate differences from last-bit rounding: allow
     a small number of differing bytes (state the bound and why, e.g. a
     line shifted by one pixel), still fail on a real rendering change;
   - stats counters (`linesDrawn`, `linesClipped`, …) stay exact unless a
     case truly flips at a boundary; report any you loosen.
   Report the measured worst differences.
5. Rewrite every call site in `src/kit/`, `demos/`, `tests/`. Keep the
   avoidtemps rule: chains start at a vector operand, no single-use helpers.
6. A Nimony problem in `std/vectors`, `std/broadcast` or the plugin: natural
   code, `# GAP: …`, a Gaps row and a draft with `nimony-bug-reporting` in
   `docs/bugs/` with a minimal repro built outside the repo's sources. Check
   the docs first: documented behaviour is not a bug.
7. Rewrite the manifest entries of the modules you change, and fill in the
   *Vector types on std/vectors (w17)* table.

## You own

`src/kit/*.nim` (not `ffi/`), `src/kit/private/`, `demos/`, `tests/`,
`docs/bugs/` (new drafts only), and in `docs/PORTING.md` the manifest
entries you change, the w17 section, and Gaps rows for your files.

## Rules

- Public procs do not raise. No changes outside this card.
- Use `--nimcache:nimcache/w17-stdvectors` (`-d:release` builds in
  `nimcache/w17-stdvectors-rel`). Build and run the tests of every module
  you touched, debug and release, compile every demo, and run
  `sh tests/diff/compare.sh`. Don't run `tests/run.sh` or the demo scripts;
  the lead runs everything. Don't commit.

## Report

Types and re-exports, procs deleted and their stdlib replacements, scalar
sites rewritten, the test tolerances and measured worst differences, gaps
and bug drafts, files touched, commands run and results.
