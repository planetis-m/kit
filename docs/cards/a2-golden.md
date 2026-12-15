# Task card: a2-golden (golden values replace the comparisons with KIT's C)

You are `a2-golden`. Read `AGENTS.md`, `docs/STYLE.md` and the skill
`nim-testing`. The KIT checkout at `/home/ageralis/Projects/kit` is
read-only; after this task no test may refer to it.

## Goal

Three test setups compare our output against KIT's C code:

- `tests/tddcore.nim` and `tests/tddgizmo.nim` compile KIT's `dd3d.h`
  through `tests/c/tdd*_glue.{c,h}` (via `KitDir`), render the same scenes in
  C and Nim into software renderers and compare pixels, stats and
  `GizmoDelta`s.
- `tests/diff/` (`probe.nim`, `compare.sh`, `known.txt`) and `tools/kitref/`
  print ~550 values from Nim and from KIT's C and diff them.
- `tests/tspike_compile.nim` (with `tests/c/tspike_glue.c`) refers to the
  KIT checkout.

Today every comparison passes (Nim matches KIT). Freeze that as fixed
expected values so the tests keep catching regressions without KIT.

## Deliverable

1. `tddcore`/`tddgizmo`: run the C reference once (it works today) and
   record, per scene/sequence, what it produced: a hash of the pixel buffer
   (e.g. FNV-1a or `std/hashes` over the bytes, computed the same way in the
   test), the stats, and the deltas. Put them in the test as constants (or in
   `tests/data/*.txt` if large) and compare the Nim output against them.
   Then delete the C side: `tests/c/tdd*_glue.*`, the `KitDir`
   import, `{.compile.}`/`{.passC.}` lines, `importc` types and C calls.
   Keep every Nim-only assertion and boundary test as is.
2. `tests/diff/probe.nim`: turn into a normal test `tests/tprobe.nim` (or
   fold the cases into the module tests they belong to) that checks each
   value against the expected value recorded from today's output (the KIT
   side and the Nim side are identical; use either). Delete `tests/diff/`
   and `tools/kitref/`.
3. `tests/tspike_compile.nim`: if it only proved the early toolchain spike,
   delete it with `tests/c/tspike_glue.c`; if it tests something still
   useful, keep that part without KIT.
4. Pixel hashes depend on SDL's software renderer: record them under the
   same driver settings `tests/run.sh` uses, and say so in a comment.
5. `grep -rn "Projects/kit\b\|Projects/kit/\|\.\./kit\|KitDir\|kitref\|KIT's C" tests tools`
   must find nothing (comments that explain where a golden value came from
   may say "recorded from KIT's C implementation on <date>").

Don't touch `src/`, `demos/`, `vendor/` or `docs/` (another agent is
vendoring C dependencies there at the same time).

## You own

`tests/` (except `tests/acceptance.md`), `tools/`.

## Rules

Record the golden values **before** deleting the C side, and check that
each new test fails if you perturb its expected value once. Use
`--nimcache:nimcache/a2-golden`. Run the changed tests in debug and
release. Don't run `tests/run.sh` whole (the other agent changes `src/kit/ffi`
meanwhile); don't commit.

## Report

What each test now checks, how hashes are computed, files deleted, commands
and results.
