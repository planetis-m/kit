# `type T {.importc: "const void*".} = pointer` is emitted as `void*`: the importc name of a `pointer` or `cstring` alias is dropped

Filed upstream as planetis-m/nimony-bugs-llms#928 (https://github.com/planetis-m/nimony-bugs-llms/issues/928) on 2026-12-14.

Nimony 0.6.5, commit `2efa162f`, Linux amd64, GCC 16.2.1, C backend (`nimony c`).

An `importc` type alias of `pointer` or `cstring` is emitted as the builtin
C type (`void*`, `NC8*`), not as the imported name. Aliases of `int32` or
`char` keep their imported name. This is the usual Nim 2 way to spell a
`const` pointer for FFI, and Nim 2.4.3 compiles the program below. In
Nimony the C compiler then rejects a callback whose C type takes
`const void*`.

## Reproduction

Save the file in an empty directory and run the command below.

`importc_pointer_alias.nim`:

```nim
type
  ConstVoid {.importc: "const void*", nodecl.} = pointer
  Cmp = proc (a, b: ConstVoid): cint {.cdecl.}

proc tsearch(key: pointer; root: ptr pointer; compar: Cmp): pointer
  {.importc, header: "<search.h>".}

proc compare(a, b: ConstVoid): cint {.cdecl.} = 0

var key = cast[pointer](nil)
var root = cast[pointer](nil)
discard tsearch(key, addr root, compare)
```

## Actual

```
$ nimony c importc_pointer_alias.nim
<nimcache>/c/imp4fy4il/imp4fy4il.c: In function ‘main’:
<nimcache>/c/imp4fy4il/imp4fy4il.c:486:74: error: passing argument 3 of ‘tsearch’ from incompatible pointer type [-Wincompatible-pointer-types]
  486 |       void* X60QxX60Qh_1 = tsearch(key_0_imp4fy4il, (&root_0_imp4fy4il), compare_0_imp4fy4il);
      |                                                                          ^~~~~~~~~~~~~~~~~~~
      |                                                                          |
      |                                                                          int (*)(void *, void *)
In file included from <nimcache>/c/imp4fy4il/imp4fy4il.c:459:
<usr>/include/search.h:130:37: note: expected ‘__compar_fn_t’ {aka ‘int (*)(const void *, const void *)’} but argument is of type ‘int (*)(void *, void *)’
  130 |                       __compar_fn_t __compar);
      |                       ~~~~~~~~~~~~~~^~~~~~~~
<nimcache>/c/imp4fy4il/imp4fy4il.c:470:14: note: ‘compare_0_imp4fy4il’ declared here
  470 | N_CDECL(int, compare_0_imp4fy4il)(void* a_1, void* b_1){
      |              ^~~~~~~~~~~~~~~~~~~
<nimcache>/c/imp4fy4il/imp4fy4il.c:249:44: note: in definition of macro ‘N_CDECL’
  249 | #    define N_CDECL(rettype, name) rettype name
      |                                            ^~~~
<usr>/include/search.h:54:15: note: ‘__compar_fn_t’ declared here
   54 | typedef int (*__compar_fn_t) (const void *, const void *);
      |               ^~~~~~~~~~~~~
nifmake: command failed (exit code 1): gcc -c -Wno-attributes -fwrapv -fno-math-errno -Wno-stringop-overflow -O1 -I. <nimcache>/c/imp4fy4il/imp4fy4il.c -o <nimcache>/c/imp4fy4il/imp4fy4il.o
FAILURE: <nimony>/bin/nifmake --base:. --rerun -j run --done:51,100 <nimcache>/c/imp4fy4il.final.build.nif
```

## Expected

The program compiles, with `compare` emitted as
`int compare(const void* a, const void* b)`. Nim 2.4.3 (`nim c`) compiles
it and emits `const void*`.

## Reproduction 2: which base types lose the name

`importc_alias.nim`, compiled with `nimony c importc_alias.nim`; it compiles,
so look at the emitted C signature of the `exportc` proc `f` in the nimcache:

```nim
type
  ConstVoid {.importc: "const void*", nodecl.} = pointer
  ConstChar {.importc: "const char*", nodecl.} = cstring
  CInt {.importc: "int", nodecl.} = int32
proc f(a: ConstVoid; b: ConstChar; c: CInt) {.exportc.} = discard
var i = 0
f(cast[ConstVoid](addr i), cast[ConstChar](addr i), CInt(0))
```

Nimony emits:

```
void f(void* a_0, NC8* b_0, int c_0){
```

Nim 2.4.3 emits:

```
N_LIB_PRIVATE N_NIMCALL(void, f)(const void* a_p0, const char* b_p1, int c_p2) {
```

The `int32` alias keeps its name, the `pointer` and `cstring` aliases do not.
The same holds for globals and locals of these types (`void* gv_0_...`).

## Cause

- `src/nimony/semdecls.nim`, `fitTypeToPragmas`, accepts `importc` on an
  alias of `IntT, UIntT, FloatT, CharT, PointerT, CstringT` and rebuilds the
  type with the `(importc "...")` attribute after the kind's payload.
- `src/hexer/lengcgen.nim`, `trType`: the `PointerT` arm emits
  `(ptr (void))` and the `CstringT` arm emits `(aptr (c 8))`; both then call
  `takeParRi dest, n, ptrStart`, which skips the rest of the subtree,
  including the `(importc ...)` attribute. Unverified: the `IntT`/`CharT`
  arms forward the attribute, which is why `cint` and `cchar` work.

## Notes

- `tests/nimony/ffi/timportccstring.nim` declares an `importc` alias of
  `cstring`, but it only checks that the program compiles, which it also
  does when the name is dropped.
- An `importc` on `ptr object` keeps its name
  (`ConstVoid {.importc: "const void*", nodecl.} = ptr object` emits
  `const void*`), which is the workaround below.
- No existing issue found in nim-lang/nimony for "importc pointer alias",
  "importc cstring alias", "const void*".
- Current upstream master was not checked beyond commit `2efa162f`.

## Workaround

Alias `ptr object` instead of `pointer`/`cstring`, and `cast` to the type
you need inside the callback:

```nim
type ConstVoid {.importc: "const void*", nodecl.} = ptr object
```
