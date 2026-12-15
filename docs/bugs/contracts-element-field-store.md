# A store into an array element's field loses the bound held by a range-typed sibling field

Filed: https://github.com/planetis-m/nimony-bugs-llms/issues/945

Nimony 0.6.5, commit `2efa162f`, Linux amd64, GCC 16.2.1, C backend (`nimony c`).

With `s: var St` holding `a: array[4, P]` and a count `n: range[0..4]`, the
guard `i >= 0 and i < s.n` proves a store of a whole element (`s.a[i] = …`)
but not a store into a field of the element (`s.a[i].v = …`): "cannot prove
'i' is in range 0..3", already at the first store. The skill and
`doc`'s prover model say a write keeps the facts of disjoint siblings
(`e.c = …` keeps `e.p.len`); `s.n` is disjoint from `s.a[i].v`.

The same store proves when the bound is a local copy (`let n = s.n`), or a
plain `int` sibling guarded by `s.m <= 4`, or when `a` is a parameter of its
own.

## Reproduction

Save the file in an empty directory and run the command below.

`elemwrite.nim`:

```nim
{.feature: "staticContracts".}
type
  P = object
    v: int
  St = object
    a: array[4, P]
    n: range[0..4]

proc wholeElement(s: var St; i: int) =
  if i >= 0 and i < s.n:
    s.a[i] = P(v: 1)
    s.a[i] = P(v: 2)

proc elementField(s: var St; i: int) =
  if i >= 0 and i < s.n:
    s.a[i].v = 1
    s.a[i].v = 2
```

## Actual

```
$ nimony check elemwrite.nim
elemwrite.nim(16, 9) Error: cannot prove 'i' is in range 0..3 [pass --verbose for the Final IR]
elemwrite.nim(17, 9) Error: cannot prove 'i' is in range 0..3 [pass --verbose for the Final IR]
nifmake: command failed (exit code 1): <nimony>/bin/nimsem --base:. --define:nimNativeAlloc --nimcache:<nimcache> ... m --isMain <nimcache>/elesct86y.wqofg01.p.nif
FAILURE: <nimony>/bin/nifmake --base:. -j run --done:0,100 <nimcache>/elesct86y.build.nif
```

`wholeElement` proves; `elementField` does not.

## Expected

Both procs prove: `0 <= i < s.n <= 4` holds at each store.

## Notes

Variants that prove, checked in the same session: the bound copied to a local
(`let n = s.n; if i >= 0 and i < n: s.a[i].v = 1`); a plain `int` sibling
(`if s.m <= 4 and i >= 0 and i < s.m: s.a[i].v = 1`); a by-value object copied
to `result`. A read `s.a[i].v` under the same guard proves, but a read after
the failing store does not. Found in a module-level `state` object
(`state.passes[idx].enabled = on` under `idx < state.passCount`, `passCount:
range[0..32]`). Not checked against master after `2efa162f`; no matching
issue found in planetis-m/nimony-bugs-llms (searched "element field store
range", "sibling field range prove").
