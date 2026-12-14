# `pointer` callback parameters emit non-const pointers, rejected for C `const` pointer callback types

Nimony 0.6.5, commit `2efa162f`, Linux amd64, C backend (`nimony c`).

A `{.cdecl.}` callback with a `pointer` parameter gets `void*` in its generated
C signature. Passing that proc where a C header expects a callback taking
`const void*` fails with an incompatible-pointer-type error, because
function-pointer types require compatible parameter types. The generated
callback signature has no way to express the C `const` qualifier.

## Reproduction

Save the file in an empty directory and run the command below.

`repro.nim`:

```nim
type
  Cmp = proc (a, b: pointer): cint {.cdecl.}

proc tsearch(key: pointer; root: ptr pointer; compar: Cmp): pointer
  {.importc, header: "<search.h>".}

proc compare(a, b: pointer): cint {.cdecl.} = 0

var key = cast[pointer](nil)
var root = cast[pointer](nil)
discard tsearch(key, addr root, compare)
```

```sh
nimony c repro.nim
```

## Actual

```
nimcache/c/<hash>/<hash>.c: In function ‘main’:
nimcache/c/<hash>/<hash>.c:486:76: error: passing argument 3 of ‘tsearch’ from incompatible pointer type [-Wincompatible-pointer-types]
  486 |       void* X60QxX60Qh_1 = tsearch(key_0_repn6ksyd1, (&root_0_repn6ksyd1), compare_0_repn6ksyd1);
      |                                                                            ^~~~~~~~~~~~~~~~~~~~
      |                                                                            |
      |                                                                            int (*)(void *, void *)
In file included from nimcache/c/<hash>/<hash>.c:459:
<usr>/include/search.h:130:37: note: expected ‘__compar_fn_t’ {aka ‘int (*)(const void *, const void *)’} but argument is of type ‘int (*)(void *, void *)’
  130 |                       __compar_fn_t __compar);
      |                       ~~~~~~~~~~~~~~^~~~~~~~~~
nimcache/c/<hash>/<hash>.c:470:14: note: ‘compare_0_repn6ksyd1’ declared here
  470 | N_CDECL(int, compare_0_repn6ksyd1)(void* a_1, void* b_1){
      |              ^~~~~~~~~~~~~
<usr>/include/search.h:54:15: note: ‘__compar_fn_t’ declared here
   54 | typedef int (*__compar_fn_t) (const void *, const void *);
      |                               ^~~~~~~~~~~~~~~~~~~~~~~~~~~~~
nifmake: command failed (exit code 1): gcc -c -Wno-attributes -fwrapv -fno-math-errno -Wno-stringop-overflow -O1 -I. nimcache/c/<hash>/<hash>.c -o nimcache/c/<hash>/<hash>.o
FAILURE: <nimony>/bin/nifmake --base:. --rerun -j run --done:51,100 nimcache/c/<hash>/<hash>.final.build.nif
```

## Expected

The program compiles: the callback parameter should be compatible with the
header's `const void *` (and, for FFI, a way to spell a `const`-qualified
pointer in callback signatures).

## Workaround

Declare an `importc` type whose C spelling is `const void*` (or
`const SDL_Point*`) and use it for the callback parameter. Inside the callback,
`cast` back to the non-const pointer type to access fields:

```nim
type
  ConstVoid {.importc: "const void*", header: "<search.h>".} = ptr object
```

With `ConstVoid` in place of `pointer` in `Cmp` and `compare`,
`nimony c repro.nim` succeeds.
