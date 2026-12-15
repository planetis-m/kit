# Feature request: `Path` overloads and results for `std/syncio`, `std/os` and `std/dynlib`

Filed: https://github.com/planetis-m/nimony-bugs-llms/issues/948

Nimony 0.6.5, commit `2efa162f`, Linux amd64, C backend (`nimony c`).

`std/paths`, `std/dirs`, `std/files`, `std/appdirs` and `std/tempfiles` use
`Path`, but several everyday file and library procs still take or return
`string`, so callers that keep paths as `Path` must convert with `$p`:

- `std/syncio`: `readFile`, `writeFile`, `open` take `string`.
- `std/os`: `fileExists`, `getFileSize` take `string`; `getAppDir` returns
  `string`.
- `std/dynlib`: `loadLib` takes `string`.

This is a feature request for `Path` overloads (and a `Path` result for
`getAppDir`), not a bug report: the current signatures are consistent with
the rest of those modules. `doc/stdlib.md` documents `Path` for the paths,
dirs and files modules and does not state that `syncio`, `os` and `dynlib`
are meant to stay string-only.

## Reproduction

Save the files in an empty directory and run the commands below.

`readpath.nim`:

```nim
import std/paths
import std/syncio
import std/dynlib

let p = path("file.txt")
discard readFile(p)
writeFile(p, "x")
discard open(p)
```

`ospath.nim`:

```nim
import std/paths
import std/os

let p = path("file.txt")
discard fileExists(p)
discard getFileSize(p)
```

`dynpath.nim`:

```nim
import std/paths
import std/dynlib

let p = path("libSDL3.so.0")
discard loadLib(p)
```

Commands:

```sh
nimony c --nimcache:<nimcache> readpath.nim
nimony c --nimcache:<nimcache> ospath.nim
nimony c --nimcache:<nimcache> dynpath.nim
```

## Actual

```
readpath.nim(6, 17) Error: Type mismatch at [position]
readFile(p)
[1] expected: string but got: Path (declared in <nimony>/lib/std/syncio.nim(559, 1))
readpath.nim(7, 10) Error: Type mismatch at [position]
writeFile(p, "x")
[1] expected: string but got: Path (declared in <nimony>/lib/std/syncio.nim(572, 1))
[1] expected: string but got: Path (declared in <nimony>/lib/std/syncio.nim(584, 1))
readpath.nim(8, 13) Error: Type mismatch at [position]
open(p)
[1] expected: ref FileObj but got: Path (declared in <nimony>/lib/std/syncio.nim(314, 1))
[1] expected: ref FileObj but got: Path (declared in <nimony>/lib/std/syncio.nim(410, 1))
[1] expected: string but got: Path (declared in <nimony>/lib/std/syncio.nim(444, 1))
```

```
ospath.nim(5, 19) Error: Type mismatch at [position]
fileExists(p)
[1] expected: string but got: Path (declared in <nimony>/lib/std/private/oscommons.nim(111, 3))
ospath.nim(6, 20) Error: Type mismatch at [position]
getFileSize(p)
[1] expected: string but got: Path (declared in <nimony>/lib/std/os.nim(536, 1))
```

```
dynpath.nim(5, 16) Error: Type mismatch at [position]
loadLib(p)
[1] expected: string but got: Path (declared in <nimony>/lib/std/dynlib.nim(101, 1))
[1] too many arguments (declared in <nimony>/lib/std/dynlib.nim(114, 1))
```

## Expected

These calls accept the `Path` value directly and `getAppDir()` returns a
`Path` (or a `Path`-returning counterpart exists), matching
`std/paths`, `std/dirs` and `std/files`.
