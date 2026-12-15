# Generic `{.error.}` `=dup` hook fails the signature check when a type instance is imported from another module

Filed: https://github.com/planetis-m/nimony-bugs-llms/issues/933

Nimony 0.6.5, commit `2efa162f`, Linux amd64, GCC 16.2.1, C backend (`nimony c`).

An explicit generic `=dup` hook with `{.error.}` on a generic `object` type is
accepted when the type instance is created in the same module, but fails with
`signature for '=dup' must be proc[T: object](x: T): T` when a module uses an
instance created by another module. A generic `=dup` hook with a body compiles,
so the failure is triggered by the `.error.` path (`semEmptyBody` calling
`checkTypeHook` on the instantiated hook).

## Reproduction

Save the three files in an empty directory and run the command below.

`box.nim`:

```nim
type
  Box*[T] = object
    p: nil ptr T

proc `=destroy`*[T](m: Box[T]) = discard
proc `=wasMoved`*[T](m: var Box[T]) = m.p = nil
proc `=copy`*[T](dest: var Box[T]; src: Box[T]) {.error.}
proc `=dup`*[T](src: Box[T]): Box[T] {.error.}

proc own*[T](p: nil ptr T): Box[T] = Box[T](p: p)
proc raw*[T](m: Box[T]): nil ptr T = m.p
```

`maker.nim`:

```nim
import box

proc makeBox*(): Box[uint8] = own(cast[nil ptr uint8](nil))
```

`main.nim`:

```nim
import maker
import box

proc main() =
  let p = makeBox()
  let q = p.raw
  discard q

main()
```

Command:

```sh
nimony c -p:. main.nim
```

## Actual

```
box.nim(8, 1) Trace: instantiation from here
box.nim(8, 1) Error: signature for '=dup' must be proc[T: object](x: T): T
nifmake: command failed (exit code 1): <nimony>/bin/nimsem --base:. --p:. --define:nimNativeAlloc --nimcache:<nimcache> --stdcachedir:<stdlib> --optionkey:0C9F4C9D144DE12A7F818AAB90487302683BC17D m --isMain <nimcache>/mai3r4ykk.42pn5a1.p.nif
FAILURE: <nimony>/bin/nifmake --base:. -j run --done:0,50 <nimcache>/mai3r4ykk.build.nif
```

## Expected

The program compiles and runs. `=dup` is declared as
```nim
proc `=dup`*[T](src: Box[T]): Box[T] {.error.}
```
matching the hook signature `proc[T: object](x: T): T` rule in
`doc/language.md` "`=dup` hook".

## Notes

- Creating the same instance in the module that calls `raw` (`let local =
  makeBox()` before `let p = makeBox()` in a copied variant) makes it compile.
- Replacing `{.error.}` on the generic `=dup` with a body also compiles.
- Removing the generic `=dup` entirely compiles, and copying still fails with
  `'=dup' is not available for type <Box[uint8]>` because Nimony derives the
  error from the sibling `=copy` `.error.`.
- A non-generic type with the same `=dup` and `=copy` `.error.` hooks works
  from another module.
- Unverified: the failing instantiation appears to compare the parameter and
  return types of `=dup` before the imported instance's local type declaration
  is available, so `sameTrees` in `checkTypeHook` is false.

## Workaround

Declare only `=copy` with `{.error.}` on a generic move-only type; the
compiler then derives the error `=dup` from it.
