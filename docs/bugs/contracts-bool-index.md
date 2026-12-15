# The contract prover cannot prove a `bool` index into an `array[bool, T]`

Filed: https://github.com/planetis-m/nimony-bugs-llms/issues/947

Nimony 0.6.5, commit `2efa162f`, Linux amd64, GCC 16.2.1, C backend (`nimony c`).

A `bool` value used as the index of an `array[bool, T]` is undecided under
`{.feature: "staticContracts".}` ("cannot prove 'b' is in range 0..1"), and
without the feature it keeps a runtime bounds check. A `bool` is always 0 or
1: `bool(n)` converts any integer to 0 or 1 (`bool(2)` gives `1`, see below),
and the prover itself already treats `bool` as fitting every integer type
(`keepsValue` in `src/nimony/contracts_fir.nim` returns true for a `BoolT`
operand). `operandRange` and `noteTypeRange` seed no `0..1` interval for a
`bool` location, so the index obligation has nothing to go on.

This differs from enums, which the prover rightly does not trust because enum
conversions are not range checked (`tests/nimony/contracts/tprovershapes.nim`,
`toneName`).

## Reproduction

Save the files in an empty directory and run the commands below.

`boolindex.nim`:

```nim
{.feature: "staticContracts".}
proc get(a: array[bool, int]; b: bool): int =
  result = a[b]
```

`boolconv.nim` (a converted `bool` is normalized to 0 or 1):

```nim
import std/[syncio, parseutils]
var n = 0
discard parseInt("2", n)
echo ord(bool(n))
```

## Actual

```
$ nimony check boolindex.nim
boolindex.nim(3, 14) Error: cannot prove 'b' is in range 0..1 [pass --verbose for the Final IR]
nifmake: command failed (exit code 1): <nimony>/bin/nimsem --base:. --define:nimNativeAlloc --nimcache:<nimcache> ... m --isMain <nimcache>/boonr66hy1.gvovyc.p.nif
FAILURE: <nimony>/bin/nifmake --base:. -j run --done:0,100 <nimcache>/boonr66hy1.build.nif

$ nimony c -r boolconv.nim
1
```

## Expected

`nimony check boolindex.nim` succeeds: `b` is in `0..1` by its type.

## Notes

Found while considering `array[bool, T]` for a ping-pong buffer (two
textures toggled every pass) instead of a `range[0..1]` index. Unlike an
enum conversion, a `bool` conversion normalizes (`bool(2)` gives 1, see
`boolconv.nim`), so a `bool` is always 0 or 1. Searched planetis-m/nimony-bugs-llms for
"array[bool" and "bool index array prove": #177 (closed) is about `len` of an
`array[bool, T]`, not its index. Not checked against master after `2efa162f`.
