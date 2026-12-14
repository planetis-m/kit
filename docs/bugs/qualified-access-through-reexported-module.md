# `m.sym` is "undeclared identifier in module" when `m` is reached through a re-export and `sym` is something `m` re-exports

Filed upstream as planetis-m/nimony-bugs-llms#929 (https://github.com/planetis-m/nimony-bugs-llms/issues/929) on 2026-12-14.

Nimony 0.6.5, commit `2efa162f` (current master), Linux amd64, C backend (`nimony c`).

When module `outer` re-exports `inner`, `import outer; outer.hello()` works.
When `outer` itself comes in through a re-export (`import facade`, where
`facade` does `export outer`), `outer.hello()` fails with "undeclared
identifier in module", although `hello()`, `facade.hello()` and `inner.hello()`
all resolve. Qualifying with `outer` should find everything `outer` exports,
however `outer` was imported.

## Reproduction

Save the files in an empty directory and run the command below.

`t2.nim`:

```nim
import std/syncio
import facade
echo outer.hello()
```

`facade.nim`:

```nim
import outer
export outer
```

`outer.nim`:

```nim
import inner
export inner
```

`inner.nim`:

```nim
proc hello*(): int = 7
```

## Actual

```
$ nimony c --nimcache:nc -r t2.nim
t2.nim(3, 1) Trace: instantiation from here
t2.nim(3, 11) Error: undeclared identifier in module: 'hello'
nifmake: command failed (exit code 1): <nimony>/bin/nimsem --base:. --define:nimNativeAlloc --nimcache:nc --stdcachedir:<stdcache> --optionkey:32E007AAAE9190004C6987A9085BD6E2399EFD74 m --isMain <nimcache>/<hash>.p.nif
FAILURE: <nimony>/bin/nifmake --base:. -j run --done:0,50 <nimcache>/<hash>.build.nif
```

## Expected

`7`, as Nim 2.4.3 prints. `doc/language.md`, "Export statement": "When the
exported symbol is another module, all of its definitions will be forwarded."

## Notes

Probes, each run in a fresh directory and nimcache (same `inner`, `outer`,
`facade` unless stated):

| Main module | Nimony | Nim 2.4.3 |
|---|---|---|
| `import outer` / `echo outer.hello()` | 7 | 7 |
| `import facade` / `echo outer.hello()` | error above | 7 |
| `import facade` / `echo hello()` | 7 | not checked |
| `import facade` / `echo facade.hello()` | 7 | 7 |
| `import facade` / `echo inner.hello()` | 7 | 7 |
| `import facade, outer` / `echo outer.hello()` | 7 | not checked |
| `outer.nim` also declares `proc own*(): int = 3`; `import facade` / `echo outer.own()` | 3 | 3 |
| `outer.nim` is `import inner` / `export inner.hello`; `import facade` / `echo outer.hello()` | same error | 7 |
| `outer.nim` is `from inner import hello` / `export hello`; `import facade` / `echo outer.hello()` | same error | 7 |
| chain `inner` <- `outer` <- `mid` <- `facade`, each `export`s the previous; `import facade` / `echo mid.hello()` | same error | 7 |
| same chain; `import facade` / `echo outer.hello()` | same error | 7 |

So the module's own declarations are found, its re-exports are not, at any
depth below the directly imported module, and for whole-module and per-symbol
re-exports alike. Importing `outer` directly as well makes it work.

The existing tests `tests/nimony/modules/tqualifiedreexport{1,2,3}.nim` (from
#961) only qualify with the directly imported module.

Motivation: a library façade module re-exports per-service modules so callers
write `service.member(...)`. One service module is split into two files and
re-exports them; through the façade, callers lose `service.member` for
everything in those files.

## Cause

`semimport.nim`, `importSingleFileConsiderExports`: it follows the export
chain breadth-first, but records every forwarded module in the `exports`
table of `source`, the module named in the `import` statement:

```nim
let source = importSingleFile(c, dest, f1, origin, filter, exports, info)
while exports.len != 0:
  ...
  for ex in exports:
    let forward = importSingleFile(c, dest, file, origin, ex[1], newExports, info)
    let modEntry = addr c.importedModules.getOrQuit(source)
    ... modEntry[].exports[forward] = ex[1]
```

For `import facade` this gives `facade.exports = {outer, inner}` and leaves
`outer.exports` empty. Qualified lookup
(`sem.nim` `semQualifiedIdent` -> `sembasics.nim`
`rawBuildSymChoiceForForeignModule`) searches the module's `iface` and then
recurses through its `exports` table, so `facade.hello` and `inner.hello` are
found but `outer.hello` is not. Unverified fix direction: record each
forwarded module under the module that exported it (carry the exporter along
with each `exports`/`newExports` entry) rather than under `source`.
