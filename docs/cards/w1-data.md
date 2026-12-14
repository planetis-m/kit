# Task card: w1-data (Wave 1A, data and utils)

You are `w1-data`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it), then the skills `nimony-porting`, `nimony-nim2-differences`,
`nimony-error-handling`, `nim-code-organization`, `nim-style-guide`,
`nim-testing`, `nimony-bug-reporting`, `nim-api-design`,
`nim-string-parsing`, `nimony-sso-strings`.

## You own

- `src/kit/json.nim`, `src/kit/xml.nim`, `src/kit/language.nim`,
  `src/kit/ease.nim`
- `tests/tjson.nim`, `tests/txml.nim`, `tests/tlanguage.nim`,
  `tests/tease.nim`, and fixture files under `tests/data/` (a small `.mo`
  file for `language`: generate it with `msgfmt` if it is installed, or write
  it from a test with the documented `.mo` layout)

## KIT source slice

- `kits/kit.data/kit.h` (API and the two `AUTOTEST` blocks),
  `kits/kit.data/kit.json.h`, `kits/kit.data/kit.xml.h`.
- `kit.c` 532–552 (`language`: the `.mo` reader and `translate`).
- `kits/kit.ease/kit.ease.h` (all live functions and `ease_ping`'s name
  table; the `#if 0` block is dead code).
- To learn what the vendored parsers return, you may read
  `kits/kit.data/3rd_json5.h` and `3rd_xml.h` (`xml_find`, `xml_find_down`,
  `xml_find_next`, `xml_text`, `xml_tag`, `xml_att`). They are not ported or
  bound: the port uses Nimony's `std/json` and `std/parsexml` or
  `std/xmlparser`/`std/xmltree` (read them in
  `/home/ageralis/Projects/nimony/lib/std/`).

## Deliverable

The `json`, `xml`, `language` and `ease` services of the API manifest, with
those signatures. Points to get right:

- `json`: a stack of pushed documents (`push`/`pop`), queries against the
  top one. Path keys split on any of `/[.]` as `each_string` does
  (`"/children/a"`, `"/children.b"`, `"/children[c]"`, `"/array[2]"`). Same
  results for missing keys (0, 0.0, `""`, count 0, `node` false), for
  integers read as floats, and for `null` read as a string. JSON5 syntax that
  `std/json` rejects (comments, unquoted keys, single quotes, hex, `+1`,
  `NaN`/`Infinity`, trailing commas) is a gap, not a reason to write a
  parser: record it once in the Gaps table.
- `xml`: the same stack, and the path language of `xml_path` (`/tag`,
  `[n]` sibling index, `@attr`, `$` text), `count` of same-tag siblings,
  `integer`/`floating` via `atoi`/`atof` semantics (leading number, else 0).
- `language.load` replaces the table and reads a `.mo` file (magic
  `0x950412de`, revision 0, little-endian only as KIT); `translate` returns
  the value, or `"[[key]]"` when missing.
- `ease`: every function bit-for-bit in `float32` arithmetic, the
  name-table lookup with its start-index shortcut, clamping, and the linear
  fallback for unknown names.
- `json.pushf`, `xml.pushf` and `language.load` read files through
  `file.read(url): string` from `src/kit/file.nim`, which `w1-runtime` is
  writing in parallel. Do `json`, `xml` (without `pushf`) and `ease` first,
  with their tests. Then, if `src/kit/file.nim` exists and compiles, finish
  `pushf` and `language`; if it does not, stop there and say so in your
  report, and the lead will resume you.

## Tests

- `tjson`: port KIT's `AUTOTEST`. Its document is JSON5: assert what
  `json.push` does with it (and mark the gap), then run the same assertions
  on the equivalent strict-JSON document. Also stack behaviour (two pushes,
  pop, query the first).
- `txml`: port KIT's XML `AUTOTEST`, plus `[n]`, `count`, `integer`,
  `floating` and a missing path.
- `tlanguage`: load the fixture, translate a present and a missing key,
  reload replaces the table, a missing file returns false.
- `tease`: values of every named curve at t = 0, 0.25, 0.5, 0.75, 1 checked
  against hand-computed `float32` values from the C formulas, plus clamping,
  unknown names, `pong`, `pingpong`, `pongping`.

## Acceptance

```sh
for t in tjson txml tlanguage tease; do
  nimony c -r --nimcache:nimcache/w1-data -p:src tests/$t.nim
  nimony c -r -d:release --nimcache:nimcache/w1-data-rel -p:src tests/$t.nim
done
```

All eight runs print `ok` (or, if `file.nim` was not ready, the runs you
could do, and say which are missing).

Depends on: `w1-runtime` for `file` (in parallel). Budget: about 450 KIT
lines of logic.
