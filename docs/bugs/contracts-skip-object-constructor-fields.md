# The contract prover skips index expressions inside object-constructor fields

Filed: https://github.com/planetis-m/nimony-bugs-llms/issues/944

Nimony 0.6.5, commit `2efa162f`, Linux amd64, GCC 16.2.1, C backend (`nimony c`).

The prover does not analyse an array index that appears as a field value of
an object constructor (`P(x: a[k])`). Two consequences:

- Under `{.feature: "staticContracts".}` an index there that cannot be proven
  is not reported, although the same index outside the constructor is an
  error. A module can carry `staticContracts` while it still has undecided
  bounds obligations. The runtime check stays, so memory is not at risk, but
  the "every obligation proves" guarantee does not hold.
- An index there that would prove (a `for i in 0 ..< 4` counter into an
  `array[4, int]`) still gets a runtime bounds check in the generated C. The
  same read bound to a local first gets none.

## Reproduction

Save the files in an empty directory and run the commands below.

`ctorbad.nim` (the unprovable index inside the constructor is not reported):

```nim
{.feature: "staticContracts".}
type P = object
  x: int

proc inCtor(a: array[4, int]; k: int): int =
  let p = P(x: a[k])
  result = p.x

proc plain(a: array[4, int]; k: int): int =
  let v = a[k]
  result = v
```

`ctoridx.nim` (a provable index inside the constructor keeps its check):

```nim
{.feature: "staticContracts".}
import std/syncio
type P = object
  x: int

proc inCtor(a: array[4, int]): int {.noinline.} =
  result = 0
  for i in 0 ..< 4:
    let p = P(x: a[i])
    result += p.x

proc viaLocal(a: array[4, int]): int {.noinline.} =
  result = 0
  for i in 0 ..< 4:
    let v = a[i]
    let p = P(x: v)
    result += p.x

echo inCtor([1, 2, 3, 4]), " ", viaLocal([1, 2, 3, 4])
```

## Actual

```
$ nimony check ctorbad.nim
ctorbad.nim(10, 13) Error: cannot prove 'k' is in range 0..3 [pass --verbose for the Final IR]
nifmake: command failed (exit code 1): <nimony>/bin/nimsem --base:. --define:nimNativeAlloc --nimcache:<nimcache> ... m --isMain <nimcache>/cto7mmvkh1.58f9bs.p.nif
FAILURE: <nimony>/bin/nifmake --base:. -j run --done:0,100 <nimcache>/cto7mmvkh1.build.nif
```

Only `plain` (line 10) is reported; `inCtor` (line 6) is not.

```
$ nimony c -r -d:release ctoridx.nim
10 10
```

The generated C for `inCtor` keeps a bounds check on `a[i]`:

```c
              {
                X60Qdesugar_0 = IL64(0);
                raiseIndexError3_0_Ice8haj1_sysvq0asl(iX60Qx_1, IL64(0), IL64(3));}
```

`viaLocal` has no `raiseIndexError3` call.

## Expected

`nimony check ctorbad.nim` reports both line 6 and line 10. In `ctoridx.nim`
the proven `a[i]` in `inCtor` has no bounds check, as in `viaLocal`.

## Notes

Found in a real module: `Vec4(x: ndc[i][0], y: ndc[i][1], z: ndc[i][2],
w: ndc[i][3])` inside `for i in 0..<8` over a `let ndc: array[8, array[4,
float32]]` keeps four runtime checks in a module that compiles under
`staticContracts`. Not checked against master after `2efa162f`. No matching
issue found in planetis-m/nimony-bugs-llms (searched "object constructor
bounds check", "constructor index staticContracts").
