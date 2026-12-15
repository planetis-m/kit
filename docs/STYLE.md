# Style rules

Naming and numeric-type rules for all Nim code in this repository. They
apply on top of the `nim-style-guide` skill and the porting brief
(`docs/PORTING.md`).

## 1. Names

| Kind | Case | Example |
|---|---|---|
| Variables, parameters, procs, templates, fields | camelCase | `framesCounter`, `updateCamera()`, `deltaX` |
| Types | PascalCase | `Float2`, `Event`, `GizmoAxis` |
| Constants (`const`), exported or not | PascalCase | `MaxPasses`, `ScreenSize`, `DdCyan`, `UiOpen` |

- C names convert to camelCase: `delta_x` → `deltaX`, `swipe_left` →
  `swipeLeft`.
- KIT's `kit` colour prefix is dropped: `Black`, `Gray1` … `Yellow`, not
  `kitBlack`. Other prefixes stay: `DdCyan`, `UiOpen`.
- Enums are `{.pure.}` with unprefixed PascalCase values, written
  unqualified unless nothing gives the type (`nim-style-guide`):
  `Key {.pure.} = enum` … `Escape`, `Left`; `GizmoAxis.X` only in
  `let a = GizmoAxis.X`, where no parameter, field or declared type says
  which enum.
- Keep these names as they are:
  - FFI names copied from C (`SDL_INIT_VIDEO`, `AL_LOOPING`, `SDL_Event`);
  - C macro names ported literally (`C_PI`).

## 2. Number types

| C | Nim API (`src/kit/*.nim`) | FFI (`src/kit/ffi/*.nim`) |
|---|---|---|
| `float` | `float32` | `cfloat` / `float32` |
| `double` | `float64` | `cdouble` / `float64` |
| `int` (counts, sizes, indices, flags) | `int` | `cint` |
| `unsigned int`, RGBA colours | `uint32` | `cuint` / `uint32` |
| fixed-width (`uint8_t`, `uint64_t`, …) | same width (`uint8`, `uint64`, …) | same |

- A C `int` becomes plain `int` in the Nim API, so it works with `.len`,
  indices and `for` loops without casts. It stays `cint` at the FFI edge,
  and the wrapper converts.
- KIT's 1-based handles are `distinct uint32` (`Texture`, `Font`, `Sample`,
  `Speaker`).

## 3. Literals

**Give the declaration a type, not the literal a suffix.** If a type is
known, the literal needs neither a suffix nor `.0`:

```nim
let posX: float32 = 22.5
let counter: int32 = 0
var t: float32 = 0                      # not: var t = 0'f32
render.open(640, 480, 0.75, 0)          # parameters carry the types
Rgba(r: 0, g: 51, b: 225, a: 255)       # fields carry the types
let s8: float32 = if compact: 4 else: 8 # the declaration types both branches
const Half: float32 = 0.5
x * 0.5                                 # x: float32, so this stays float32
```

1. **Whole numbers have no `.0`.** Write `45`, not `45.0`, even when the
   target is a float.
2. **Use a suffix only where nothing else gives the type.** That means:
   - the first element of an array without a declared type:
     `[60'f32, 45, 90]`;
   - a literal-only subexpression: `(3.14159265'f32 / 180) * 0.5`;
   - the branches of an `if`/`case` that sits inside an expression:
     `y + (if y == 0: 1'i32 else: 0'i32)`. A declared type doesn't reach a
     branch nested inside `+`, so typing `divisor` would not compile here;
   - unsigned literals above `high(int32)`: `0xFF4D2DD3'u32`. Nim reads an
     unsuffixed literal that large as `int64`, so it can't become a
     `uint32`;
   - an untyped `const` whose type comes from its literal:
     `SDL_X* = 0x20'u32`.
3. **Never use C suffixes** (`0.0f`, `1u`). A comment that quotes KIT's C
   code keeps them.

## 4. Conversions: what Nimony does implicitly

| From → to | Implicit? | Write |
|---|---|---|
| literal → any numeric type that can hold it | yes | `let x: float32 = 1` |
| `float64` value → `float32` | **no**, compile error | `float32(x)` |
| `int` value → `float32` | **no**, compile error | `float32(n)` |
| `float32` value mixed with `float64` | **yes, silently widens to float64** | keep both operands float32 |
| `int32`/`cint` value mixed with `int` | **yes, silently widens to int64** | keep both operands 32-bit |

The first three rows are safe: either they're exact or the compiler stops
you. The last two are the trap. An untyped `let w = 0.5` is a `float64`,
and `v + w` with `v: float32` then computes in float64 and passes the build
without a word. So:

- Never drop a suffix from an untyped binding (`let`/`var`/`const` without a
  type, or an `if` expression with no surrounding type). Give it a type or
  keep the suffix.
- To check that a change didn't introduce a widening, compare the generated
  C before and after (`nimcache/.../c/*.c`): a new `NF64`/`NI64` declaration
  or a new `((NF64)x)` cast of a non-literal marks one. Nimony drops unused
  procs from the C, so also review untyped bindings in code no test calls.
