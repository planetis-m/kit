# Task card: w16-vecmath (vector operators with std/deps/avoidtemps)

You are `w16-vecmath`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the section
*Names and service access*, *Accessors and results (w14)*, *Vector math
(w16)* (your contract) and the manifest entries of `ddcore`, `ddgizmo` and
`dd`. Then the skills `nimony-porting`, `nim-style-guide`, `nim-api-design`
and `nim-testing`, and Nimony's `doc/plugins.md` (avoidtemps section),
`lib/std/deps/avoidtemps.nim` (read its contract) and
`tests/nimony/plugins/deps/mmatrix.nim` plus
`tests/nimony/plugins/tavoidtemps.nim` in /home/ageralis/Projects/nimony
(read-only; never build or write there). KIT's source is
`/home/ageralis/Projects/kit` (read-only).

## Deliverable

1. Every row of *Vector math (w16)* in `src/kit/ddcore.nim`: the plugin
   pragma on `Vec2`, `Vec3`, `Vec4`; in-place operators first, each binary
   operator as `result = a; result op= b`; the renamed procs; `Mat4`
   operators without the plugin. Give `Vec2` and `Vec4` the operators the
   code actually uses (read the call sites), not a full set for its own sake.
2. Rewrite every call site in `src/kit/` (ddcore, ddgizmo, dd and any other
   user), `demos/`, `tests/` into operator form, e.g.
   `add3(p, scale3(dir, s))` → `p + dir*s`. Hand-written component
   arithmetic on `Vec2`/`Vec3`/`Vec4` (`Vec3(x: a.x - b.x, …)`) becomes
   operators too where it is the same arithmetic.
3. Bit-exact: same operations in the same order, never reassociated or
   simplified (`a - b + c` stays left to right; `scale3(a, 1 / l)` is
   `a * (1 / l)`). `tests/tddcore.nim` and `tests/tddgizmo.nim` compare with
   KIT's C and must still pass in debug and release.
4. Look at `Float2`/`Float3`/`Float4`/`Int2` in `src/kit/types.nim`: if code
   anywhere does component-wise arithmetic on them by hand, give them the
   same plugin and operators and rewrite those sites; otherwise leave them
   and say so.
5. If the plugin misbehaves (wrong result, compile error on natural code),
   do not work around it: write the natural code, `# GAP: …`, a Gaps row and
   a draft with `nimony-bug-reporting` in `docs/bugs/`, with a minimal repro
   built outside the repo's sources.
6. Rewrite the manifest entries of the modules you change.

## You own

`src/kit/*.nim` (not `ffi/`), `src/kit/private/`, `demos/`, `tests/`,
`docs/bugs/` (new drafts only), and in `docs/PORTING.md` the manifest
entries you change, rows you add to *Vector math (w16)*, and Gaps rows for
your files.

## Rules

- Follow `nimony-porting`: natural code, no workarounds. Check Nimony's docs
  first: documented behaviour is not a bug.
- Public procs do not raise. No single-use helper procs. No changes outside
  this card.
- Use `--nimcache:nimcache/w16-vecmath` (`-d:release` builds in
  `nimcache/w16-vecmath-rel`). Build and run the tests of every module you
  touched, debug and release, compile every demo, and run
  `sh tests/diff/compare.sh`. Don't run `tests/run.sh` or the demo scripts;
  the lead runs everything. Don't commit.

## Report

The operator set per type, the renames, call sites rewritten (count per
file), any site you left in call form and why, the Float/Int decision, gaps
and bug drafts, files touched, commands run and results.
