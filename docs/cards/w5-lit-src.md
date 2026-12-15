# Task card: w5-lit-src (literal cleanup)

You are `w5-lit-src`, one of five agents doing the same cleanup on separate
files of the KIT → Nimony port. Read `AGENTS.md`, then in `docs/PORTING.md`
the section *Values* (its new *Literals* bullet is your rule), then the
skills `nim-style-guide` and `nimony-porting`.

## Problem

The code carries C habits in numeric literals: `'f32`/`'u8`/`'u32`/`'i32`
suffixes where the type is already known, and `.0` on whole numbers
(`1.0'f32`, `Rgba(r: 0'u8, g: 51'u8, …)`, `open(640, 480, 0.75'f32, 0)`).

## Rules (from the brief)

1. No suffix where the type is already known: a declared type
   (`let x: float32 = 45`, `const Half: float32 = 0.5`), a proc parameter, an
   object field, an array element after the first of a typed array, or the
   other operand (`a * 0.5` with `a: float32` stays float32).
2. Whole numbers without `.0`: `45`, not `45.0`; `1`, not `1.0'f32`, when
   rule 1 applies. Keep `.0` only where the value must be a float and nothing
   else says so (`let s = 1.0` meaning float64, `x / 2.0` with `x` an
   int is a type error anyway).
3. Keep a suffix (or use `float32(x)`) where the literal alone decides the
   type and would otherwise be float64/int: `let half = 0.5'f32`, an untyped
   `const`, `var t = 0'f32`, the first element of an inferred array, an
   overloaded or generic call where removing it changes which proc is
   picked. Preferably give the declaration a type instead
   (`var t: float32 = 0`) when that reads better. Nimony converts literals
   implicitly but **not** float64 variables: never remove a `float32(...)`
   around a non-literal.
4. Never write C suffixes (`0.0f`). Comments that quote KIT's C code
   (`// 0.5f`, `# C: 1.0f`) stay as they are.

Scope limits:
- Literals only. Don't rename anything, don't touch formatting elsewhere,
  no behaviour change. If a value would change (different type, different
  overload, different float rounding), keep the original form.
- `importc`/FFI constants whose only type source is the suffix
  (`SDL_X* = 0x20'u32`) keep it. Large byte blobs (`array[N, uint8] = [0x03'u8, …]`):
  drop the suffixes only when the declaration carries the element type.
- If the compiler rejects the natural form where the brief says it should
  work, keep it natural, mark `# GAP: …`, add a Gaps row in
  `docs/PORTING.md`, and report it (don't add the suffix back as a
  workaround without saying so).

## You own

- every `src/kit/*.nim` except `ddcore.nim`, `ddgizmo.nim`, `debugdraw.nim`
- every `src/kit/ffi/*.nim`
- `src/kit.nim` if present

No other file. Don't touch `src/` if it's not listed above: if one of your
files only compiles after a change elsewhere, report it.

## Build

Use `--nimcache:nimcache/w5-lit-src` for every build, e.g.
`nimony c --nimcache:nimcache/w5-lit-src -p:src src/kit.nim`. Check
your work with the tests (read-only for you), e.g.
`nimony c -r --nimcache:nimcache/w5-lit-src -p:src tests/tinput.nim`. Don't run
`tests/run.sh` or the demo scripts (they share nimcaches with the other
agents running now); the lead runs them afterwards.

## Acceptance

`src/kit.nim` compiles; these tests built with your nimcache end with `ok` or
`skip: …`: tapp taudio tcolor tease tfx timgui tinput ttouch ttypes tui
twindow tfont ttexture.

Report per file: suffix and `.0` counts before and after
(`grep -oE "'(f32|f64|u8|u16|u32|u64|i8|i16|i32|i64)\b" FILE | wc -l`,
`grep -oE '\b[0-9]+\.0\b' FILE | wc -l`), the kinds of suffix you kept and
why, gaps, and the commands you ran with their results.
