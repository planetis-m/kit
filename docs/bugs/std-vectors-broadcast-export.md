# Feature request: `std/vectors` should re-export `std/broadcast`'s scalar operators

Filed: https://github.com/planetis-m/nimony-bugs-llms/issues/949

Nimony 0.6.5, commit `2efa162f`, Linux amd64, C backend (`nimony c`).

`std/vectors` implements its own procs with `std/broadcast`'s scalar
operators (`v *! t`, `/!`, `+.`, `-.`; `lib/std/vectors.nim:1` imports
`std/broadcast`, and `lerp`, `reflect`, `project` use `*!`), but does not
export them. A program that imports `std/vectors` to scale a vector gets
"undeclared identifier: '*!'" until it also imports `std/broadcast`, a module
it otherwise has no reason to know about. Scaling by a scalar is the most
common vector operation after `+`.

This is a feature request, not a bug: nothing documents that `std/vectors`
re-exports them.

## Reproduction

Save the file in an empty directory and run the command below.

`vec.nim`:

```nim
import std/[vectors, math]
let v = vec3(1.0, 2.0, 3.0)
let w = v *! 2.0
```

```sh
nimony check vec.nim
```

## Actual

```
vec.nim(3, 11) Error: undeclared identifier: '*!'
```

## Expected

`import std/vectors` is enough to scale a vector: `std/vectors` adds
`export broadcast` (or exports the scalar operators it uses).

## Notes

Adding `import std/broadcast` makes it compile. Found while comparing
`std/vectors` with a hand-written vector type in a port; the missing export
was one of the reasons the port kept its own type.
