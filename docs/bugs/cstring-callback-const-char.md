# Manual says `cstring` is compatible with C `char*`, but it is emitted as `unsigned char*`, so a `cstring` callback is rejected for a `char*` callback type

Filed upstream as planetis-m/nimony-bugs-llms#931 (https://github.com/planetis-m/nimony-bugs-llms/issues/931) on 2026-12-14.

Nimony 0.6.5, commit `2efa162f`, Linux amd64, GCC 16.2.1, C backend (`nimony c`).

Kind: documentation bug. Emitting `cstring` as `NC8*` (`unsigned char*`) is
a design choice, not a codegen slip, but `doc/language.md` still promises
`char*` compatibility. That difference is harmless for direct calls. It
breaks for callbacks: C function-pointer types need compatible parameter
types, and since GCC 14 the mismatch is an error. Nim 2.4.3 emits `char*`
and compiles the program below.

## Reproduction

Save both files in an empty directory and run the command below.

`charcb.nim`:

```nim
type Cb = proc (s: cstring) {.cdecl.}
proc call(cb: Cb) {.importc: "call_it", header: "cb.h".}
proc mine(s: cstring) {.cdecl.} = discard
call(mine)
```

`cb.h`:

```c
typedef void (*Cb)(char *);
static inline void call_it(Cb cb) { cb("x"); }
```

## Actual

```
$ nimony c --passC:-I. charcb.nim
<nimcache>/c/chavatw1k1/chavatw1k1.c: In function ‘main’:
<nimcache>/c/chavatw1k1/chavatw1k1.c:480:15: error: passing argument 1 of ‘call_it’ from incompatible pointer type [-Wincompatible-pointer-types]
  480 |       call_it(mine_0_chavatw1k1);
      |               ^~~~~~~~~~~~~~~~~
      |               |
      |               void (*)(NC8 *) {aka void (*)(unsigned char *)}
In file included from <nimcache>/c/chavatw1k1/chavatw1k1.c:459:
./cb.h:2:31: note: expected ‘Cb’ {aka ‘void (*)(char *)’} but argument is of type ‘void (*)(NC8 *)’ {aka ‘void (*)(unsigned char *)’}
    2 | static inline void call_it(Cb cb) { cb("x"); }
      |                            ~~~^~
<nimcache>/c/chavatw1k1/chavatw1k1.c:468:15: note: ‘mine_0_chavatw1k1’ declared here
  468 | N_CDECL(void, mine_0_chavatw1k1)(NC8* s_1){
      |               ^~~~~~~~~~~~~~~~~
<nimcache>/c/chavatw1k1/chavatw1k1.c:249:44: note: in definition of macro ‘N_CDECL’
  249 | #    define N_CDECL(rettype, name) rettype name
      |                                            ^~~~
./cb.h:1:16: note: ‘Cb’ declared here
    1 | typedef void (*Cb)(char *);
      |                ^~
nifmake: command failed (exit code 1): gcc -c -Wno-attributes -fwrapv -fno-math-errno -Wno-stringop-overflow -O1 -I. -I. <nimcache>/c/chavatw1k1/chavatw1k1.c -o <nimcache>/c/chavatw1k1/chavatw1k1.o
FAILURE: <nimony>/bin/nifmake --base:. --rerun -j run --done:51,100 <nimcache>/c/chavatw1k1.final.build.nif
```

`nim c --passC:-I. charcb.nim` with Nim 2.4.3 succeeds.

## Expected

Either the program compiles, as `doc/language.md` "cstring type" promises:
"For the C backend the `cstring` type represents a pointer to a
zero-terminated char array compatible with the type `char*` in ANSI C".
Or, if `unsigned char*` stays, the manual says so and names the type to use
for a C `char*` in FFI signatures.

## Unsigned `char` is intended

- `src/lengc/cprelude.nim`: `typedef unsigned char NC8;`.
- `src/hexer/lengcgen.nim`, `genEnvironDecls`: the compiler declares an
  `importc "char"` type for `main`'s `argv` "instead of NC8 (unsigned char).
  The C standard requires char** for main's argv."
- `lib/std/posix/posix.nim`: `type CChar* {.importc: "char", nodecl.} = int8`
  with the comment "Use plain C char for execve's char** (cstring uses
  unsigned char*)".
- `lib/std/system/ctypes.nim` exports `cchar* {.importc: "char", nodecl.}`.

So the compiler and the stdlib already work around the difference. Only the
manual still says `char*`.

## Suggested fixes

Any of these, for the maintainers to choose:

1. Fix the manual's "cstring type" section: `cstring` is `unsigned char*` on
   the C backend. For a C `char*` in a callback or `importc` signature, use
   `ptr cchar` (this compiles, see below) and `cast[cstring]` inside.
2. Emit `char*` for `cstring` in the parameter and return types of
   `{.cdecl.}`/`importc` procs and proc types.
3. Make `cstring` itself `char*` on the C backend and keep `NC8` for `char`.

## Notes

- With `ptr cchar` in place of `cstring` in `Cb` and `mine`, and
  `echo cast[cstring](s)` in the body (`import std/syncio`),
  `nimony c -r --passC:-I. charcb.nim` compiles and prints `x`.
- A `const char*` callback type fails the same way (`expected ‘CCb’ {aka
  ‘void (*)(const char *)’} but argument is of type ‘void (*)(NC8 *)’`).
  Nim 2.4.3 fails there as well (`void (*)(char *)` against
  `const char *`), so that part is the missing `const` qualifier,
  drafted in `const-pointer-callback-param.md`. The Nim 2 idiom
  `type ConstChar {.importc: "const char*", nodecl.} = cstring` does not
  help in Nimony because the alias's importc name is dropped
  (`importc-alias-of-pointer-cstring-ignored.md`).
- Direct calls are not affected: `proc takes(s: cstring): cint {.importc,
  header: "t.h".}` against `static inline int takes(char *s)` compiles with
  no diagnostic under nimony's default GCC flags and `echo takes("x")`
  prints `120`. Only function-pointer types need compatible parameters.
- #2148 (closed) showed the same `NC8*` against `const char*` mismatch as a
  `-Wbuiltin-declaration-mismatch` warning for `execve`. No open issue found for "cstring
  unsigned char", "callback cstring", "cchar".
- Current upstream master was not checked beyond commit `2efa162f`.

## Workaround

For a `char*` callback parameter, use `ptr cchar`. For `const char*`, alias
`ptr object`, whose importc name is kept:

```nim
type ConstChar {.importc: "const char*", nodecl.} = ptr object
```

and `cast[cstring](p)` inside the callback.
