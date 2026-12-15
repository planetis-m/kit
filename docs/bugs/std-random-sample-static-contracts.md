# `std/random.sample` does not compile in a module with `staticContracts`

Filed: https://github.com/planetis-m/nimony-bugs-llms/issues/946

Nimony 0.6.5, commit `2efa162f`, Linux amd64, GCC 16.2.1, C backend (`nimony c`).

`sample(a)` is a generic, so it is instantiated in the calling module and its
body is checked under that module's `{.feature: "staticContracts".}`. Its
body is `a[rand(r, 0 .. a.len - 1)]`, and `rand` has no `ensures` saying that
its result lies in the slice (or, for `rand(max)`, in `0 .. max`). The index
is undecided, so any module that turns on `staticContracts` cannot call
`sample`. The same holds for user code indexing with `rand(max)`.

## Reproduction

Save the file in an empty directory and run the command below.

`sample.nim`:

```nim
{.feature: "staticContracts".}
import std/random

const kinds = [10, 20, 30, 40]
discard sample(kinds)
```

## Actual

```
$ nimony check sample.nim
<nimony>/lib/std/random.nim(109, 3) Error: cannot prove contract: 0 <= idx and idx < x.len [pass --verbose for the Final IR]
nifmake: command failed (exit code 1): <nimony>/bin/nimsem --base:. --define:nimNativeAlloc --nimcache:<nimcache> ... m --isMain <nimcache>/sam91q68u1.774rk8.p.nif
FAILURE: <nimony>/bin/nifmake --base:. -j run --done:0,100 <nimcache>/sam91q68u1.build.nif
```

## Expected

`nimony check sample.nim` succeeds. `rand(r, max: Natural)` could state
`ensures: 0 <= result and result <= max` and `rand(r, x: HSlice[int, int])`
`ensures: x.a <= result and result <= x.b` (for `x.a <= x.b`), as `min`/`max`
in `system/comparisons.nim` state theirs, so that `sample`'s index proves.

## Notes

Indexing directly with `rand` fails the same way in the caller's module:
`const kinds = [1, 2, 3, 4]; discard kinds[rand(3)]` gives "cannot prove
'`x' is in range 0..3" (seen in a real module, `kinds[rand(3)]`).

Not checked against master after `2efa162f`. Searched
planetis-m/nimony-bugs-llms for "random sample staticContracts" and "rand
ensures": no match.
