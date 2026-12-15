# `borrowCStringUnsafe` copies; its name says it borrows, and the one-argument overload duplicates `fromCString`

Filed: https://github.com/planetis-m/nimony-bugs-llms/issues/937

Nimony 0.6.5, commit `2efa162f`, Linux amd64, GCC 16.2.1, C backend (`nimony c`).

`system.borrowCStringUnsafe(s: cstring; l: int)` and
`borrowCStringUnsafe(s: cstring)` allocate a new string and copy the bytes,
exactly like `fromCString`. Nothing is borrowed, and nothing is unsafe beyond
reading `l` bytes from `s`: the result stays valid after the C buffer is
changed or freed. The name tells callers the opposite, so they avoid it where
it is the right tool (a C API returning pointer + length without a NUL), or
reach for it expecting a zero-copy view and get an allocation.

## Reproduction

Save the file in an empty directory and run the command below.

`borrow_copies.nim`:

```nim
import std/assertions

proc c_malloc(n: csize_t): nil pointer {.importc: "malloc", header: "<stdlib.h>".}
proc c_free(p: nil pointer) {.importc: "free", header: "<stdlib.h>".}

proc main() =
  let buf = cast[ptr UncheckedArray[char]](c_malloc(4))
  buf[0] = 'a'; buf[1] = 'b'; buf[2] = 'c'; buf[3] = '\0'
  let p = cast[cstring](buf)
  let borrowed = borrowCStringUnsafe(p)
  let borrowedLen = borrowCStringUnsafe(p, 3)
  let copied = fromCString(p)
  buf[0] = 'X'                # change the C buffer
  c_free(buf)                 # and free it
  assert borrowed == "abc"    # unaffected: it was copied
  assert borrowedLen == "abc"
  assert copied == "abc"

main()
```

Command:

```sh
nimony c -r --nimcache:nimcache borrow_copies.nim
```

## Actual

The program runs and every assertion holds: both `borrowCStringUnsafe`
overloads return independent copies.

## Expected

Either the name matches the behaviour or the behaviour matches the name:

- rename it to what it does, e.g. `fromCString(s: cstring; len: int)` as an
  overload of the existing `fromCString`, and drop the one-argument
  `borrowCStringUnsafe`, whose body is `fromCString`'s; or
- make it a real borrow (a non-owning view whose lifetime is the caller's
  responsibility), as "borrow" and "Unsafe" promise.

## Notes

- `lib/std/system/stringimpl.nim`: `borrowCStringUnsafe(s, l)` allocates and
  `copyMem`s (lines 1091–1107); `borrowCStringUnsafe(s)` calls it with
  `len(s)`; `fromCString(s)` (line 1125) repeats the same body.
- The compiler uses the one-argument overload as an ordinary conversion:
  `src/hexer/stringcases.nim` (`BorrowCStringUnsafeOp`) converts a `cstring`
  `case` selector to `string` with it. `src/lib/stringviews.nim` and the
  tests `tests/nimony/ffi/temit.nim` and `tests/nimony/stdlib/tmemfiles.nim`
  also use it as a copy.
- `lib/std` never calls it; C strings come back with `$` (`fromCString`).
