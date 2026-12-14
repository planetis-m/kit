# Feature request: a way to declare a `const`-qualified pointer parameter for C callbacks

Filed upstream as planetis-m/nimony-bugs-llms#932 (https://github.com/planetis-m/nimony-bugs-llms/issues/932) on 2026-12-14.

Nimony 0.6.5, commit `2efa162f`, Linux amd64, GCC 16.2.1, C backend (`nimony c`).

Kind: feature request, not a bug. Nim has no `const` pointer qualifier, and
Nim 2.4.3 fails on the same program in the same way. Since GCC 14,
`-Wincompatible-pointer-types` is an error by default in C too, so a Nim
callback with a `pointer` parameter can no longer be passed where a C header
declares a callback taking `const void*` (`qsort`, `bsearch`, `tsearch`,
many SDL callbacks). This request asks for a documented way to declare such
a callback.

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

## Actual

```
$ nimony c repro.nim
<nimcache>/c/repn6ksyd1/repn6ksyd1.c: In function ‘main’:
<nimcache>/c/repn6ksyd1/repn6ksyd1.c:486:76: error: passing argument 3 of ‘tsearch’ from incompatible pointer type [-Wincompatible-pointer-types]
  486 |       void* X60QxX60Qh_1 = tsearch(key_0_repn6ksyd1, (&root_0_repn6ksyd1), compare_0_repn6ksyd1);
      |                                                                            ^~~~~~~~~~~~~~~~~~~~
      |                                                                            |
      |                                                                            int (*)(void *, void *)
In file included from <nimcache>/c/repn6ksyd1/repn6ksyd1.c:459:
<usr>/include/search.h:130:37: note: expected ‘__compar_fn_t’ {aka ‘int (*)(const void *, const void *)’} but argument is of type ‘int (*)(void *, void *)’
  130 |                       __compar_fn_t __compar);
      |                       ~~~~~~~~~~~~~~^~~~~~~~
<nimcache>/c/repn6ksyd1/repn6ksyd1.c:470:14: note: ‘compare_0_repn6ksyd1’ declared here
  470 | N_CDECL(int, compare_0_repn6ksyd1)(void* a_1, void* b_1){
      |              ^~~~~~~~~~~~~~~~~~~~
<nimcache>/c/repn6ksyd1/repn6ksyd1.c:249:44: note: in definition of macro ‘N_CDECL’
  249 | #    define N_CDECL(rettype, name) rettype name
      |                                            ^~~~
<usr>/include/search.h:54:15: note: ‘__compar_fn_t’ declared here
   54 | typedef int (*__compar_fn_t) (const void *, const void *);
      |               ^~~~~~~~~~~~~
nifmake: command failed (exit code 1): gcc -c -Wno-attributes -fwrapv -fno-math-errno -Wno-stringop-overflow -O1 -I. <nimcache>/c/repn6ksyd1/repn6ksyd1.c -o <nimcache>/c/repn6ksyd1/repn6ksyd1.o
FAILURE: <nimony>/bin/nifmake --base:. --rerun -j run --done:51,100 <nimcache>/c/repn6ksyd1.final.build.nif
```

Nim 2.4.3, `nim c repro.nim`, fails with the same GCC error
(`expected ‘__compar_fn_t’ {aka ‘int (*)(const void *, const void *)’} but
argument is of type ‘int (*)(void *, void *)’`).

## Requested

A documented way to give a callback parameter a `const`-qualified C type.
Options, for the maintainers to choose:

1. Document the `importc` alias idiom in `doc/language.md` (FFI section),
   for example `type ConstVoid {.importc: "const void*", nodecl.} = pointer`.
   This needs the alias bug below fixed first.
2. A parameter or type pragma that adds `const` to the emitted pointer type,
   for example `proc compare(a {.constptr.}, b {.constptr.}: pointer)`.
3. Emit `const` for pointer parameters of `{.cdecl.}` procs that the callee
   never writes through. Unverified whether that would break callers that
   pass such a proc to a C callback type without `const`.

## Notes

- The Nim 2 idiom for this, an `importc` alias of `pointer`
  (`ConstVoid {.importc: "const void*", nodecl.} = pointer`), is a bug in
  Nimony: the name is dropped and `void*` is emitted. That bug is drafted
  separately in `importc-alias-of-pointer-cstring-ignored.md`, and it is the
  part worth filing first. With it fixed, option 1 is documentation only.
- No existing issue found in nim-lang/nimony for "const void callback",
  "incompatible-pointer-types" (the closed hits are unrelated closures and
  `addReadLine`).
- Current upstream master was not checked beyond commit `2efa162f`.

## Workaround

Alias `ptr object`, whose `importc` name is kept, and `cast` inside the
callback:

```nim
type
  ConstVoid {.importc: "const void*", nodecl.} = ptr object
  Cmp = proc (a, b: ConstVoid): cint {.cdecl.}

proc compare(a, b: ConstVoid): cint {.cdecl.} = 0
```

With these declarations in place of `Cmp` and `compare`, `nimony c repro.nim`
succeeds.
