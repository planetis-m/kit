# A by-value object parameter over 24 bytes changes when the callee writes the global it was passed from; the prover still assumes it cannot

Filed upstream as planetis-m/nimony-bugs-llms#930 (https://github.com/planetis-m/nimony-bugs-llms/issues/930) on 2026-12-14.

Nimony 0.6.5, commit `2efa162f`, Linux amd64, GCC 16.2.1, C backend (`nimony c`).

Nimony passes a by-value parameter whose type is larger than 3 pointers (24
bytes here) by const pointer (`sizeof.passByConstRef`, the `(constref)` tag).
When the argument is a global and the callee assigns that global, the
parameter changes too. `doc/language.md` ("Aliasing", under the contracts
section) says such a parameter "is read-only: the prover assumes it does not
change while the routine runs, whether the compiler passes it by copy or by
reference". The prover does rely on that: it accepts a `range[0..10]` local
that holds `100` at run time.

## Reproduction

Save the files in an empty directory and run the commands below.

`byvalue_range.nim` (the prover accepts an out-of-range value):

```nim
{.feature: "assumeSync".}
import std/syncio
type Ev = object
  a, b, c, d: int
var g = Ev()
proc handler(ev: Ev) =
  if ev.a >= 0 and ev.a <= 10:
    g = Ev(a: 100)
    let r: range[0..10] = ev.a
    echo r
handler(g)
```

`byvalue_alias.nim` (the same aliasing, observed directly):

```nim
{.feature: "assumeSync".}
import std/syncio
type Ev = object
  quit: bool
  a, b, c, d, e, f: int64
var g = Ev()
proc handler(ev: Ev) =
  g = Ev(quit: true)
  echo "ev.quit after global write: ", ev.quit
handler(g)
```

`{.feature: "assumeSync".}` only allows the global access; without it
nimsem reports `unsynchronized access to global variable 'g'`.

## Actual

```
$ nimony c -r byvalue_range.nim
100
```

```
$ nimony c -r byvalue_alias.nim
ev.quit after global write: true
```

## Expected

`byvalue_range.nim` prints `0` (`ev` keeps the value it was called with, as
the "Aliasing" rule in `doc/language.md` states), or the compiler rejects the
program. `byvalue_alias.nim` prints `ev.quit after global write: false`.

With `{.bycopy.}` on `Ev`, `byvalue_range.nim` prints `0`, which shows the
by-pointer passing is the cause.

## Cause

- `src/nimony/sizeof.nim`, `passByConstRef`: a parameter type larger than
  3 pointers is passed by pointer unless it or its type is `{.bycopy.}`.
- `doc/tags.md`, `(constref)`, already records the hazard: "another alias may
  write the same object (`f(x, addr x)`, or a global the callee mutates)".
- `src/nimony/contracts_fir.nim`, `passedByPointer` and the call-site alias
  check: they compare the by-pointer parameter with the other *arguments* of
  the same call (`f(x, x)` with a `var` parameter is rejected,
  `doc/differences.md`), but a global written inside the callee is not an
  argument, so nothing is reported.
- Unverified: the prover treats a non-`var` parameter as an "owned" variable
  whose facts survive barriers, so after `g = ...` it keeps
  `0 <= ev.a <= 10`.

Fix directions (unverified, for the maintainers to choose):

1. Copy the argument at the call site when it is a location the callee may
   write (a global, or anything reachable through a pointer), using the
   effect summary the backend already computes.
2. Reject or warn at the call site when a global passed to a by-pointer
   parameter is written by the callee, like the existing
   `mutable argument aliases with immutable parameter` check.
3. Otherwise, document the exception in "Aliasing" and in the
   `var`-parameter note ("the compiler is always free to pass arguments by
   reference") and make the prover treat such a parameter as shared.

## Notes

- Size threshold, measured with `sizeof(Ev)` and the alias program above:
  1, 16 and 24 bytes print `false`; 32 and 40 bytes print `true`.
- Nim 2.4.3 (`nim c -r`, same program without the `feature` pragma) also
  prints `true` for 32 and 40 bytes and `false` up to 24 bytes. Nim 2 has no
  prover, and its manual only says the compiler "is free to pass arguments by
  reference". Nimony's manual makes the stronger "does not change" promise.
- `doc/language.md` "Bycopy pragma" documents `{.bycopy.}` as the way to force
  pass-by-value, but nothing tells the user that a global argument needs it.
- No existing issue found in nim-lang/nimony for "alias global parameter",
  "passByConstRef", "constref", "bycopy alias".
- Current upstream master was not checked beyond commit `2efa162f`.

## Workaround

Mark the type `{.bycopy.}`, or copy the global into a local before the call
(`let ev = g; handler(ev)`).
