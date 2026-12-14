# `cstring` callback parameter emits `NC8*`, rejected for a C `const char*` callback type

Nimony 0.6.5, commit `2efa162f`, Linux amd64, C backend (`nimony c`).

A `{.cdecl.}` proc with a `cstring` parameter gets `NC8*` (`unsigned char*`) in its generated C signature. Passing that proc where a C header expects a callback taking `const char*` fails with an incompatible-pointer-type error, because function-pointer types require compatible parameter types. The generated signature should use a type compatible with C's `const char*`.

## Reproduction

Save the file in an empty directory and run the command below.

`repro.nim`:

```nim
type
  ConstStat {.importc: "const struct stat", header: "<ftw.h>".} = object
  Ftw {.importc: "struct FTW", header: "<ftw.h>".} = object
  FtwFunc = proc (fpath: cstring; sb: ptr ConstStat; typeflag: cint;
    ftwbuf: ptr Ftw): cint {.cdecl.}

proc nftw(dirpath: cstring; fn: FtwFunc; nopenfd: cint; flags: cint): cint
  {.importc: "nftw", header: "<ftw.h>".}

proc walk(fpath: cstring; sb: ptr ConstStat; typeflag: cint;
    ftwbuf: ptr Ftw): cint {.cdecl.} =
  0

discard nftw(".", walk, 10, 0)
```

```sh
nimony c repro.nim
```

## Actual

```
<nimcache>/c/<hash>/<hash>.c: In function ‘main’:
<nimcache>/c/<hash>/<hash>.c:482:36: error: passing argument 2 of ‘nftw’ from incompatible pointer type [-Wincompatible-pointer-types]
  482 |       int X60QxX60Qh_1 = nftw(".", walk_0_repn6ksyd1, ((int)IL64(10)), ((int)IL64(0)));
      |                                    ^~~~~~~~~~~~~~~~~
      |                                    |
      |                                    int (*)(NC8 *, const struct stat *, int,  struct FTW *) {aka int (*)(unsigned char *, const struct stat *, int,  struct FTW *)}
In file included from <nimcache>/c/<hash>/<hash>.c:459:
<usr>/include/ftw.h:179:51: note: expected ‘__nftw_func_t’ {aka ‘int (*)(const char *, const struct stat *, int,  struct FTW *)’} but argument is of type ‘int (*)(NC8 *, const struct stat *, int,  struct FTW *)’ {aka ‘int (*)(unsigned char *, const struct stat *, int,  struct FTW *)’}
  179 | extern int nftw (const char *__dir, __nftw_func_t __func, int __descriptors,
      |                                     ~~~~~~~~~~~~~~^~~~~~
<nimcache>/c/<hash>/<hash>.c:468:14: note: ‘walk_0_repn6ksyd1’ declared here
  468 | N_CDECL(int, walk_0_repn6ksyd1)(NC8* fpath_1, const struct stat* sb_1, int typeflag_1, struct FTW* ftwbuf_1){
      |              ^~~~~~~~~~~~~~~~~
<nimcache>/c/<hash>/<hash>.c:249:44: note: in definition of macro ‘N_CDECL’
  249 | #    define N_CDECL(rettype, name) rettype name
      |                                            ^~~~
<usr>/include/ftw.h:121:15: note: ‘__nftw_func_t’ declared here
  121 | typedef int (*__nftw_func_t) (const char *__filename,
      |               ^~~~~~~~~~~~~
nifmake: command failed (exit code 1): gcc -c -Wno-attributes -fwrapv -fno-math-errno -Wno-stringop-overflow -O1 -I. <nimcache>/c/<hash>/<hash>.c -o <nimcache>/c/<hash>/<hash>.o
FAILURE: <nimony>/bin/nifmake --base:. --rerun -j run --done:51,100 <nimcache>/c/<hash>/<hash>.final.build.nif
```

## Expected

The program compiles: the callback parameter should be compatible with the header's `const char *`.

## Workaround

Declare an `importc` type whose C spelling is `const char*` and use it for the callback parameter. `cast[cstring](...)` recovers a Nim `cstring` inside the callback.

```nim
type
  ConstChar {.importc: "const char*", header: "<ftw.h>".} = ptr object

proc walk(fpath: ConstChar; sb: ptr ConstStat; typeflag: cint;
    ftwbuf: ptr Ftw): cint {.cdecl.} =
  0
```

With `ConstChar` in place of `cstring` in `FtwFunc` and `walk`, `nimony c repro.nim` succeeds.
