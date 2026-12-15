# Porting KIT to Nimony

This is every porter's brief. The lead (coordinator) owns this file. Workers
edit only two parts of it: they append rows to **Gaps** and **C undefined
behaviour**. Everything else changes only through the lead.

## Source of truth

- Source: `/home/ageralis/Projects/kit` (read-only; never build or write
  there). Its public contract is `kit.h`, implemented in `kit.c`, plus the
  headers in `kits/*/`.
- KIT's own tests are thin (one `AUTOTEST` for `random` in `kit.c`, and JSON
  and XML `AUTOTEST`s in `kits/kit.data/kit.h`). Port those, and derive the
  remaining expectations from the source code, the demos (`demos/*.c`) and
  `docs/docs.md`.
- Vendored C is bound, never ported or copied. Reference it in place under the
  KIT tree through `kitDir` (see *FFI rules*).
- Compiler: `nimony` 0.6.5 (checkout `/home/ageralis/Projects/nimony`, at
  2efa162f on 2026-12-14; never build or write inside it). Its `doc/porting.md` and
  `doc/differences.md` are worth reading.

## Scope

**Ported:** the service façade and app/event model (`kit.h`, `kit.c`); the
platform services; window and graphics; the runtime services; the `string`
service's real behaviour (`count`, `match`, `matchi`, `hash`); raw input from
`kits/kit.io` without Lua; audio (`kits/kit.al`); `language`; `ease`.
KIT's `json` and `xml` query services are not ported: programs read JSON with
`std/json`, write it with `std/jsonfmt`, and handle XML with
`std/xmlparser`/`std/xmltree`. Later waves: `imgui`, `ui`, `kits/kit.ui`; then
optionally `kit.fx`, `kit.dd`, `kit.gpu`.

**Not ported** (do not bring any of it back):

- KIT's containers and C machinery in `kit/` (`alloc`, `array`, `map`,
  `bitpool`, `hash` tables, `stable`, `make`/`drop`, `zrealloc`, the ring-buffer
  `va`). Use `seq`, `Table` and `string`.
- Reflection and serialization (`kit.reflect.h`, `kit.obj`, `kit.serial`).
- Lua: the `lua` service, `3rd/3rd_minilua.h`, and everything in `kit.io`
  that runs on Lua: `input.bind`, `input.action`, `input.unbind`,
  `input.eval`. The Lua demos (`05_lua.c`, `kits/kit.io/demo.c`, `_demo3.c`,
  `demos/art/tick.lua`).
- Build plumbing: the `main` macro rewrite, `AUTORUN`, `KIT_CODE` double
  inclusion, `kits.c`, `kits.h`, `cl.bat`; unused files `_kitnew.h`,
  `kit.ui.menu.c`, `kit.ui3.h`.
- Dead code: `#if 0` blocks and commented-out code.

## Layers, modules and owners

One Nimony module per KIT service, named after the service, under
`src/kit/`. Raw C bindings live under `src/kit/ffi/`. A module imports only
from its own layer or lower, at module top level. Each file has exactly one
writer; nobody edits another owner's file. To get something changed in a file
you do not own, say so in your report.

| Layer | Modules (`src/kit/…`) | KIT source | Owner |
|---|---|---|---|
| 0 | `ffi/sdl_core.nim`, `ffi/vendor.nim` | SDL3 headers | `w0-spike` |
| 1 | `types`, `asserts`, `color`, `palette`, `endian`, `elapsed`, `sleep`, `random`, `strings`, `thread`, `timer`, `trace`, `dialog`, `os`, `file`; `ffi/sdl_runtime.nim` | `kit.h` 26–90; `kit.c` 105–109, 124–197, 222–244, 624–728, 802–806, 810–833, 886–900; `kit/kit.string.h`, `kit/kit.hash.h` (`hash` only), `kit/kit.argcv.h`, `kit/kit.trace.h` | `w1-runtime` |
| 2 | `archive`, `battery`, `clipboard`, `dll`, `folder`, `user`, `locale`; `ffi/sdl_system.nim` | `kit.c` 68–103, 114–122, 217–220, 246–260, 556–572, 922–925 | `w1-platform` |
| 2 | `language`, `ease` (`json`, `xml` dropped in w10) | `kits/kit.data/*` (not `3rd_*`), `kit.c` 532–552, `kits/kit.ease/kit.ease.h` | `w1-data` |
| 2 | `audio`, `speaker`, `listener`; `ffi/al.nim` (+ C glue in `ffi/c/`) | `kits/kit.al/kit.h`, `kit.c` 111–112, 554, 808 | `w1-audio` |
| 3 | `display`, `window`, `render`, `kitapi`, `texture`, `webcam`; `ffi/sdl_video.nim`, `ffi/net.nim` | `kit.c` 199–215, 474–530, 730–800, 835–884, 927–1046 | `w1-graphics` |
| 3 | `image`, `font`; `ffi/stb.nim`, `ffi/ttf.nim` (+ C glue in `ffi/c/`) | `kit.c` 262–314, 322–367; `kits.c` (the image codec defines) | `w1-media` |
| 3 | `input`, `keyboard`, `mouse`, `gamepad`, `rumble`, `touch`, `gesture`; `ffi/sdl_input.nim`, `ffi/sdl_gesture.nim` | `kits/kit.io/kit.input.h` without its Lua parts | `w1-input` |
| 4 | `app` | `kit.c` 13–66, 1048–1089 | `w1-runtime` (phase C) |
| 5 | `src/kit.nim` (façade: imports and re-exports every service and every `ffi` module, so programs can call raw SDL as KIT demos do) | `kit.h` | lead |
| — | `tests/run.sh`, `tests/acceptance.md`, `tools/` | — | `w1-qa` |
| — | `demos/*.nim`, `demos/run.sh` | `demos/*.c` | `w1-demos` |
| — | `tests/t<module>.nim` | — | owner of `<module>` |

| 4 | `imgui`, `ui`; `ffi/cimgui.nim` (+ C++/C glue in `ffi/c/`) | `kit.c` 369–472, 902–920; `kits/kit.ui/kit.h`, `kit.theme.h`, `kit.fonts.h`, `kit.ui.igextra.h`, and the parts of `kit.ui2.h` that `window`, `button`, `buttons`, `boolean`, `window_end` reach; `3rd/hey_imgui.*`, `3rd/cimgui`, `kits/kit.ui/3rd_*.h` are bound, not ported | `w2-ui` |
| 4 | `fx`; `ffi/sdl_gpu.nim` | `kit.c` 316–320, `kits/kit.fx/kit.fx.h` | `w2-fx` |
| — | Wave 2 demos: `demos/demo06_*.nim`, `demo07_input.nim`, `demo09_postfx.nim`, `demo10_sprite.nim` | `demos/06_*.c`, `07_input.c`, `09_postfx.c`, `10_sprite.c`, `_sprite.h` | `w2-demos` |

| 4 | `ddcore` | `kits/kit.dd/dd3d.h` 1–271, 386–1730 (API, math helpers, core implementation through the Hershey 3D labels) | `w3-dd` |
| 4 | `ddgizmo` | `kits/kit.dd/dd3d.h` 272–385, 1731–2628 (gizmos) | `w3-gizmo` |
| 4 | `dd` (re-exports `ddcore` and `ddgizmo`), `debugdraw` (the `debugdraw` service of `kits/kit.dd/kit.h`) | `kits/kit.dd/kit.h` | lead (`dd`), `w3-dd` (`debugdraw`) |
| — | Wave 3 demos: `demos/demo11_dd.nim`, `demo11_bvh.nim` (+ `_dd_console.h`, `_mesh_demo.h` helpers) | `demos/11_*.c`, `_dd_console.h`, `_mesh_demo.h` | `w3-demos` |

Layer 4 modules may import `app` (KIT's `imgui.open` calls `app.quit`).
`kits/kit.gpu` is not ported: it is a standalone glTF renderer with its own
`main` and build, not part of `kit.h`, and no service or demo uses it.

Why audio is in Wave 1: `render.open` logs `kit.backends()`, which includes
the OpenAL version, and KIT opens audio at startup (`kit.c:112`). Graphics
therefore imports `ffi/al.nim`. Likewise `render.save` uses `stbi_write_png`
from `ffi/stb.nim`, `texture.open` uses `image.open`, and `kit.backends()` uses
`TTF_Version` from `ffi/ttf.nim`: `w1-graphics` writes those three last, after
`w1-media` lands.

## Conventions

### Names and service access

- Callers write services the KIT way, qualified by module:
  `render.open(640, 480, 0.75, 0)`, `color.hex("#102")`,
  `keyboard.down(Escape)`. A service member is a plain exported proc in the
  service's module. Do not add tag objects or singleton constants: a constant
  named like its module is shadowed by the module.
- Qualify a name only where KIT itself qualifies it (its service structs:
  `render.open`, `mesh.vertex`, `debugdraw.box`), where the unqualified call
  is an "ambiguous call" because two imported modules export it, or where a
  line contrasts two modules on purpose (`ddcore.line` beside
  `debugdraw.line` in `tddcore`). Everything else is written unqualified,
  as `nim-style-guide` says: types, constants, helpers and procs that only
  one imported module exports.
- Member names follow KIT, converted to camelCase (`delta_x` → `deltaX`,
  `window_end` → `windowEnd`, `swipe_left` → `swipeLeft`).
- Since w11 the port departs from KIT's names where a KIT name is a C relic,
  repeats its module or type (`gizmoTranslate`), copies a stdlib facility,
  or hides what the proc does: the Nimony name wins. *API redesign (w11)*
  lists the changes; the manifest entries are rewritten to match.
- Library internals that other library modules need but programs must not
  call live in `src/kit/private/`, which `kit` does not export (Nimony has
  no package-private export).
- Renamed because the KIT name is taken in Nim: service `string` → module
  `strings`; service `assert` → module `asserts`; service `kit` lives in
  `kitapi.nim` and is reached as `kit.loop(…)` through the façade module
  `kit`; `thread.yield` → `thread.yieldCpu`; `language.import` →
  `language.load`; event
  field `type` → `kind`; `imgui.end`/`fx.end` → `imgui.finish`/`fx.finish`
  (`end` is a keyword; `begin` stays).
- Naming, number types and literals follow `docs/STYLE.md`.
- Closed sets of names are enums, not strings. KIT names keys, mouse
  buttons/axes and gamepad buttons/axes with `const char *vk` strings
  (`keyboard.down("escape")`) because its Lua binding expressions reuse them;
  that binding layer is not ported, so the port takes `Key`, `MouseInput`
  and `GamepadInput` (see the `input` manifest). They are `{.pure.}` enums
  with unprefixed PascalCase values (`docs/STYLE.md`), written unqualified:
  `keyboard.down(Escape)`, `mouse.held(Left)`, `gamepad.get(0, LX)`; Nimony
  picks `Key.Left` or `MouseInput.Left` from the parameter type, so qualify
  only where nothing gives the type (`let k = Key.Left`). A misspelt name is
  a compile error, not a key that never fires. Where a KIT caller passes a name SDL does
  not know (`"enter"`, `"Alt"`), the port writes the key KIT meant.
  User-chosen names (gesture names, translation keys) stay strings.
- Since w12: a parameter, field or result that holds one of a few named
  choices is a `{.pure.}` enum, whatever KIT uses (an `int`, a `char`, a
  string whose first letter counts, a sign bit); a yes/no is a `bool`, not
  `1`/`0`. An integer stays an integer only when it counts, sizes or
  indexes something. Where the value crosses into C, the enum's ordinals
  equal the C constants. *Enums and bools (w12)* lists the known sites.
- Several independent on/off choices packed into one integer (bit flags
  combined with `or`, tested with `and`) are a `set` of a `{.pure.}` enum,
  or of a range for numbered bits (`set[0..63]`). Where the set crosses into
  C, it is converted to the C flags at the call (`cast` when the enum's
  ordinals are the C bit positions).
- A C struct whose zero fields mean "use the default" (because C has no
  field defaults) becomes an object with field defaults, so callers name
  only what they change: `setStyle(Style(thickness: 3))`, not all four
  fields. Validation of bad values stays where it was.
- Options objects and named parameters are decided case by case, not by a
  parameter count: only where a real call reads badly (bare numbers whose
  meaning a reader can't see, same-typed parameters a caller can swap) and
  the change makes it read better. The lead decides each one with the
  reason written down. `os.log(msg, Error)` stays plain: an object would
  add a type name to every call for two options.
- Callers that also need `std/os` or `std/random` import them
  with `as` (`import std/os as stdos`).

### State and globals

KIT's services are main-thread singletons over global state, and the port
keeps that shape. A module that owns mutable service state puts
`{.feature: "assumeSync".}` at its top and keeps that state private (not
exported). That matches KIT, where services are called from the main
thread. Code that runs on another thread (thread bodies, timer callbacks,
SDL dialog callbacks) must not touch module state except where KIT does the
same; mark those spots with a comment. KIT's `THREAD` (thread-local) state
(`string.va`, the JSON/XML stacks, `archive.dir`) becomes `{.threadvar.}`; if
Nimony refuses it, use a plain global and record a gap.

KIT's `AUTORUN` blocks become module top-level statements, which run at
program start in import order (for example `elapsed` starts its clock and
`random` seeds itself at import).

### Values

- Text: parameters are `string`; results are `string` (KIT's `text`, with
  `NULL` returned as `""`, as `strvalid` does). Convert at the FFI edge with
  `toCString` or a literal's `.cstring`; never `cast[cstring](addr s[0])`.
- Booleans: KIT `int`/`bool` results that mean true/false become `bool`. KIT
  `int` parameters that mean "set if 0 or 1, otherwise only query" stay `int`
  with a query default (`window.show(on = -1)`).
- Counts and sizes are `int`; colours are `uint32` (KIT's RGBA as
  `r | g<<8 | b<<16 | a<<24`); KIT `float` → `float32`, `double` → `float64`.
- `float[3]` parameters become `array[3, float32]`.
- Literals: see `docs/STYLE.md` §3–4.
- Handles stay KIT's 1-based indices with 0 meaning none: `Texture`, `Font`,
  `Sample` and `Speaker` are `distinct uint32` declared in `types.nim` (with
  `==` and `$`). `close` takes `var` and sets the handle to 0, as KIT does.
- Raw SDL objects cross the API as `ptr` types from `ffi/`, nil-able as
  `nil ptr T` (`render.handle()`, `window.handle()`, `font.bake`).
- KIT's struct fields `render.handle`, `window.handle` and `fx.handle` become
  procs: `render.handle()`. KIT code that assigns the field (demos creating
  their own window, `&render.handle` passed to SDL) uses the setter
  `render.setHandle(r)` / `window.setHandle(w)`.

### Errors

Keep KIT's reporting exactly: the same return values on failure (`false`, `0`,
`""`, `nil`), the same `SDL_Log` lines, and `os.die` where KIT dies. Public
procs do not raise. `SDL_CHECK(x)` becomes `sdlCheck(ok: bool; expr: string)`
in `dialog.nim`: in debug builds a false `ok` shows the KIT "Fatal" prompt with
`expr`, `SDL_GetError()` and the trace; in release builds it does nothing (the
checked call still runs). Debug vs release: KIT's `NDEBUG` is
`defined(release) or defined(danger)`.

### Nimony behaviour, not C behaviour

The port behaves like Nimony code written from KIT's intent, not like C:

- KIT bugs are fixed: write what KIT meant. No `# KIT bug` reproductions.
  Where the fix is visible to someone comparing with KIT (a demo, a test),
  one plain comment says what KIT does differently.
- No C emulation: no `atoi`/`atof`/`strtol`-style prefix parsing (use
  `parseInt`/`parseFloat`; a malformed number is the failure value), no
  NUL-terminated handling of Nim strings, no truncation to C buffer sizes,
  no reproduced unsigned wraparound, macro double evaluation or
  modulo-wrapped indices.
  A fixed size that is a design choice stays: bounded per-frame storage
  such as `ddcore`'s inline 2D label text (`DdLabelMaxLen`) keeps a hot path
  free of allocations. What goes is truncation that only existed because C
  copied the data into a stack buffer.
- C undefined behaviour in KIT (out-of-bounds reads, freed memory, NULL
  dereferences) gets the nearest defined behaviour and a row in *C
  undefined behaviour* below.
- Differential tests against KIT's C (`tests/diff`, `tddcore`, `tddgizmo`)
  compare what both should agree on; a case where the port fixed a KIT bug
  is adapted or dropped from the comparison, with a comment.

### Command line

Library code never reads the command line. KIT's switches that services read
become parameters: `--main=N` → `app.run(hints, entry)`, `--sdf` →
`font.open(ptsize, files, sdf)`. Programs that take options declare them with
`std/smartcli`'s `cliapp` and pass the values on. KIT's `os.arg`, `os.argc`
and `os.argv` are not ported.

Programs follow `nimony-error-handling`: a demo reads its options in a
`main` proc that runs top to bottom (globals the entry points read get their
defaults where they are declared, and `main` overrides them), and reports a
bad option once with `quit(msg)`. No single-use helper procs. Whole values
are parsed with `strutils.parseInt`; the `parseutils` scanners are only for
numbers inside a larger text.

## FFI rules

- SDL only for what the Nimony stdlib cannot do. Where KIT calls SDL for
  something the stdlib provides (files and folders, environment, dynamic
  libraries, time, random numbers, threads, byte swaps, string helpers), the
  port calls the stdlib: `getCurrentDir`, `readFile`, `getEnv`, `std/dynlib`,
  `std/times`/`std/monotimes`, `std/random`, … A stdlib proc that raises is
  caught at the public proc and turned into KIT's failure value (`""`,
  `false`, `0`), since public procs do not raise. SDL stays where the stdlib
  lacks the feature (nanosecond delays, SDL's per-app folders, locales,
  title storage) or where SDL needs its own object back (`SDL_IOStream` for
  the gesture code, `SDL_malloc` memory SDL frees). A visible behaviour
  difference from KIT (another random sequence, coarser precision) is a Gaps
  row.
- C math is `std/math`, not FFI. Where KIT calls `SDL_sinf`, `SDL_cosf`,
  `SDL_sqrtf`, `SDL_PI_F`, `sinf`, `floorf` and the like, the port calls
  `sin`, `cos`, `sqrt`, `PI`, `floor` from `std/math` (float32 overloads
  where KIT uses the `f` form). If a differential test then differs from
  KIT's C by an ulp, that is a Gaps row (as for `ease`), not a reason to bind
  the C function.
- Raw bindings only in `src/kit/ffi/`. Bind with `importc` plus
  `header: "<SDL3/SDL.h>"` (or the library's header) and keep C names
  (`SDL_CreateWindow`), so the C compiler checks the signatures.
- Each C symbol is declared once in the whole tree. Before declaring one, grep
  `src/kit/ffi/`; if another owner declared it, import that module. If you
  need it and it is not there, declare it in your own `ffi` module.
- `ffi/sdl_core.nim` holds the shared SDL types (`SDL_Event` and its members,
  `SDL_Window`, `SDL_Renderer`, `SDL_Surface`, `SDL_Texture`, rects, pixel
  formats), init, errors, `SDL_free`, logging, hints, metadata, events, main
  callbacks and timing. It is frozen once accepted; additions go through the
  lead.
- Link flags sit next to the bindings that need them (`{.passL: "-lSDL3".}`
  in `sdl_core.nim`, `-lSDL3_ttf` in `ttf.nim`, `-lSDL3_net` in `net.nim`).
- Vendored single-header C (stb, koi, webp, MojoAL, dr_libs, stb_vorbis,
  SDL gesture) is compiled with `{.compile.}` from a small glue file in
  `src/kit/ffi/c/` that sets the implementation define and includes the header
  from the KIT tree. `ffi/vendor.nim` exports `kitDir`, the KIT root path; use
  it for paths and `-I` flags instead of repeating the literal.
- Read `nim-c-bindings`, `nim-c-wrappers` and `nimony-sso-strings` before
  writing FFI.

### Strings and C (w11)

The Nimony way, as `lib/std` does it (`envvars`, `os`, `dirs`, `syncio`):

1. Public procs take and return `string`, never `cstring`.
2. Bindings stay raw: C `const char *` is `cstring`; a string C returns is
   `nil cstring`.
3. Nim → C: shadow the parameter and pass `toCString`:
   `var file = file` then `TTF_OpenFont(toCString(file), size)`. No
   `fileBuf`/`fileC` copies under new names. String literals pass straight
   through (`SDL_IOFromFile(toCString(path), "wb")`).
4. C → Nim: `$p`. It copies, and a nil `p` gives `""`, so no
   `if err == nil` branches around `SDL_GetError()` or anything else.
   `borrowCStringUnsafe(p, len)` only where C hands back a pointer and a
   length without a NUL; it copies too (filed as nimony-bugs-llms#937).
5. Bytes that are not text (file contents, audio and pixel buffers) go
   through `readRawData` and `beginStore`/`endStore`, never `cstring`.
6. No printf from Nim: build the message with `&` and `$`. Variadic
   `SDL_Log("… %s … %d", …)` calls are C emulation. Where KIT calls
   `SDL_Log`, the port calls `sdlLog(msg)` from
   `src/kit/private/sdllog.nim`; where KIT calls `os_log`, the port calls
   `os.log`. They are not interchangeable: the first `os.log` call installs
   KIT's formatter as SDL's log output for the whole process (after that
   every SDL log line, `sdlLog`'s too, is printed in KIT's format), while
   `sdlLog` leaves SDL's log output alone, so library code never takes over
   an output function the program installed.

### Binding pattern (from the spike)

- Structs: `type SDL_Rect* {.bycopy, importc: "SDL_Rect", header: sdlHeader.} = object`
  with fields in C order and exact C types. Unions add `union`:
  `type SDL_Event* {.importc: "SDL_Event", header: sdlHeader, union.} = object`.
  Fields named like Nim keywords are escaped: `` ev.`type` ``, `` key.`mod` ``.
- C enums and typedefs: `importc` aliases of the integer type
  (`SDL_AppResult* {.importc: "SDL_AppResult", header: sdlHeader.} = uint32`);
  enum values are `const X* = 0x…'u32` (window flags `'u64`).
- NULL-able pointers are `nil ptr T`, `nil pointer`, `nil cstring`.
  `ptr nil ptr T` does not parse: declare an alias (`WindowPtr = nil ptr
  SDL_Window`) and take `ptr WindowPtr`. Out-buffers filled by C use
  `var x {.noinit.}: T`; `default(SDL_Event)` gives a zeroed union.
- Varargs C functions: `{.importc, header: sdlHeader, cdecl, varargs.}`.
  Never pass user text as a printf format: call `SDL_Log("%s", s)`.
- Callbacks: the proc type and the implementation are both `{.cdecl.}`.
  A `const char*` callback parameter cannot be `cstring` (Nimony emits
  `unsigned char*`, see the Gaps table): use `SDL_ConstCString` from
  `sdl_core` and `cast[cstring](p)` inside. A C `char**` is `SDL_Argv`
  (`ptr UncheckedArray[ptr cchar]`), not `cstringArray`.
- `SDL_main.h` declarations (`SDL_EnterAppMainCallbacks`) need
  `header: "<SDL3/SDL_main.h>"`. The process `argc`/`argv` for it come from
  the runtime globals `cmdCount`/`cmdLine` (see Gaps).
- `{.compile.}` paths resolve relative to the Nimony source file:
  `{.compile: "c/glue.c".}` from `src/kit/ffi/` finds `src/kit/ffi/c/glue.c`.
  Paths built from `kitDir` work. Extra C flags for one file use the call
  form `{.compile("c/glue.c", "-I" & kitDir & "/3rd").}`; the colon form with
  two arguments is rejected. `{.passC: "-I" & kitDir & "/3rd".}` works
  (it applies to every C file). stb-style code needs `{.passL: "-lm".}`.
- Include KIT's vendored headers with `-idirafter <kitDir>/3rd`, never
  `-I`: `3rd/` also holds an older SDL3 header copy, and the system SDL3 must
  win.
- C++ (Dear ImGui): `{.compile.}` accepts a `.cc` glue file and compiles it
  as C++. The lead checked that a one-line glue `#include
  "<kitDir>/3rd/hey_imgui.cc"` builds all of Dear ImGui 1.92.7, cimgui and the
  SDL3 backends, with `{.passL: "-lstdc++ -lm".}`; Nimony then calls the
  cimgui C API (`igCreateContext`, `ImGui_ImplSDL3_*`) directly. No prebuilt
  library or build script.

## Gaps and bug reports

Follow `nimony-porting`. No workarounds, fallbacks or hand-rolled replacements
for missing stdlib or compiler features, and no third-party Nim packages.
Write the natural code; if it does not compile, use the simplest form that
does. When the result is less accurate than KIT, mark it
`# GAP: <what is inaccurate>, because <what is missing or owner/repo#N>` and
add a row to **Gaps**. Draft suspected Nimony bugs with `nimony-bug-reporting`
under `docs/bugs/<short-name>.md`; do not file them (the lead files them in `planetis-m/nimony-bugs-llms`, never `nim-lang/nimony`, after the user approves). If a gap weakens
security, stop and report it.

## Build and tests

- Build and run one test:
  ```sh
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy \
    nimony c -r --nimcache:nimcache/<agent> -p:src tests/t<module>.nim
  ```
  Release: add `-d:release` and use `--nimcache:nimcache/<agent>-rel`.
  Executables land inside the nimcache.
  `nimony c -r` rewrites program arguments (`--key=value` arrives as
  `--key:value`); a test that needs arguments builds without `-r` and runs
  the executable from `nimcache/<agent>/c/<name>*/<name>` itself.
- Each module gets `tests/t<module>.nim` (several small modules may share one
  test file named after the group, e.g. `tests/tcolor.nim` for `color` and
  `palette`). Tests use `std/assertions` (`assert`; Nimony has no `doAssert`), print nothing
  on success except a final `ok` line, use temp directories under
  `nimcache/<agent>/tmp/` for files, and must pass in debug and release.
  Tests that need a real display, camera, audio device or gamepad check for it
  and print `skip: <reason>` instead of failing.
- Do not commit; the lead reviews and commits each piece.
- Report back: exported API, gaps (with Gaps rows), the exact test commands
  you ran and their output, and any file outside your ownership you think
  needs a change.

## API redesign (w11)

Each owner rewrites the manifest entries of its modules to match, updates
every caller (library, demos, tests, `tests/diff/probe.nim`), and adapts or
drops differential cases whose names changed, with a comment.

| Before | After |
|---|---|
| `elapsed.ns/us/ms/ss/mm/hh`, `sleep.ns/us/ms/ss` | module `clock`: `proc elapsed(): Duration` (since start, `std/times`), `proc seconds(): float64` (the same, for animation), `proc sleep(d: Duration)` (SDL's precise delay); modules `elapsed` and `sleep` deleted |
| `kit.timingDt/setTimingDt`, `timingFps/setTimingFps`, `timingFrequency/setTimingFrequency` | not public: plain variables `dt`, `fps`, `frequency` in `src/kit/private/timing.nim`, written by `kit.loop` and `render.vsync`; programs read `render.delta()`/`render.fps()` |
| `random.boolean/integer/floating/range` | `random.seed(n)`, `rand(max: int): int`, `rand(max: float64): float64`, `rand(x: Slice[float64]): float64`, `coin(): bool` |
| `endian.swap16/swap32/swap64/swapf` | overloaded `endian.swapBytes(x)` for `uint16`, `uint32`, `uint64`, `float32`; `big()`/`little()` stay (Nimony has no `cpuEndian`) |
| `thread.create/join/name/self`, `ThreadFn` | `std/rawthreads` (`RawThread`, `create`, `join`, `getThreadId`), re-exported by `kit/thread`; names and exit codes not ported, `yieldCpu` → `cpuRelax` |
| `thread.cores` | `std/cpuinfo` `countProcessors`; `thread.cores` deleted (`yieldCpu` stays: `yield` is a keyword) |
| `asserts` (`enabled`, `debug`, `release`, `breakpoint`) | deleted: `defined(release)`, `std/assertions` |
| `types.uint24`, `uint53` | deleted |
| `ui.clampf/clampi/floatabs` | deleted: `clamp`, `abs` |
| `os.die` | `dialog.fatal(msg) {.noreturn.}`: stderr, KIT's fatal dialog, `quit(1)`; library code calls it where KIT dies, programs use `quit(msg)` |
| `dialog.loadfile/savefile/folder` | `openFile`, `saveFile`, `openFolder` |
| `dialog.sdlCheck` | `src/kit/private/` |
| `strings.match/matchi`, `count`, `hash` | `match(s, pattern: string; ignoreCase = false)`; `count` deleted (`strutils.count`); `hash` → `fnv1a` (same values) |
| `kit` exports every `ffi/sdl_*` module | `kit` exports no bindings; a program that calls SDL imports `kit/sdl` (re-exports the SDL binding modules), one that calls cimgui imports `kit/ffi/cimgui` |
| `input` exports engine state (`pumpEvent`, `nextFrame`, `keyboardState`, `mouseState`, `gamepadState`, `gamepadHandler`, `inputFrameNumber`, `inputGestureState`, `stateDelta`, `fingerAt`, `fingerCount`, `gestureTouches`, `beginDollarRecord`, `keyboardAny`, `mouseAny`, `gamepadAny`, `gamepadIsConnected`) | moved to `src/kit/private/`; `input` exports the input enums only |
| `debugdraw` (24 one-line forwarders into `ddcore`) | deleted; programs call `dd`'s procs |
| `ddgizmo.gizmoTranslate`, `gizmoUpdateRotate2D`, `gizmoIsDragging`, … | prefix dropped: `translate`, `updateRotate2D`, `isDragging`, … (overloads pick by `GizmoDesc`) |

## Enums and bools (w12)

| Where | Before | After |
|---|---|---|
| `app` `Event.kind` | SDL event type as `uint32`, so programs need `kit/sdl` to see `SDL_EVENT_QUIT` | `EventKind` pure enum, ordinals = `SDL_EventType` (holey, like `Key`): `ev.kind == Quit` |
| `ddgizmo` `GizmoDesc.gizmoType`; `demo11_dd` `gizmoMode` | `int` (`0=translate … 4=scale`) | `GizmoKind` enum; the demo's mode an enum |
| `font.align`, `direction`, `hinting` | `(f; mode = ""): char`, first letter of `mode` picks | `Align`, `Direction`, `Hinting`; getter `align(f): Align` and setter `align(f; a: Align)` |
| `font.bake(quality03: int)` | `0..3` | a quality enum |
| `listener.model(distanceModel: string)` | substring search for `lin`/`inv`/`exp`/`clamp` | `DistanceModel` enum (`None`, `Inverse`, `InverseClamped`, `Linear`, `LinearClamped`, `Exponent`, `ExponentClamped`) |
| `imgui` theme `shape0123` | `0..3` | a shape enum |
| `dialog.prompt(head, body; buttons: int; labels)` | `buttons` is the count (= `labels.len`) and, negative, the severity; a leading `!` in a text adds the call stack; the icon is guessed from words in the title (`err`, `fail`, `warn`, `alert`, …) | `prompt(title, message: string; labels: openArray[string]; severity = Info; callstack = false): int`; `severity` alone picks the icon (`alert` passes `Warning`, `fatal` `Error`); an array, not `varargs`, because defaulted parameters follow |
| `ui` procs returning `if x: 1 else: 0`; `fx.enable(idx, on: int)` | `int` | `bool` (a proc returning which button stays `int`) |

## Sets and options (w13)

Options were decided case by case with the user; each row says why.

| Where | Before | After |
|---|---|---|
| `ui` window/panel flags | `const UiOpen = 1; UiMenus = 2; UiCenter = 4; UiTransparent = 8; UiFullscreen = 16`, `flags: int` / `var int`, tested with `and` | `UiFlag {.pure.} = enum Open, Menus, Center, Transparent, Fullscreen` (ordinals = bit positions); `window(label; flags: var set[UiFlag])`, `panel(label; flags: set[UiFlag])`; tests use `in`, updates `incl`/`excl` |
| `ui` filterbar location | private `filterbarLocation = 1`, never changed, tested with `and 1` / `and 2` | inlined: the bar is anchored top right |
| `ui.bitmask` | `(label; numbits; bits: pointer)` with `copyMem`; bit order reversed on big-endian | one generic `bitmask[T: SomeUnsignedInt](label; bits: var T): bool`, width from `T`; bits are bits, no byte order |
| `render.open` window flags | `flags: uint64` (SDL window flags) | `WindowFlag {.pure.}` enum with ordinals = SDL bit positions; `flags: set[WindowFlag] = {}`, converted with `cast[SDL_WindowFlags]` at the SDL call |
| `render.open` settings | `open(w, h: int; area: float32; flags: uint64)` with bare `0.75, 0` at calls | `area` stays required (KIT has no default) and is named at calls: `render.open(640, 480, area = 0.75)`; flags default `{}` |
| `ddcore` groups | `Context.groupMask: uint64`, `DdGroupAll = 0xFFFFFFFFFFFFFFFF'u64`, `and`/`or`/`shl` tests | `GroupId = range[0..63]`; `Context.groupMask: set[GroupId]`; `DdGroupAll = {GroupId(0)..GroupId(63)}`; `setGroupVisible` uses `incl`/`excl`, culling uses `in` |
| `font.bake` | `bake(f; quality; fg, bg; width; s)` with six positional args | `bake(f; s; quality = Blended; fg; bg; width = 0)`: the text second so it stays positional; named `fg`/`bg` because two colours side by side are easy to swap |
| `speaker.range` | `range(s; minDistance, maxDistance, rollOff)` required | OpenAL defaults (`1`, `high(float32)`, `1`) and named at calls: three floats in a row are easy to swap |
| `texture.copy` | `copy(pixels; w, h, n)` | `copy(pixels; width, height; channels = 4)`; width and height stay positional (conventional order), `channels` is named |
| `fx.uniform` | `uniform(idx, slot: int; v = nil)` | `uniform(idx; v = nil; slot = 0)`: the slot last, so the usual call is `fx.uniform(pass, addr values)` |

## Accessors and results (w14)

A value that is our own state is a public field or variable, with no getter
(see `private/timing.nim`, `Style`, `ui` window flags). State that lives in
SDL (window position, vsync, cursor) needs a proc to set it; there the
setter and the reader are two overloads of one name, never one proc with a
magic "just read" default. Raw pointers and handles stay where a program
drops down to C on purpose (`handle()`, `dll.load`).

| Where | Before | After |
|---|---|---|
| `window.position(x = -1, y = -1)`, `alpha(-1)`, `progress(-1)`, `aspect(-1, -1)`, `font.outline(f, -1)` | `-1` means "only read" | read overload (no arguments) and write overload |
| `window.maximize(sz = -1)` | float: `0` restore, `0.5` minimize, `1` maximize | `WindowState` enum (`Restored`, `Minimized`, `Maximized`); read and write overloads |
| `render.vsync(mode = -2)` | `-2` read, `-1` adaptive, `0` off, `1` on, `N` every Nth | read and write overloads; the mode an enum plus the `N` case as KIT allows it |
| `mouse.cursor(shape = -1)` | `int` shape, wrapped with `mod` | `Cursor` enum (SDL's system cursors), read and write overloads, no wraparound |
| `keyboard`/`mouse`/`gamepad`/`touch` `down`, `up`, `held`, `idle`, `tapped`, `repeat`, `any` | `float32` compared with `> 0` | `bool`; analog values (`gamepad.get` on sticks and triggers, mouse/touch deltas and positions, pressure) stay `float32` |
| `ui.windowEnd`, `panelEnd`, `trayEnd`, `menuEnd`, `collapseEnd` | always `true` | no result |
| `image.open(path; w, h, n: var int): nil pointer` | out-parameters | `open(path; channels = 0): Image` (width, height, channels, pixels); `close(img: var Image)` frees manually |
| `ddcore.getViewport(w, h: var int)` | out-parameters | returns `tuple[w, h: int]` |
| `webcam.close(camid: var int)` | writes `-1` into the caller's variable | takes the id by value |
| `fx.uniform(idx; v: nil ptr array[4, float32]; slot)` | pointer into the pass state, `nil` = read | `uniform(idx; slot = 0): array[4, float32]` and `setUniform(idx; v: array[4, float32]; slot = 0)` |
| `window.size(w = 0; h = 0)`, `font.size(f; size = 0)`, `font.spacing(f; spacing = 0.5)` | `0`/`0.5` means "only read" | read overload (no extra argument) and write overload |
| `keyboard.get`, `gamepad.connected`, `gesture.swipeUp/Down/Left/Right`, `gesture.tap`, `gesture.doubleTap` | `float32` 0/1 | `bool`; `gesture.recognized` stays the analog match score `float32` |
| `ui.notify`, `ui.enable`, `ui.hide` | always `true` | no result |
| `ui.separator`, `ui.percent`, `ui.link`, `ui.demo` | always `false` / `0` | no result |
| `imgui.open`, `imgui.close` | always `true` | no result |
| `app.event()` | getter over a private variable | public variable `app.event` |
| `ddcore.getCamera()`, `ddcore.getStats()` | getters over public `Context` fields | dropped; read `ctx.cam` / `ctx.stats` |
| `ddgizmo.updateTranslate/...` | `delta: var GizmoDelta` out-parameter | returns `GizmoDelta` |

## Vector math (w16)

`Vec2`, `Vec3` and `Vec4` (`ddcore`) carry `{.plugin: "std/deps/avoidtemps".}`
and real operators, so `a + b*s - c` reads as math and compiles to in-place
steps with no temporaries. The plugin's contract binds the type's author:
for every `op` in `+ - * /` and every `y` that `x op y` accepts, `x op y`
returns the type, `x op= y` exists, and `x op y` means
`(var t = x; t op= y; t)`. So each binary operator is written as
`result = a; result op= b`.

| Before | After |
|---|---|
| `dd3(x, y, z)` | `vec3(x, y, z)` |
| `add3(a, b)`, `sub3(a, b)` | `a + b`, `a - b`; `+=`, `-=` |
| `scale3(a, s)` | `a * s`, `s * a`; `*=`; `/` and `/=` by a scalar |
| (none) | unary `-a` |
| `dot3`, `cross3`, `len3`, `norm3` | `dot`, `cross`, `length`, `normalize` (names as in `std/vectors`; `normalize` keeps KIT's zero-length result) |
| `m4Mul(a, b)`, `m4MulVec4(m, v)` | `a * b`, `m * v` (`Mat4` has no plugin: `Mat4 * Vec4` returns a `Vec4`, which its contract forbids) |
| `m4Identity()`, `m4Lookat`, `m4Perspective` | `Mat4Identity` (const), `lookAt`, `perspective` |

Floating-point results stay bit-identical to KIT (`tddcore` compares with
KIT's C): rewrite each call as the same operations in the same order, never
reassociated. `scale3(a, 1 / l)` becomes `a * (1 / l)`, not `a / l`.
`std/vectors` itself is not used: it has no vector-by-scalar operators
(`v * 2.0` does not compile), its fields are private where KIT's are plain
`x, y, z`, and its operators only resolve when the caller also imports
`std/math`.

Implemented operator sets (w16):

- `Vec2`: plugin pragma only; no call site performs arithmetic on it.
- `Vec3`: `+`, `-` with `Vec3`; `*` with `float32` on either side; `/` by
  `float32`; unary `-`; in-place `+=`, `-=`, `*=`, `/=`.
- `Vec4`: `+`, `-` with `Vec4`; `*` with `float32` on either side; in-place
  `+=`, `-=`, `*=` (no `/` is used).
- `Float2` and `Float4` (`types`) have the same plugin and scalar/vector
  operators because `demos/sprite.nim` and `demos/demo01_triangle.nim` did
  component arithmetic on them by hand; `Float4` also has vector `/` and
  `/=` for `tileUv`. `Float3` and `Int2` have no hand component arithmetic
  anywhere and are unchanged.

## Paths (w18)

A file or folder location is a `std/paths` `Path`, never a `string`: in
parameters, results and object fields across the library. Joining is `/`,
never `&` with a separator, and folder results carry no trailing separator.
`std/appdirs`, `std/dirs` and `std/files` replace our own code where they
cover the same thing; SDL stays only for what the stdlib lacks (the user
folders desktop, documents, downloads, music, pictures, public share, saved
games, screenshots, templates, videos; SDL's pref path; title storage).
Where a stdlib proc still takes a string (`readFile`, `fileExists`,
`getFileSize`), pass `$p` at that call; that is a stdlib gap, not a reason
to keep strings in our API.

| Where | Before | After |
|---|---|---|
| `folder.*` | `string` with a trailing `/` | `Path` without one; `home` → `std/appdirs` `getHomeDir`; config, data, cache and temp folders from `std/appdirs` (re-exported or used directly, not wrapped) |
| `folder.working`, `install` | `getCurrentDir` + `normalizePathEnd` | `Path` |
| `file.read/write/exists/size(url: string)` | strings | `Path` |
| `image.open`, `texture.open`, `audio.open`, `window.icon`, `dll.load/unload`, `gesture.save/load`, `language.load`, `fx` shader paths | `string` | `Path` |
| `image.open` | `folder.install() & path` | `folder.install() / path` |
| `font.open(ptsize; files: string)` | one string of paths split on `,;|` tab newline (in-band list) | `files: openArray[Path]` |
| `archive.dir` | `seq[string]` | `seq[Path]` |
| `dialog` `FileSlot.path` | `string` | `Path` |
| `folder.home`, `folder.working` | wrappers around `getHomeDir` / `getCurrentDir` | deleted: `folder` re-exports `std/appdirs` (`getHomeDir`, `getConfigDir`, `getDataDir`, `getCacheDir`, `getTempDir`); callers use `std/paths.getCurrentDir` for the working directory |
| `fx.add` | `add(fragSpv: string; ...)` | `fx.addPass(fragSpv: Path)` and `addPass(fragSpv, vertSpv: Path)`: with `Path`, `add` is ambiguous with `std/paths.add(Path, Path)` at every call site |

## Vector follow-up (w19)

- Every vector operator and vector proc is `{.inline.}`: in `ddcore`,
  `vec3`, every `Vec3`/`Vec4` operator (`+= -= *= /=`, `+ -`, scalar and
  vector `*` or `/` where declared, unary `-`), `dot`, `cross`, `length`,
  `normalize`, `safeNormalize`, `Mat4 * Vec4` and `Mat4 * Mat4`
  (`Vec2` has no operators or vector procs); in `types`, every `Float2` and
  `Float4` operator, including `Float4`'s vector `/` and `/=`. The benchmark
  in `bench/` dropped 2–3x on chains, `normalize`, `lerp` and `mouse_ray`,
  and now ties `std/vectors` within noise on all nine kernels.
- `normalize(v)` is component-wise `v / length(v)` shaped as `a / length(a)`
  and makes no promise for a zero vector (as `std/vectors`); it no longer
  returns KIT's `(0, 1, 0)`. `safeNormalize(v, fallback: Vec3;
  threshold: float32): Vec3` returns `fallback` when `length(v) <
  threshold`, else `v / length(v)` (also `{.inline.}`).
- Every `normalize` call was reviewed. Caller-input and geometry calls that
  can see a zero or near-zero vector use
  `safeNormalize(v, vec3(0, 1, 0), 1e-8)` (KIT's old fallback), except the
  `ddgizmo` mouse ray, whose fallback is the already-normalized camera
  forward `fwd`. Converted: `ddcore` `lookAt` (forward and right), `depth`,
  `circle` normal, `cone`/`capsule` axes, `ray` direction, `label3d`
  forward/right, `prism` normal, `aabbCorners` edge, `camera`
  forward/right/up, `boid` direction, `diamond` up and right;
  `ddgizmo` mouse ray forward/right/ray, `worldToScreen` forward/right,
  `gizmoThickLine` perpendicular, `gizmoRotRing` right/camera forward/mid
  direction, `pickPlaneQuad` normal, translate and translate-2D camera
  forward/right, rotate `pick.rotAxis` right, rotate hover view normal,
  `rotate` draw view normal; `demo11_dd` View rotation axis.
- Kept plain `normalize`: geometry proved non-zero — `ddcore` `silhouette`
  and `silhouetteHalf` (non-parallel `wu`, unit `vd`), `cone`/`capsule`/
  `prism` ring bases (unit axis/normal and non-parallel `refVec`),
  `orientedRing` (caller `positionDir` checks `length(dir) > 1e-4`),
  `boid` `rt` (cross checked `< 0.001` or the vertical branch), `diamond`
  forward (normalized before `* size`); `ddgizmo` rotate-hover `right2`
  (unit `viewN2` and non-parallel `ref2`); `tests/tddgizmo` helpers (fixed
  non-zero camera and axes); `bench` kernels (deterministic non-zero
  inputs).
- `tests/tddcore` and `tests/tddgizmo` float comparisons use closeness
  (relative `1e-5`, absolute `1e-6` near zero) because `normalize` now
  divides instead of multiplying by the reciprocal; measured worst
  differences: `tddcore` max abs `9.54e-7`, max rel `7.91e-6`; `tddgizmo`
  deltas max abs `2.86e-6`, max rel `1.36e-4` at small values (covered by
  the `1e-6` absolute arm). Pixel comparisons were re-measured: zero
  differing bytes in both test suites, so they stay exact.

## Names and modules (w20)

A call reads without a module qualifier. `texture.open`, `font.open`,
`window.size()` and `keyboard.down(F11)` are C's `texture_open` with a dot.
After `import kit`, every public name is unambiguous by itself or by its
argument types; no program needs `module.proc` (the stdlib's own `quit`,
`log`, `sleep`, `rand` included: don't shadow a stdlib name with the same
argument types).

**1. Resources are values; loaders name what they make.**
`loadTexture(path): Texture`, `loadImage(path): Image`,
`loadFont(files, size): Font`, `loadSound(path): Sound` (was `Sample`),
`newSpeaker(): Speaker`, `captureWebcam(id): Texture`. Everything after
works on the type and overloads by it: `close(tex)`, `tex.width`,
`snd.duration`, `spk.play(snd)`. State with a receiver uses getter plus
`=` setter (`fnt.bold = true`, `spk.volume = 0.5`, `spk.looping = true`),
replacing w14's `bold(f, on): bool` overloads. Setters return nothing; a
setter that KIT chained (`speaker` returned the speaker) no longer does.

**1a. No chaining, no echo.** A setter returns nothing: not the object
(KIT's speaker chaining) and not the new or old value (KIT's
`window_title(s)` returning the title, `fullscreen(on)` returning the
state, `vsync(n)`, `cursor(shape)`, `fx.enable(i, on)`). This overrules the
w14 exception "keep the write overload's result where KIT returns it". A
caller that wants the value reads it with the getter. A setter that can
fail returns `bool` only if failure is something a caller can act on;
otherwise it logs as today.

**1b. Colors are `std/colors`' `Color`.** Every color in the library's
API (`clearBackground`, font `bake` fg/bg, `ui` color widgets, palette,
debug-draw `Rgba`, `mesh` vertex colors where packed) is `Color`
(`0xRRGGBBAA`). The stdlib's `rgb`/`rgba` (uint8), `parseColor` (raises; it
replaces KIT's `hex`, programs handle the error), CSS-name constants
(`colRed` …) and `r`/`g`/`b`/`a` are used directly; ours are deleted. Only
what the stdlib lacks stays in `color`: `hsv`/`hsva` and float `rgba`
returning `Color`, and the palette. Byte order changes only where a color
is handed to C as a packed integer (ImGui's `ImU32`, pixel buffers): convert
there, in one place per boundary.

**1c. One vector family.** `Vec2`, `Vec3`, `Vec4` (plain consecutive
`float32` fields, `avoidtemps` plugin, inline operators; w16/w19) move from
`ddcore` to `types` and are the only float vectors in the API. KIT's
`Float2`/`Float3`/`Float4` (C unions with `xy`/`rg`/`wh` aliases, a C
convenience) and the generic `float2(...)` constructors are deleted;
`vec2(x, y)` etc. take `float32`. Where:

| Where | Before | After |
|---|---|---|
| `audio`: `newSpeaker(position)`, speaker `position=`/`velocity=`/`direction=`, `setListenerPosition`/`Velocity`/`Orientation` | `array[3, float32]` | `Vec3` |
| `fx.uniform`/`setUniform` | `array[4, float32]` | `Vec4` |
| `ui.float2/3/4` and `ui.vec2/3/4` | two widget sets on `var array[N, float32]` | one set on `var Vec2/Vec3/Vec4` (pick the names; say why) |
| `ui.color3f`/`color4f` | float colour arrays | deleted if `color3`/`color4` on `Color` cover the use; else say why they stay |
| `display.workarea` | `Float4` | `Rect` |
| window position and size | `Float2` | `tuple[x, y: int]` / `tuple[w, h: int]` (pixels) |
| `mesh`, `sprite` demos, `Int2` users | `Float2`/`Float4` | `Vec2`/`Vec4`; `Int2` stays only if something needs integer pairs |

`Quat` and `Rect` stay. Mouse and touch positions become `Vec2` in the
input card.

**2. The window is global, named like raylib.** KIT has one window, so
there is no `Window` value. Names are full verb phrases:
`openWindow(w, h; area; flags)`, `windowTitle()`/`setWindowTitle(s)`,
`isFullscreen()`/`setFullscreen(on)`, `windowSize()`/`setWindowSize(w, h)`,
`windowPosition`, `setWindowIcon(path)`, `clearBackground(color)`,
`present()`, `saveScreenshot(path)`, `vsync()`/`setVsync(mode)`, `fps()`,
the remaining window and render state likewise (`setWindowOpacity`,
`setWindowProgress`, `setWindowAspect`, `windowState`/`setWindowState`,
`setAlwaysOnTop`, `setDecorated`, `setResizable`, `setMouseConfined`,
`flashWindow`). The raw handles: `windowHandle()`, `rendererHandle()`.
App: `runApp(entry, name): int` (was `app.main` + `app.run`),
`stopApp(code)` (was `app.quit`, which collided with `system.quit`),
`reloadApp()`, the `event` variable.

**3. Things you query are data.** `displays(): seq[Display]` (fields
`name, width, height, bpp, hz, scale, dpi, workarea`), `battery(): Battery`
(`percent, seconds, charging` or KIT's equivalents), `userLocale(): Locale`
(`language, country`). Clipboard: `clipboardText()`, `setClipboardText(s)`,
`hasClipboardText()`.

**4. Input is one module; the enum type picks the device.** Keys:
`pressed(k)`, `released(k)`, `held(k)`, `tapped(k)`, `repeated(k, frames)`
and `anyKeyPressed()` (one consistent verb set for every device; map KIT's
`down/up/held/idle/tapped/repeat` onto it and state the mapping). Mouse:
`MouseButton` enum for the same verbs, `mousePosition(): Float2`,
`mouseDelta(): Float2`, `mouseWheel()`, `mouseCursor()`/`setMouseCursor`.
Gamepads: `gamepad(i): Gamepad` value; `pad.connected`, `pad.pressed(b)`,
…, `pad.axis(GamepadAxis.LeftX)`, `pad.rumble(lo, hi, ms)`,
`pad.rumbleTriggers(l, r, ms)`. Touch: `touches(): seq[Touch]` (fields `id`,
`position`, `delta` (`Vec2`), `pressure`, plus the verbs on a `Touch`), `pinchDelta()`,
`rotationDelta()`. Gestures: `swipedUp()` …, `tappedWith(fingers)`,
`doubleTappedWith(fingers)`, `recordGesture(name)`, `gestureScore(name)`,
`saveGestures(path)`, `loadGestures(path)`. Device rumble: `rumble(amount,
ms)`.

**5. Fewer modules, split by C library.** A module's imports decide what a
program links, so a merge never crosses a library line: `font` (SDL3_ttf),
`audio` (MojoAL/OpenAL), `imgui`/`ui` (cimgui), `fx` (SDL GPU), the image
decoders and core SDL stay in separate modules. Merge only what the table
lists; don't go further.

| New module | From | Notes |
|---|---|---|
| `app` | `app`, `window`, `render`, `timer` | rule 2; `after(seconds, fn)`, `every(seconds, fn)` |
| `input` | `keyboard`, `mouse`, `gamepad`, `touch`, `gesture`, `rumble` | rule 4 |
| `audio` | `audio`, `speaker`, `listener` | listener as `setListener…` procs or a `listener` value; pick one and say why |
| `image` | `image`, `texture`, `webcam` | rule 1 |
| `font` | `font` | rule 1 |
| `color` | `color`, `palette` | rule 1b; palette `paletteColor(i)`/`setPaletteColor(i, c)` |
| `platform` | `display`, `battery`, `user`, `locale`, `clipboard`, `os` | rule 3; `os.name` → `platformName()`, `memory` → `systemMemory()`, `browse` → `openUrl`, `log` keeps its name (it doesn't clash with `math.log`'s types) |
| `files` | `folder`, `archive`, `dialog`'s file pickers | `folder.desktop()` → `desktopDir()` etc. (std/appdirs style); `archive.dir` → `titleFiles(filter)`; pickers `openFileDialog(slot)` … |
| `dialog` | `dialog` (prompt, alert, fatal) | `alert` must not clash with `ui.alert` |
| `ease`, `fx`, `ui`, `imgui`, `dd`, `thread`, `types`, `sdl` | stay | rename only clashes and qualifier-dependent names |

Deleted, stdlib instead: `file` (`std/syncio`, `std/files`), `random`
(`std/random`: `rand`, `randomize`, `coin` → `rand(1) == 1` or the
stdlib's equivalent), `clock` (`std/monotimes`, `std/times`; `sleep` →
`std/os.sleep`, or keep `SDL_DelayPrecise` behind one well-named proc only
if precision is the point), `endian` (`std/endians`/`std/bitops` if they
cover it; otherwise fold into the one module that uses it), `dll`
(`std/dynlib`). `strings` and `trace` move to `src/kit/private/` (archive
filter, log stack traces) unless a program-facing use remains.

**7. No C handles, units or flag structs (w20d).**

- *Handles are types.* `addPass` returns a `Pass` (`distinct int`), with
  `pass.enabled` / `pass.enabled = on` and `pass.uniform(slot = 0)` /
  `pass.setUniform(v, slot = 0)` (or `pass.uniform = v` for slot 0); the
  `enable(idx)` echo and every `discard fx.enable(…)` go. Webcams:
  `webcams(): seq[Webcam]`, `cam.capture(): Texture`, `cam.close()`;
  `webcamCount`/`captureWebcam`/`closeWebcam` go. The palette index is an
  `int`. Failure reporting stays as it is (no `Result`).
- *Durations are `std/times.Duration`.* `rumble`, `rumbleTriggers`, the
  device `rumble`, `once` and `every` take a `Duration`. `types` adds
  `func milliseconds*(n: int): Duration` and `func seconds*(n: int): Duration`
  so calls read `pad.rumble(0.5, 0.5, milliseconds(200))`,
  `every(milliseconds(3), onTick)`.
- *`Event` is an object variant.* `kind: EventKind` with `Init`, `Tick`,
  `Step`, `Sdl`, `Quit`; `frame` is common; `Tick` and `Step` carry
  `dt: float32`; `Sdl` carries `sdl: SDL_Event` by value. The bools
  `init`/`quit`, `tick > 0`, `step > 0` and `emit: nil ptr SDL_Event` go.
  Callbacks are `case ev.kind`. KIT's SDL-type `EventKind` mirror is
  deleted (programs compare `ev.sdl.type` with SDL's constants).

**6. The check.** Every demo is written without module qualifiers and
compiles with only `import kit` (plus `kit/sdl` where it calls SDL
directly). A name that needs a qualifier to resolve is a naming bug.

### w20a-media old → new

One row per public name of the media modules and the color boundaries this
card changed. `types` constants are gone; `Sound` replaces `Sample`.

| Old | New |
|---|---|
| `types.Black` | deleted; std/colors CSS names (`colBlack`, …) or `rgb`/`rgba` |
| `types.Gray1` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Gray2` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.White` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Navy` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Purple` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Teal` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Brown` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Blue` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Red` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Green` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Orange` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Cyan` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Pink` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Aqua` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Yellow` | deleted; std/colors CSS names or `rgb`/`rgba` |
| `types.Sample` | `types.Sound` |
| `color.hex` | deleted; std/colors `parseColor` (raises ValueError) |
| `color.hsv` | `hsv` (returns `Color`) |
| `color.hsva` | `hsva` (returns `Color`) |
| `color.rgb` (float) | deleted; std/colors `rgb(uint8)` or float `rgba(r, g, b, 255)` |
| `color.rgba` (float) | `rgba` (float32 params, returns `Color`) |
| `color.r` | std/colors `r(Color): uint8` |
| `color.g` | std/colors `g(Color): uint8` |
| `color.b` | std/colors `b(Color): uint8` |
| `color.a` | std/colors `a(Color): uint8` |
| `palette.set` | `setPaletteColor(index, c)` |
| `palette.get` | `paletteColor(index)` |
| `image.open` | `loadImage` |
| `image.close` | `close` |
| `Image` | `Image` (in module `image`) |
| `texture.open` | `loadTexture` |
| `texture.copy` | `createTexture` |
| `texture.handle` | `handle` |
| `texture.width` | `width` (`tex.width`) |
| `texture.height` | `height` (`tex.height`) |
| `texture.close` | `close` |
| `Texture` | `Texture` (unchanged; in `types`) |
| `webcam.count` | `webcamCount` |
| `webcam.capture` | `captureWebcam` |
| `webcam.close` | `closeWebcam` |
| `Font` | `Font` (unchanged; in `types`) |
| `Align` | `Align` (in module `font`) |
| `Direction` | `Direction` (in module `font`) |
| `Hinting` | `Hinting` (in module `font`) |
| `Quality` | `Quality` (in module `font`) |
| `font.open` | `loadFont(files, size; sdf = false)` |
| `font.size(f)` | `size(f)` / `f.size` |
| `font.size(f, size)` | `size=(f, size)` / `f.size = size` |
| `font.bold(f)` | `bold(f)` / `f.bold` |
| `font.bold(f, on)` | `bold=(f, on)` / `f.bold = on` |
| `font.italic(f)` | `italic(f)` / `f.italic` |
| `font.italic(f, on)` | `italic=(f, on)` / `f.italic = on` |
| `font.strike(f)` | `strike(f)` / `f.strike` |
| `font.strike(f, on)` | `strike=(f, on)` / `f.strike = on` |
| `font.underline(f)` | `underline(f)` / `f.underline` |
| `font.underline(f, on)` | `underline=(f, on)` / `f.underline = on` |
| `font.outline(f)` | `outline(f)` / `f.outline` |
| `font.outline(f, outline)` | `outline=(f, outline)` / `f.outline = outline` |
| `font.spacing(f)` | `spacing(f)` / `f.spacing` |
| `font.spacing(f, spacing)` | `spacing=(f, spacing)` / `f.spacing = spacing` |
| `font.align(f)` | `align(f)` / `f.align` |
| `font.align(f, a)` | `align=(f, a)` / `f.align = a` |
| `font.direction(f)` | `direction(f)` / `f.direction` |
| `font.direction(f, a)` | `direction=(f, a)` / `f.direction = a` |
| `font.hinting(f)` | `hinting(f)` / `f.hinting` |
| `font.hinting(f, a)` | `hinting=(f, a)` / `f.hinting = a` |
| `font.bake` | `bake` (fg/bg are `Color`) |
| `font.handle` | `handle(f)` / `f.handle` |
| `font.close` | `close` |
| `audio.open` | `loadSound` |
| `audio.duration` | `duration(s)` / `snd.duration` |
| `audio.close` | `close` |
| `speaker.open(position)` | `newSpeaker(position)` |
| `speaker.open()` | `newSpeaker()` |
| `speaker.range` | `setRange(s, minDistance = 1, maxDistance = high(float32), rollOff = 1)` |
| `speaker.relative` | `relative=(s, bool)` / `spk.relative = bool` |
| `speaker.position` | `position=(s, p)` / `spk.position = p` |
| `speaker.velocity` | `velocity=(s, v)` / `spk.velocity = v` |
| `speaker.direction` | `direction=(s, d)` / `spk.direction = d` |
| `speaker.loop` | `looping=(s, on)` / `spk.looping = on` |
| `speaker.volume` | `volume=(s, v)` / `spk.volume = v` |
| `speaker.pitch` | `pitch=(s, p)` / `spk.pitch = p` |
| `speaker.play` | `play(s, sound)` / `spk.play(snd)` |
| `speaker.pause` | `pause(s)` / `spk.pause()` |
| `speaker.resume` | `resume(s)` / `spk.resume()` |
| `speaker.stop` | `stop(s)` / `spk.stop()` |
| `speaker.playing` | `playing(s): bool` / `spk.playing` |
| `speaker.stopped` | `stopped(s): bool` / `spk.stopped` |
| `speaker.paused` | `paused(s): bool` / `spk.paused` |
| `speaker.close` | `close` |
| `Speaker` | `Speaker` (unchanged; in `types`) |
| `DistanceModel` | `DistanceModel` (in module `audio`) |
| `listener.volume` | `setListenerVolume` |
| `listener.position` | `setListenerPosition` |
| `listener.velocity` | `setListenerVelocity` |
| `listener.orientation` | `setListenerOrientation` |
| `listener.doppler` | `setListenerDoppler` |
| `listener.model` | `setListenerModel` |
| `render.clear(color: uint32)` | `clear(color: Color)` (w20d renames to `clearBackground`) |
| `ddcore.Rgba` | deleted; use std/colors `Color` |
| `ddcore.rgb` / `ddcore.rgba` | deleted; use std/colors `rgb`/`rgba` |
| `ddcore.Dd*` constants | same names, type `Color` |
| `ddcore.color` / `pushColor` / `grid` colors | `Color` |
| `ui.color3` / `ui.color4` | take `var Color` |
| `font.bake` fg/bg | `Color` |

### w20v-vectors old → new

One row per public name the one-vector-family card changed.

| Old | New |
|---|---|
| `types.Float2`, `Float3`, `Float4` | deleted; `Vec2`, `Vec3`, `Vec4` |
| `types.Float2/3/4` `r`/`g`/`b`/`a`/`w`/`h`/`d` aliases | deleted |
| `types.float2`, `float3`, `float4` | deleted; `vec2`, `vec3`, `vec4` take `float32` |
| `types.Int2`, `types.int2` | deleted; no integer-pair user |
| `ddcore.Vec2`, `Vec3`, `Vec4` | moved to `types` (re-exported by `ddcore`/`dd`) |
| `ddcore.vec3` | moved to `types`; `vec2` and `vec4` constructors added |
| `Vec2`/`Vec3`/`Vec4` operators | moved to `types`; `Float2`/`Float4` operator sets folded into `Vec2`/`Vec4` |
| `audio.newSpeaker(position)` | `newSpeaker(position: Vec3)` |
| `speaker.position=`, `velocity=`, `direction=` | take `Vec3` |
| `setListenerPosition`, `setListenerVelocity`, `setListenerOrientation` | take `Vec3` (`Orientation` two `Vec3`) |
| `fx.uniform`, `fx.setUniform` | return/take `Vec4` |
| `ui.float2`, `ui.float3`, `ui.float4` | deleted; use `ui.vec2`, `ui.vec3`, `ui.vec4` |
| `ui.vec2`, `ui.vec3`, `ui.vec4` | take `var Vec2`, `Vec3`, `Vec4` |
| `ui.color3f`, `ui.color4f` | deleted; `ui.color3`/`color4` on `Color` cover them |
| `display.workarea` | returns `Rect` instead of `Float4` |
| `window.position()` | returns `tuple[x, y: int]`; `window.position(x, y)` returns nothing |
| `window.size()` | returns `tuple[w, h: int]`; `window.size(w, h)` returns nothing |
| `render.size()` | returns `tuple[w, h: int]` instead of `Float2` |
| `demos/mesh`, `demos/sprite`, `demo01_triangle`, `demo04_webcam`, `demo10_sprite` | `Vec2`/`Vec4` and `vec2`/`vec4` |

### w20b-input old → new

`keyboard`, `mouse`, `gamepad`, `rumble`, `touch` and `gesture` are merged
into `input`; their files are deleted. KIT's `down`/`up`/`held`/`tapped`/
`repeat` verbs map to `pressed`/`released`/`held`/`tapped`/`repeated` on
every device; `idle` is kept as the expression `not held and not released`
(no proc). `get` maps to `held` on buttons and to the analog accessors
(`mousePosition`, `mouseDelta`, `mouseWheel`, `pad.axis`) elsewhere. The
`any` queries are device-named (`anyKeyPressed`, `anyMousePressed`,
`pad.anyPressed`).

| Old | New |
|---|---|
| module `keyboard` | merged into `input` |
| module `mouse` | merged into `input` |
| module `gamepad` | merged into `input` |
| module `rumble` | merged into `input` |
| module `touch` | merged into `input` |
| module `gesture` | merged into `input` |
| `input.Key` | `Key` (unchanged) |
| `mouse.Cursor` | `Cursor` (unchanged, in `input`) |
| `input.MouseInput` | `MouseButton` (`Left`, `Middle`, `Right`, `X1`, `X2`); `X`/`Y` → `mousePosition()`/`mouseDelta()` (`Vec2`), `Wheel` → `mouseWheel()` |
| `input.GamepadInput` | `GamepadButton` (`South` … `Right`) and `GamepadAxis` (`LeftX`, `LeftY`, `RightX`, `RightY`, `LeftTrigger`, `RightTrigger`); old `LX`/`LY`/`RX`/`RY`/`L2`/`R2` become the axis names |
| `keyboard.get` | `held(k)` |
| `keyboard.up` | `released(k)` |
| `keyboard.down` | `pressed(k)` |
| `keyboard.idle` | deleted; `not held(k) and not released(k)` |
| `keyboard.held` | `held(k)` |
| `keyboard.tapped` | `tapped(k)` |
| `keyboard.repeat` | `repeated(k, frames)` |
| `keyboard.any` | `anyKeyPressed()` |
| `mouse.get` | buttons: `held(m)`; X/Y: `mousePosition(): Vec2`; Wheel: `mouseWheel()` |
| `mouse.delta` | X/Y: `mouseDelta(): Vec2`; Wheel: `mouseWheel()`; buttons dropped (use `pressed`/`released`) |
| `mouse.up` | `released(m)` |
| `mouse.down` | `pressed(m)` |
| `mouse.idle` | deleted; `not held(m) and not released(m)` |
| `mouse.held` | `held(m)` |
| `mouse.tapped` | `tapped(m)` |
| `mouse.repeat` | `repeated(m, frames)` |
| `mouse.any` | `anyMousePressed()` |
| `mouse.cursor()` | `mouseCursor()` |
| `mouse.cursor(shape)` | `setMouseCursor(shape)` (returns nothing) |
| `gamepad.connected` | `gamepad(i).connected()` |
| `gamepad.get` | buttons: `gamepad(i).held(b)`; axes: `gamepad(i).axis(GamepadAxis)` |
| `gamepad.delta` | axes: `gamepad(i).axisDelta(GamepadAxis)`; buttons dropped (use `pressed`/`released`) |
| `gamepad.up` | `gamepad(i).released(b)` |
| `gamepad.down` | `gamepad(i).pressed(b)` |
| `gamepad.idle` | deleted; `not held(b) and not released(b)` on the `Gamepad` |
| `gamepad.held` | `gamepad(i).held(b)` |
| `gamepad.tapped` | `gamepad(i).tapped(b)` |
| `gamepad.repeat` | `gamepad(i).repeated(b, frames)` |
| `gamepad.any` | `gamepad(i).anyPressed()` |
| `rumble.device` | `rumble(amount, ms)` |
| `rumble.motors` | `gamepad(i).rumble(lo, hi, ms)` |
| `rumble.triggers` | `gamepad(i).rumbleTriggers(l, r, ms)` |
| `touch.count` | `touches().len` |
| `touch.x` | `Touch.x` (from `touches()`) |
| `touch.y` | `Touch.y` (from `touches()`) |
| `touch.pressure` | `Touch.pressure` (from `touches()`) |
| `touch.deltaX` | `Touch.dx` (from `touches()`) |
| `touch.deltaY` | `Touch.dy` (from `touches()`) |
| `touch.down` | `pressed(t: Touch)` |
| `touch.up` | `released(t: Touch)` |
| `touch.held` | `held(t: Touch)` |
| `touch.tapped` | `tapped(t: Touch)` |
| `touch.any` | `touches().len > 0` |
| `touch.swipeX` | `Touch.dx` (from `touches()`) |
| `touch.swipeY` | `Touch.dy` (from `touches()`) |
| `touch.pinch` | `pinchDelta()` |
| `touch.rotate` | `rotationDelta()` |
| `gesture.record` | `recordGesture(name)` |
| `gesture.save` | `saveGestures(file)` |
| `gesture.load` | `loadGestures(file)` |
| `gesture.recognized` | `gestureScore(name)` |
| `gesture.swipeUp` | `swipedUp()` |
| `gesture.swipeDown` | `swipedDown()` |
| `gesture.swipeLeft` | `swipedLeft()` |
| `gesture.swipeRight` | `swipedRight()` |
| `gesture.tap` | `tappedWith(fingers)` |
| `gesture.doubleTap` | `doubleTappedWith(fingers)` |

### w20c-platform old → new

`platform` absorbs `display`, `battery`, `user`, `locale`, `clipboard` and
`os`; `files` absorbs `folder`, `archive` and `dialog`'s file pickers;
`dialog` keeps `prompt`, `showAlert` and `fatal`. `file`, `random`, `clock`,
`endian` and `dll` are deleted in favour of the stdlib; `strings` and `trace`
move to `src/kit/private/` and leave the façade. `displays()` returns the
primary display at index 0; `Battery` keeps KIT's field names (`time`,
`power`, `inuse`); `locale.date`/`locale.time` become `localeDate`/
`localeTime`; `dialog.alert` becomes `showAlert` to avoid `ui.alert`;
`folder.storage` becomes `storageDir` to avoid `platform.storage`.

| Old | New |
|---|---|
| module `display` | merged into `platform` |
| module `battery` | merged into `platform` |
| module `user` | merged into `platform` |
| module `locale` | merged into `platform` |
| module `clipboard` | merged into `platform` |
| module `os` | merged into `platform` |
| module `folder` | merged into `files` |
| module `archive` | merged into `files` |
| module `dialog` | stays `dialog`; file pickers move to `files` |
| module `file` | deleted; use `std/syncio` and `std/os` |
| module `random` | deleted; use `std/random` (`coin` → `rand(1) == 1`) |
| module `clock` | deleted; use `std/monotimes`, `std/times`, `std/os.sleep` |
| module `endian` | deleted; use `std/bitops.byteSwap` and `defined(bigEndian)` |
| module `dll` | deleted; use `std/dynlib` |
| module `strings` | deleted: `titleFiles` uses SDL's storage glob; `fnv1a` had no caller |
| module `trace` | moved to `src/kit/private/trace.nim` (not exported) |
| `display.count()` | `displays().len` |
| `display.name(monitor)` | `displays()[monitor].name` |
| `display.width(monitor)` | `displays()[monitor].width` |
| `display.height(monitor)` | `displays()[monitor].height` |
| `display.bpp(monitor)` | `displays()[monitor].bpp` |
| `display.hz(monitor)` | `displays()[monitor].hz` |
| `display.scale(monitor)` | `displays()[monitor].scale` |
| `display.dpi(monitor)` | `displays()[monitor].dpi` |
| `display.workarea(monitor)` | `displays()[monitor].workarea` |
| `battery.time()` | `battery().time` |
| `battery.power()` | `battery().power` |
| `battery.inuse()` | `battery().inuse` |
| `user.language()` | `userLocale().language` |
| `user.country()` | `userLocale().country` |
| `locale.date()` | `localeDate()` |
| `locale.time()` | `localeTime()` |
| `clipboard.set(contents)` | `setClipboardText(contents)` |
| `clipboard.get()` | `clipboardText()` |
| `clipboard.empty()` | `not hasClipboardText()` (the new name is positive) |
| `os.memory()` | `systemMemory()` |
| `os.storage()` | `storage()` (in `platform`) |
| `os.name()` | `platformName()` |
| `os.browse(url)` | `openUrl(url)` |
| `os.beep()` | `beep()` (in `platform`) |
| `os.LogLevel` | `LogLevel` (in `platform`) |
| `os.log` | `log` (unchanged, in `platform`) |
| `folder.getHomeDir` | `getHomeDir` (re-exported by `files`) |
| `folder.getConfigDir` | `getConfigDir` (re-exported by `files`) |
| `folder.getDataDir` | `getDataDir` (re-exported by `files`) |
| `folder.getCacheDir` | `getCacheDir` (re-exported by `files`) |
| `folder.getTempDir` | `getTempDir` (re-exported by `files`) |
| `folder.working` | unchanged; `std/paths.getCurrentDir` |
| `folder.desktop()` | `desktopDir()` |
| `folder.documents()` | `documentsDir()` |
| `folder.downloads()` | `downloadsDir()` |
| `folder.music()` | `musicDir()` |
| `folder.pictures()` | `picturesDir()` |
| `folder.shared()` | `sharedDir()` |
| `folder.savedgames()` | `savedGamesDir()` |
| `folder.screenshots()` | `screenshotsDir()` |
| `folder.templates()` | `templatesDir()` |
| `folder.videos()` | `videosDir()` |
| `folder.install()` | `installDir()` |
| `folder.storage(company, appname)` | `storageDir(company, appname)` |
| `archive.dir(filter)` | `titleFiles(filter)` |
| `dialog.Severity` | `Severity` (unchanged, in `dialog`) |
| `dialog.FileSlot` | `FileSlot` (in `files`) |
| `dialog.prompt` | `prompt` (unchanged, in `dialog`) |
| `dialog.alert(msg)` | `showAlert(msg)` |
| `dialog.fatal(msg)` | `fatal(msg)` (unchanged, in `dialog`) |
| `dialog.openFile(slot)` | `openFileDialog(slot)` (in `files`) |
| `dialog.saveFile(slot)` | `saveFileDialog(slot)` (in `files`) |
| `dialog.openFolder(slot)` | `openFolderDialog(slot)` (in `files`) |
| `file.read(url)` | deleted; `std/syncio.readFile($url)` (raises; catch `ErrorCode` for `""`) |
| `file.write(url, data)` | deleted; `std/syncio.writeFile` / `tryWriteFile` |
| `file.exists(url)` | deleted; `std/os.fileExists($url)` |
| `file.size(url)` | deleted; `std/os.getFileSize($url)` |
| `random.seed(n)` | deleted; `std/random.randomize(n)` |
| `random.rand(max: int)` | deleted; `std/random.rand(max)` |
| `random.rand(max: float64)` | deleted; `std/random.rand(max)` |
| `random.rand(x: Slice[float64])` | deleted; `std/random.rand(x)` |
| `random.coin()` | deleted; `rand(1) == 1` |
| `clock.elapsed()` | deleted; `getMonoTime() - start` (`std/monotimes`) |
| `clock.seconds()` | deleted; `float64(inNanoseconds(getMonoTime() - start)) / 1e9` |
| `clock.sleep(d)` | deleted; `std/os.sleep(ms)` |
| `endian.big()` | deleted; `when defined(bigEndian): true else: false` |
| `endian.little()` | deleted; `when defined(bigEndian): false else: true` |
| `endian.swapBytes(x)` | deleted; `std/bitops.byteSwap` (`cast` for `float32`) |
| `dll.load(file, name)` | deleted; `std/dynlib.loadLib($file)` and `symAddr` |
| `dll.unload(file)` | deleted; `std/dynlib.unloadLib` |
| `strings.match(s, pattern, ignoreCase)` | deleted; `titleFiles(filter)` passes the glob to SDL (case-insensitive; `*` stays within one path part, KIT's `**name` is `*/name`) |
| `strings.fnv1a(s)` | deleted (no caller; `std/hashes` for a string hash) |
| `trace.trace(depth)` | `trace(depth)` in `kit/private/trace` (not exported) |

## API manifest (Waves 1–3)

Exact Nim signatures. Implement them as written; report a signature you think
is wrong instead of changing it. `*` export marks are omitted for brevity.

### `types` (`kit.h` 26–90)

```nim
const KiB = 1024; MiB = 1024*KiB; GiB = 1024*MiB
# KIT's colour constants are deleted (w20): use std/colors CSS names or rgb/rgba.
type
  Vec2 {.plugin: "std/deps/avoidtemps".} = object  x, y: float32
  Vec3 {.plugin: "std/deps/avoidtemps".} = object  x, y, z: float32
  Vec4 {.plugin: "std/deps/avoidtemps".} = object  x, y, z, w: float32
  Rect = object  x, y, w, h: float32
  Quat = object  x, y, z, w: float32
  Uint24 = uint32;  Uint53 = uint64
  Texture = distinct uint32;  Font = distinct uint32
  Sound = distinct uint32;    Speaker = distinct uint32
const Uint24Max: Uint24; Uint53Max: Uint53
proc vec2(x, y: float32): Vec2;  proc vec3(x, y, z: float32): Vec3
proc vec4(x, y, z, w: float32): Vec4
proc rect[TX: SomeNumber; TY: SomeNumber; TW: SomeNumber; TH: SomeNumber](
    x: TX; y: TY; w: TW; h: TH): Rect
proc quat[TX: SomeNumber; TY: SomeNumber; TZ: SomeNumber; TW: SomeNumber](
    x: TX; y: TY; z: TZ; w: TW): Quat
# Vector arithmetic (avoidtemps; in-place first, binary as result = a;
# result op= b; all operators and constructors are {.inline.} (w19)):
# Vec2 and Vec3: += -= *= /=, + - * / with scalar (both sides for `*`), unary -
# Vec4: the same, plus vector `/` and `/=`
proc `+=`(a: var Vec2; b: Vec2);  proc `-=`(a: var Vec2; b: Vec2)
proc `*=`(a: var Vec2; s: float32);  proc `/=`(a: var Vec2; s: float32)
proc `+`(a, b: Vec2): Vec2;  proc `-`(a, b: Vec2): Vec2
proc `-`(a: Vec2): Vec2
proc `*`(a: Vec2; s: float32): Vec2;  proc `*`(s: float32; a: Vec2): Vec2
proc `/`(a: Vec2; s: float32): Vec2
# Vec3 has the same operator set (with Vec3 and float32), and Vec4 the same
# plus vector `/` and `/=`
proc `/=`(a: var Vec4; b: Vec4);  proc `/`(a, b: Vec4): Vec4
```

### Layer 1 services (`w1-runtime`)

```nim
# asserts: deleted (use std/assertions; KIT's enabled is defined(release))
# color (w20: merged with palette; re-exports std/colors: Color, rgb/rgba
# (uint8), parseColor, CSS names and r/g/b/a are used directly)
proc hsv(h, s, v: float32): Color;  proc hsva(h, s, v, a: float32): Color
proc rgba(r, g, b, a: float32): Color
proc setPaletteColor(index: uint32; c: Color);  proc paletteColor(index: uint32): Color
# endian, clock, random and file are deleted in w20 (use std/bitops,
# std/monotimes + std/times, std/random and std/syncio + std/os).
# strings and trace moved to src/kit/private/ and are not exported.
# thread  (std/rawthreads; cores: std/cpuinfo countProcessors;
#          yield: std/atomics cpuRelax)
export RawThread, create, join, getThreadId   # from std/rawthreads
proc primary(): bool                          # SDL_IsMainThread
# KIT's thread names and int exit codes are not ported: results go
# through the thread's arg pointer.
# timer  (fn runs on SDL's timer thread, as in KIT)
proc once(intervalSs: float64; fn: proc () {.nimcall.})
proc every(intervalSs: float64; fn: proc () {.nimcall.})
# dialog (w20: file pickers moved to files; alert renamed showAlert for ui.alert)
type Severity {.pure.} = enum          # ordinals = SDL_MessageBoxFlags
  Error = 0x10, Warning = 0x20, Info = 0x40
proc prompt(title, message: string; labels: openArray[string];
    severity = Info; callstack = false): int
proc showAlert(msg: string);  proc fatal(msg: string) {.noreturn.}
```

### Layer 2 services

```nim
# platform (w20: merged display, battery, user, locale, clipboard and os;
# displays() returns the primary display first; KIT's arg/argc/argv are not
# ported: see *Command line*; user.name is not ported)
type
  Display = object
    name: string
    width, height, bpp: int
    hz, scale, dpi: float32
    workarea: Rect
  Battery = object
    time, power: int                    # remaining seconds, 0..100%
    inuse: bool                         # discharging/on battery, as KIT
  Locale = object
    language, country: string
proc displays(): seq[Display]
proc battery(): Battery
proc userLocale(): Locale
proc clipboardText(): string;  proc setClipboardText(s: string)
proc hasClipboardText(): bool
proc systemMemory(): int;  proc storage(): int;  proc platformName(): string
proc openUrl(url: string);  proc beep()
proc localeDate(): string;  proc localeTime(): string
type LogLevel {.pure.} = enum Trace = 1, Verbose, Debug, Info, Warn, Error, Critical  # = SDL_LogPriority
proc log(level: LogLevel; args: varargs[string, `$`])   # std/logging's shape; KIT's \1..\7 colour bytes are the level
proc logWithStack(level: LogLevel; args: varargs[string, `$`])  # KIT's '!' prefix
template verbose/debug/info/warn/error/critical(args: varargs[string, `$`])
# files (w20: merged folder, archive and dialog file pickers; re-exports
# std/appdirs: getHomeDir, getConfigDir, getDataDir, getCacheDir, getTempDir;
# working is std/paths getCurrentDir)
type FileSlot = ref object
  path: Path                            # empty when cancelled, as KIT
  done: bool                            # set when the callback has fired
proc desktopDir(): Path;  proc documentsDir(): Path
proc downloadsDir(): Path;  proc musicDir(): Path;  proc picturesDir(): Path
proc sharedDir(): Path;  proc savedGamesDir(): Path;  proc screenshotsDir(): Path
proc templatesDir(): Path;  proc videosDir(): Path
proc installDir(): Path;  proc storageDir(company, appname: string): Path
proc titleFiles(filter = "*"): seq[Path]
proc openFileDialog(slot: FileSlot);  proc saveFileDialog(slot: FileSlot)
proc openFolderDialog(slot: FileSlot)

# language
proc load(file: Path): bool;  proc translate(key: string): string
# ease
type Ease {.pure.} = enum
  Zero, One, Linear, OutSine, OutQuad, OutCubic, OutQuart, OutQuint,
  OutExpo, OutCirc, OutBack, OutElastic, OutBounce,
  InSine, InQuad, InCubic, InQuart, InQuint,
  InExpo, InCirc, InBack, InElastic, InBounce,
  InOutSine, InOutQuad, InOutCubic, InOutQuart, InOutQuint,
  InOutExpo, InOutCirc, InOutBack, InOutElastic, InOutBounce, InOutPerlin
proc ping(t01: float32; fn: Ease): float32;  proc pong(t01: float32; fn: Ease): float32
proc pingpong(t01: float32; fn1, fn2: Ease): float32
proc pongping(t01: float32; fn1, fn2: Ease): float32

# audio (w1-audio, merged speaker and listener in w20); opens OpenAL at import
# (kit.c:112) and dies on failure
proc loadSound(file: Path): Sound;  proc duration(s: Sound): int;  proc close(s: var Sound)
# speaker  (resources are values; state uses `=` setters that return nothing)
proc newSpeaker(position: Vec3): Speaker;  proc newSpeaker(): Speaker
proc setRange(s: Speaker; minDistance: float32 = 1;
    maxDistance: float32 = high(float32); rollOff: float32 = 1)
proc `relative=`(s: Speaker; relativePos: bool)
proc `position=`(s: Speaker; p: Vec3)
proc `velocity=`(s: Speaker; v: Vec3)
proc `direction=`(s: Speaker; d: Vec3)
proc `looping=`(s: Speaker; on: bool);  proc `volume=`(s: Speaker; v: float32)
proc `pitch=`(s: Speaker; p: float32)
proc play(s: Speaker; sound: Sound);  proc pause(s: Speaker);  proc resume(s: Speaker)
proc stop(s: Speaker)
proc playing(s: Speaker): bool;  proc stopped(s: Speaker): bool;  proc paused(s: Speaker): bool
proc close(s: var Speaker)
# listener  (global engine listener; setListener* procs)
type DistanceModel {.pure.} = enum    # ordinals = OpenAL AL_* distance models
  None = 0, Inverse = 0xD001, InverseClamped = 0xD002,
  Linear = 0xD003, LinearClamped = 0xD004,
  Exponent = 0xD005, ExponentClamped = 0xD006
proc setListenerVolume(v: float32);  proc setListenerPosition(p: Vec3)
proc setListenerVelocity(v: Vec3)
proc setListenerOrientation(normDir, normUp: Vec3)
proc setListenerDoppler(factor, speedOfSound: float32)
proc setListenerModel(distanceModel: DistanceModel)
```

### Layer 3 services

```nim
# window
type WindowState {.pure.} = enum Restored, Minimized, Maximized
proc icon(pngfile: Path): Path
proc title(): string;  proc title(s: string): string
proc show(): bool;  proc show(on: bool): bool
proc ontop(): bool;  proc ontop(on: bool): bool
proc flash(): bool;  proc flash(on: bool): bool
proc confined(): bool;  proc confined(on: bool): bool
proc decorated(): bool;  proc decorated(on: bool): bool
proc resizable(): bool;  proc resizable(on: bool): bool
proc fullscreen(): bool;  proc fullscreen(on: bool): bool
proc alpha(): float32;  proc alpha(percent: float32): float32
proc progress(): float32;  proc progress(percent: float32): float32
proc aspect(): float32;  proc aspect(minRatio, maxRatio: float32)
proc position(): tuple[x, y: int];  proc position(x, y: int)
proc size(): tuple[w, h: int];  proc size(w, h: int)
proc maximize(): WindowState;  proc maximize(state: WindowState)
proc handle(): nil ptr SDL_Window;  proc setHandle(w: nil ptr SDL_Window)
# render
type VsyncMode {.pure.} = enum Adaptive = -1, Off = 0, On = 1  # ordinals = SDL values
type WindowFlag {.pure.} = enum   # ordinals = SDL_WINDOW_* bit positions
  Fullscreen = 0, OpenGl = 1, Occluded = 2, Hidden = 3, Borderless = 4,
  Resizable = 5, Minimized = 6, Maximized = 7, MouseGrabbed = 8,
  InputFocus = 9, MouseFocus = 10, External = 11, Modal = 12,
  HighPixelDensity = 13, MouseCapture = 14, MouseRelativeMode = 15,
  AlwaysOnTop = 16, Utility = 17, Tooltip = 18, PopupMenu = 19,
  KeyboardGrabbed = 20, FillDocument = 21, Vulkan = 28, Metal = 29,
  Transparent = 30, NotFocusable = 31
proc open(w, h: int; area: float32; flags: set[WindowFlag] = {}): bool   # callers name area: render.open(640, 480, area = 0.75)
proc clear(color: Color)
proc vsync(): int;  proc vsync(mode: VsyncMode): int   # returns SDL's current interval
proc vsync(n: int): int   # every Nth frame through the limiter, as KIT allows
proc fps(): int;  proc delta(): float32;  proc size(): tuple[w, h: int]
proc save(filePng: Path): bool;  proc present()
proc handle(): nil ptr SDL_Renderer;  proc setHandle(r: nil ptr SDL_Renderer)
# image (w1-media, merged image, texture and webcam in w20; texture.pitch is
# declared but never assigned in KIT: not ported)
type Image = object
  width, height, channels: int
  pixels: nil pointer
proc loadImage(path: Path; channels = 0): Image   # channels = 0 decodes the file count
proc close(img: var Image)                        # frees pixels, sets pixels to nil
proc loadTexture(path: Path): Texture
proc createTexture(pixels: nil pointer; width, height: int;
    channels: int = 4): Texture
proc handle(t: Texture): nil pointer
proc width(t: Texture): int;  proc height(t: Texture): int
proc close(t: var Texture)
proc webcamCount(): int
proc captureWebcam(camid: int): Texture
proc closeWebcam(camid: int)
# font
type Align {.pure.} = enum Left = 0, Center = 1, Right = 2
type Direction {.pure.} = enum Invalid = 0, Ltr = 4, Rtl = 5, Ttb = 6, Btt = 7
type Hinting {.pure.} = enum
  Invalid = -1, Normal = 0, Light = 1, Mono = 2, None = 3, LightSubpixel = 4
type Quality {.pure.} = enum Solid, Shaded, Blended, Lcd
proc loadFont(files: openArray[Path]; size: float32; sdf = false): Font   # sdf: KIT's --sdf switch
proc size(f: Font): float32;  proc `size=`(f: Font; size: float32)
proc bold(f: Font): bool;  proc `bold=`(f: Font; on: bool)
proc italic(f: Font): bool;  proc `italic=`(f: Font; on: bool)
proc strike(f: Font): bool;  proc `strike=`(f: Font; on: bool)
proc underline(f: Font): bool;  proc `underline=`(f: Font; on: bool)
proc outline(f: Font): int;  proc `outline=`(f: Font; outline: int)
proc spacing(f: Font): int;  proc `spacing=`(f: Font; spacing: float32)    # sets only integral values, as KIT
proc align(f: Font): Align;  proc `align=`(f: Font; a: Align)
proc direction(f: Font): Direction;  proc `direction=`(f: Font; a: Direction)
proc hinting(f: Font): Hinting;  proc `hinting=`(f: Font; a: Hinting)
proc bake(f: Font; s: string; quality = Quality.Blended;
    fg: Color = colWhite; bg: Color = colBlack; width = 0): nil ptr SDL_Surface
proc handle(f: Font): ptr TTF_Font;  proc close(f: var Font)
# kitapi, reached as kit.<x> through the façade  (kit.post is never assigned in KIT: not ported)
proc version(): string;  proc backends(): string;  proc loop(pumps: bool): bool
# kit façade and kit/sdl (w11): `import kit` exports every service module and
# `dd`'s procs unqualified, no raw bindings. Programs that call SDL, SDL3_ttf
# or SDL3_net import `kit/sdl` (re-exports sdl_core, sdl_runtime, sdl_system,
# sdl_video, sdl_input, sdl_gesture, sdl_gpu, ttf, net); one that calls cimgui
# imports `kit/ffi/cimgui`.

# input (w1-input; merged keyboard, mouse, gamepad, rumble, touch and gesture
# in w20). The engine state (pumpEvent, nextFrame, state tables, gesture
# state) lives in `src/kit/private/inputstate.nim`
type
  Key {.pure.} = enum          # ordinal == SDL_Scancode; one value per SDL_SCANCODE_*
                               # except UNKNOWN, RESERVED and COUNT, named after the C
                               # suffix in PascalCase: A, Digit1 (top-row `1`), Return,
                               # Escape, Space, F11, LeftCtrl, RightAlt, LeftBracket,
                               # CapsLock, Kp1, KpEnter
  MouseButton {.pure.} = enum  # ordinal == slot in the mouse state table
    Left = 0, Middle = 1, Right = 2, X1 = 3, X2 = 4
  GamepadButton {.pure.} = enum # ordinal == SDL_GamepadButton
    South = 0, East, West, North, Back, Guide, Start,
    L3, R3, L1, R1, Up, Down, Left, Right
  GamepadAxis {.pure.} = enum   # ordinal == SDL_GamepadAxis
    LeftX = 0, LeftY, RightX, RightY, LeftTrigger, RightTrigger
  Gamepad = object
    id: int
  Touch = object
    id: int
    position, delta: Vec2
    pressure: float32
  Cursor {.pure.} = enum   # ordinals = SDL_SystemCursor; Hidden = -1 hides the cursor
    Hidden = -1, Default = 0, Text = 1, Wait = 2, Crosshair = 3, Progress = 4,
    NwseResize = 5, NeswResize = 6, EwResize = 7, NsResize = 8, Move = 9,
    NotAllowed = 10, Pointer = 11, NwResize = 12, NResize = 13, NeResize = 14,
    EResize = 15, SeResize = 16, SResize = 17, SwResize = 18, WResize = 19
# keyboard: KIT down/up/held/idle/tapped/repeat -> pressed/released/held/(not
# held and not released)/tapped/repeated; every query is yes/no
proc pressed(k: Key): bool;  proc released(k: Key): bool
proc held(k: Key): bool;  proc tapped(k: Key): bool
proc repeated(k: Key; frames: int): bool;  proc anyKeyPressed(): bool
# mouse: buttons use the same verbs; position, delta and wheel stay analog
proc pressed(m: MouseButton): bool;  proc released(m: MouseButton): bool
proc held(m: MouseButton): bool;  proc tapped(m: MouseButton): bool
proc repeated(m: MouseButton; frames: int): bool
proc anyMousePressed(): bool
proc mousePosition(): Vec2;  proc mouseDelta(): Vec2
proc mouseWheel(): float32
proc mouseCursor(): Cursor;  proc setMouseCursor(shape: Cursor)   # setter returns nothing
# gamepad: methods on the value returned by gamepad(i); axis and axisDelta
# stay float32 (sticks and triggers are analog)
proc gamepad(i: int): Gamepad
proc connected(pad: Gamepad): bool
proc pressed(pad: Gamepad; b: GamepadButton): bool
proc released(pad: Gamepad; b: GamepadButton): bool
proc held(pad: Gamepad; b: GamepadButton): bool
proc tapped(pad: Gamepad; b: GamepadButton): bool
proc repeated(pad: Gamepad; b: GamepadButton; frames: int): bool
proc anyPressed(pad: Gamepad): bool
proc axis(pad: Gamepad; a: GamepadAxis): float32
proc axisDelta(pad: Gamepad; a: GamepadAxis): float32
proc rumble(pad: Gamepad; lo, hi: float32; ms: int): bool
proc rumbleTriggers(pad: Gamepad; l, r: float32; ms: int): bool
# device rumble
proc rumble(amount: float32; ms: int): bool
# touch: one Touch per live finger (active or released this frame); position,
# pressure and deltas stay float32
proc touches(): seq[Touch]
proc pressed(t: Touch): bool;  proc released(t: Touch): bool
proc held(t: Touch): bool;  proc tapped(t: Touch): bool
proc pinchDelta(): float32;  proc rotationDelta(): float32
# gesture: gestureScore stays the analog 0..1 match score
proc recordGesture(name: string): bool
proc saveGestures(file: Path): bool;  proc loadGestures(file: Path): bool
proc gestureScore(name: string): float32
proc swipedUp(): bool;  proc swipedDown(): bool
proc swipedLeft(): bool;  proc swipedRight(): bool
proc tappedWith(fingers: int): bool;  proc doubleTappedWith(fingers: int): bool
```

### Layer 4: `app` (`kit.c` 13–66, 1048–1089)

```nim
type
  EventKind {.pure.} = enum   # ordinal == SDL_EventType; one value per unique
                              # SDL_EVENT_* in PascalCase (First = 0, Quit = 0x100, ...)
  Event = object
    frame: uint64
    init, quit: bool          # true on the init / quit event
    step: float32             # fixed-rate update: the fixed delta, else 0
    tick: float32             # variable-rate update: the delta, else 0
    emit: nil ptr SDL_Event   # the SDL event being dispatched, else nil
    kind: EventKind           # emit's type (KIT field `type`)
  EntryPoint = proc (ev: Event) {.nimcall.}
proc main(fn: EntryPoint; name: string)   # register; KIT sorts by file name, then by registration order
proc run(hints = ""; entry = -1): int     # KIT's AUTORUN + SDL main callbacks; returns the exit code.
                                          # entry: which registered entry point runs (KIT's --main),
                                          # an index after the sort; negative counts from the end, so
                                          # the default -1 is the last one, as KIT. Out of range: SDL_Log
                                          # and return 1. No entry points registered: return 0.
var event*: Event               # KIT's app.event field
proc quit(rc: int);  proc reload()
```

A program is:

```nim
import std/syncio
import kit
proc demo(ev: Event) =
  if ev.init: discard render.open(640, 480, 0.75, 0)
  if ev.tick > 0: render.clear(0xFF4D2DD3'u32); render.present()
  if ev.kind == Quit: app.quit(0)
app.main(demo, "01_empty.c")
syncio.quit app.run()
```

KIT's `if(ev.tick)` and `if(ev.step)` test floats: write `ev.tick > 0`.
`quit` alone is ambiguous between `app.quit` and `syncio.quit`, so qualify
it. A demo with its own globals puts `{.feature: "assumeSync".}` at the top,
as the service modules do.

### Layer 4: `imgui`, `ui`, `fx` (Wave 2)

```nim
# imgui (w2-ui): kit.c 369–472. open() runs KIT's theme (igThemeKit) and
# fonts (igLoadFonts), ported from kit.theme.h / kit.fonts.h.
# The theme's internal shape choice is the private Shape enum: Sharp, Rounded,
# Pill, Diamond (ordinals 0..3 as in KIT's shape0123).
proc open()
proc event(ev: ptr SDL_Event): nil ptr SDL_Event   # nil when imgui consumed it
proc begin()                                       # also igNotifyUpdate, as KIT
proc finish()                                      # KIT imgui.end
proc close()

# ui (w2-ui): only the members KIT assigns (kit.c 914–920, kit.ui2.h)
type
  UiFlag {.pure.} = enum
    Open, Menus, Center, Transparent, Fullscreen   # UI2_* flags; ordinals = bit positions
  AlertState {.pure.} = enum Closed = 0, Pending = 1, Open = 2
proc window(label: string; flags: var set[UiFlag]): bool
proc panel(label: string; flags: set[UiFlag]): bool
proc button(label: string): bool
proc buttons(labels: varargs[string]): int         # KIT buttons(num, ...)
proc boolean(label: string; b: var bool): bool
proc windowEnd()
proc alert(message: string; open: var AlertState): AlertState
proc bitmask[T: SomeUnsignedInt](label: string; bits: var T): bool   # width from T
proc vec2(label: string; value: var Vec2): bool
proc vec3(label: string; value: var Vec3): bool
proc vec4(label: string; value: var Vec4): bool
proc color3(label: string; color: var Color): bool
proc color4(label: string; color: var Color): bool
# all other ui2_* result flags are bool too; buttons, toolbar, radio, dialog,
# bitmask still return the chosen index (1..N or 0); notify, enable, hide,
# separator, percent, link, demo and the *End calls return nothing
# ui.clampf/clampi/floatabs deleted in w11 (use std/math clamp/abs)
# ui.float2/float3/float4 and ui.color3f/color4f deleted in w20 (use vec2/3/4
# and color3/color4)

# fx (w2-fx): kits/kit.fx/kit.fx.h.
proc open(): bool                                  # after render.open()
proc addPass(fragSpv: Path): int;  proc addPass(fragSpv, vertSpv: Path): int  # add collides with std/paths.add
proc enable(idx: int): bool
proc enable(idx: int; on: bool): bool
proc uniform(idx: int; slot = 0): Vec4   # copy, zeros if invalid
proc setUniform(idx: int; v: Vec4; slot = 0)
proc begin(): nil ptr SDL_GPUTexture
proc finish()                                      # KIT fx.end
proc close()
proc handle(): nil ptr SDL_GPUDevice               # KIT field fx.handle
```

KIT's `kit.ui2.h` functions are public C API that programs call directly
(`06_ui.c` calls `ui2_tick()` and `ui2_demo(1)`). They are ported into
`ui` too, `ui2_` dropped: `ui2_tick()` → `ui.tick()`, `ui2_demo(1)` →
`ui.demo(true)`, `ui2_label(…)` → `ui.label(…)`, with the same parameter
rules as the five struct members (`T*` written → `var T`). Yes/no results
are `bool`: `window`, `panel`, the widget "changed"/shown results, `enabled`, `hidden`, `hovered`, `active`,
`tray`, `menu`, `caseItem`. `notify`, `enable`, `hide`, `separator`,
`percent`, `link`, `demo` and the `*End` calls return nothing.
`list` returns `bool` while its `selected` is an index; `buttons`, `toolbar`,
`radio`, `dialog` and `bitmask` return the chosen index. Where a `ui2_*` name equals a struct member
it is the same proc.

`ui` keeps KIT's call-site shape: `if ui.window("PostFX", open): …;
ui.windowEnd()`. Raw Dear ImGui calls in the demos (`igBegin`,
`igButton`, `igSliderFloat`, …) go through `ffi/cimgui`, exported by the
façade like the SDL bindings.

### Layer 4: `dd` (Wave 3)

KIT exposes all of `dd3d.h` to programs (`kit.h` → `kits/kit.h` →
`kit.dd/kit.h`), and the demos call `dd_*` directly. The port keeps that as
module `dd`: `dd_gizmoTranslate(&g)` → `translate(g)`, `dd_vec3` → `Vec3`,
`DD_CYAN` → `ddCyan`, `dd3(…)` → `vec3(…)`, all unqualified. `dd.nim` is
`import ddcore, ddgizmo; export ddcore, ddgizmo`; `kit.nim` re-exports `dd`,
so programs get the procs from `import kit` with no extra `import kit/dd`
(unqualified calls work through the façade); nobody imports
`ddcore`/`ddgizmo` from outside except `ddgizmo` importing `ddcore` (the
module tests import them directly).

Mapping rules for `dd3d.h` (both owners):

- Procs drop the `dd_` prefix, camelCase as in C (`dd_setGroupVisible` →
  `setGroupVisible`, `dd_lineTimed` → `lineTimed`).
- Gizmo procs drop the `gizmo` prefix; overloads pick by `GizmoDesc`:
  `translate(g: GizmoDesc)`, `rotate(g: GizmoDesc)`, `scale(g: GizmoDesc)`,
  `isDragging(): bool`, and
  `updateTranslate(g: var GizmoDesc; inp: GizmoInput): GizmoDelta`
  (also `updateTranslate2D`, `updateRotate`, `updateRotate2D`,
  `updateScale`).
- Math types and helpers (w16/w19; vectors moved to `types` in w20): `Vec2`,
  `Vec3`, `Vec4` carry `{.plugin: "std/deps/avoidtemps".}`, and
  `vec2`/`vec3`/`vec4` plus their operators are exported from `types`
  (re-exported by `ddcore`/`dd`); `dd3` → `vec3`,
  `dot3`/`cross3`/`len3`/`norm3` → `dot`/`cross`/`length`/`normalize`
  plus `safeNormalize(v, fallback: Vec3; threshold: float32): Vec3`,
  `add3`/`sub3`/`scale3` → `+`/`-`/`*` (in-place `+= -= *= /=`, unary `-`),
  `m4Mul`/`m4MulVec4` → `*`, `m4Identity` → `Mat4Identity` (const),
  `m4Lookat`/`m4Perspective` → `lookAt`/`perspective`. Every vector
  operator and `vec3`/`dot`/`cross`/`length`/`normalize`/`safeNormalize`/
  both `Mat4 *` overloads are `{.inline.}` (w19). `normalize(v)` is
  component-wise `v / length(v)` and returns NaN/Inf on zero (no KIT
  fallback); `safeNormalize` returns `fallback` when `length(v) <
  threshold`. `ddcore`, `ddgizmo` and `demo11_dd` call `safeNormalize(…,
  vec3(0, 1, 0), 1e-8)` wherever caller input or geometry can be zero
  (camera forward/right, parallel crosses, coincident points, zero
  axes/normals/size; the `ddgizmo` mouse ray falls back to `fwd`);
  provably non-zero geometry and fixed test cameras keep `normalize`.
- Types drop `dd_` and `_t`, PascalCase: `dd_vec3` → `Vec3`, `dd_mat4` →
  `Mat4`, `dd_rgba` → `Color` (std/colors, 0xRRGGBBAA), `dd_camera_t` →
  `Camera`, `dd_style`, `dd_depthFade`, `dd_stats`, `dd_context`,
  `dd_gizmoDesc`, `dd_gizmoInput`, `dd_gizmoDelta` → `Style`, `DepthFade`,
  `Stats`, `Context`, `GizmoDesc`, `GizmoInput`, `GizmoDelta`. Fields as in
  C, camelCase (`fov_y` → `fovY`); `Line.noCull` is `bool`. The gizmo update
  kind is `GizmoKind` (`{.pure.}` enum `Translate, Translate2D, Rotate,
  Rotate2D, Scale`), used by the pick state and the demo mode.
- Constants: `DD_RED` → `DdRed`, other `DD_*` → `Dd` + PascalCase rest, all
  `Color`; `DD_RGB(r,g,b)` is std/colors `rgb(r, g, b: uint8)`.
- Pointer parameters: `const T*` input → `T` (by value) or `var T` when the
  callee writes; `T*` written by the callee → `var T`; nullable → `nil ptr
  T`. `dd_createContext` returns `nil ptr Context` (KIT returns NULL on
  failure). `dd_getCamera`/`dd_getStats` are dropped: the public
  `Context.cam` and `Context.stats` fields are read through `ctx`;
  `dd_getViewport(w, h)` → `getViewport(): tuple[w, h: int]`.
- Group visibility: `GroupId* = range[0..63]`, `Context.groupMask` and
  `DdGroupAll` are `set[GroupId]`; `setGroupVisible` uses `incl`/`excl` and
  culling uses `in`.
- printf-style `dd_label`, `dd_label3d`, `dd_text`, `dd_print`, `dd_log`
  and their `Timed` forms take a finished `string` instead of `fmt, ...`
  (callers format with `&`/`$`); C UB around formats is not reproduced.

KIT's `debugdraw` service was deleted in w11: its 24 members were one-line
forwarders into `ddcore`, so programs call those procs directly
(`aabb(mn, mx)`, …, `triangle(a, b, c)`).

### Unimplemented in KIT (declared, never assigned)

Not ported; listed so nobody adds them: `kit.post`, `user.name`,
`texture.pitch`. The unassigned `ui` struct members exist in the port only
as the `ui2_*` functions of the same name (see *Layer 4: imgui, ui, fx*).

## Acceptance matrix

Maintained by QA in `tests/acceptance.md`: one row per service member and per
demo, with the test that covers it and its debug/release state.

## Progress

| Wave | Piece | Owner | State |
|---|---|---|---|
| 0 | brief, contracts | lead | done |
| 0 | FFI spike: `ffi/sdl_core`, `ffi/vendor` | `w0-spike` | done |
| 1A | runtime layer 1 | `w1-runtime` | done |
| 1A | input | `w1-input` | done |
| 1A | data | `w1-data` | done |
| 1A | QA harness, KIT reference build | `w1-qa` | done; probe: 657/659 match, 2 known (glibc strsep) |
| 1B | platform | `w1-platform` | done |
| 1B | graphics | `w1-graphics` | done |
| 1B | image and font | `w1-media` | done |
| 1B | audio | `w1-audio` | done |
| 1C | `app`, façade | `w1-runtime`, lead | done |
| 1C | Wave 1 demos | `w1-demos` | done (dummy drivers only) |
| 2A | `imgui`, `ui`, `ffi/cimgui` | `w2-ui` | done (checked on the real display too) |
| 2A | `fx`, `ffi/sdl_gpu` | `w2-fx` | done (real GPU chain checked on Wayland + Vulkan) |
| 2B | Wave 2 demos | `w2-demos` | done (all ran 5 s on the real display) |
| 3A | `ddcore`, `debugdraw` | `w3-dd` | done (pixels, stats, math identical to KIT C) |
| 3A | `ddgizmo` | `w3-gizmo` | done (deltas, hot axis, pixels identical to KIT C) |
| 3B | `dd` re-export, Wave 3 demos | lead, `w3-demos` | done (both ran 5 s on the real display) |

## Gaps

Inaccuracies caused by stdlib, compiler or platform gaps and bugs. Every row
has a `# GAP:` comment in the code, and every comment has a row.

| Where | What is inaccurate | Because |
|---|---|---|
| `src/kit/ffi/sdl_core.nim` | callback `const char *` parameters use `SDL_ConstCString` instead of `cstring` | Nimony emits `cstring` as `NC8*` (`unsigned char*`), incompatible with C `const char*` in function-pointer types; see `docs/bugs/cstring-callback-const-char.md`, planetis-m/nimony-bugs-llms#931 |
| `tests/tspike_callbacks.nim` | C `argc`/`argv` are taken from the Nimony runtime globals `cmdCount`/`cmdLine`, with `cmdLine` (`NC8**`) cast to `SDL_Argv` (`char**`) | `std/cmdline` exports only `paramStr`/`paramCount`/`commandLineParams`, not a C `argv`; Nimony's `cmdLine` is `NC8**` |
| `src/kit/ease.nim` (`ping` and friends) | float32 sin/cos/pow results can differ by 1 ulp from KIT's C libm `sinf`/`cosf`/`powf` at some inputs (the tested curve values at 0, 0.25, 0.5, 0.75, 1 match bit for bit) | Nimony `std/math` implements its own fdlibm-style float32 routines instead of calling C libm |
| `src/kit/font.nim` (`spacing`) | always returns 0 and ignores integral spacing values | installed SDL3_ttf 3.2.2 has no `TTF_SetFontCharSpacing`/`TTF_GetFontCharSpacing` (added in SDL_ttf 3.3, which KIT targets) |
| `src/kit/ffi/sdl_video.nim` | hit-test callback `const SDL_Point *` parameter uses `SDL_ConstPoint` (`const SDL_Point*`) instead of `ptr SDL_Point` | Nimony emits a non-const pointer in function-pointer parameter types, incompatible with C callback types taking a `const` pointer; see `docs/bugs/const-pointer-callback-param.md`, planetis-m/nimony-bugs-llms#932 |
| `src/kit/app.nim` | C `argc`/`argv` for `SDL_EnterAppMainCallbacks` and `app.reload` are taken from the Nimony runtime globals `cmdCount`/`cmdLine`, with `cmdLine` (`NC8**`) cast to `SDL_Argv` and `posix.CCharArray` | `std/cmdline` exports only `paramStr`/`paramCount`/`commandLineParams`, not the C `argv` vector; Nimony's `cmdLine` is `NC8**` (same as the `tests/tspike_callbacks.nim` row) |
| `src/kit/app.nim` (`quit`) | `app.quit` flushes only stdout and stderr | Nimony `std/syncio` has no process-wide flush of every open `File` stream as C `fflush(0)` has |
| `src/kit/app.nim` (event dispatch) | each entry-point call passes a local copy of the event rather than the `app.event` global | Nimony passes objects over 24 bytes by pointer, so a by-value parameter changes when the callee writes the global it came from (`app.quit` during a tick); see `docs/bugs/byvalue-param-aliases-global.md`, planetis-m/nimony-bugs-llms#930 |
| `demos/*.nim` | demo files are renamed `demo00_entrypoints.nim`, `demo01_empty.nim`, … because Nimony rejects digit-leading module names; `app.main` keeps the KIT `.c` names | Nimony module-name language rule (`doc/language.md`, "Modules") |
| `src/kit/platform.nim` (`platformName`) | the platform name stays on `SDL_GetPlatform` | Nimony has no `hostOS` (see `lib/std/system/osalloc.nim`); a hand-written table of `defined(...)` checks would be a replacement for it |
| `src/kit/files.nim`, `src/kit/fx.nim` | paths cross to string-only stdlib procs (`open`, `getAppDir`) with `$p` or `path(...)` | Nimony `std/syncio` and `std/os` have no `Path` overloads or `Path` results yet; see `docs/bugs/std-path-overloads.md` |

## C undefined behaviour

KIT behaviour that relies on C undefined behaviour and is not reproduced.

| Where (KIT) | UB | What the port does |
|---|---|---|
| `kit.c` `color_hex` | reads `s[4]`, `s[5]`, `s[7]` and `s[9]` without a length check; inputs shorter than the `#rgb`/`#rrggbb` forms read past the terminating NUL | treats characters at or past the end of the Nim string as NUL (and stops at an embedded NUL) |
| `kit.c` `color_hsva`/`color_rgba`/`color_rgb` | implicit `float` to `uint8_t` conversion for values outside 0..255 or NaN | clamps to 0..255 and truncates toward zero; NaN becomes 0 |
| `kit.c` `palette_set`/`palette_get` | `palette_set` resizes `palette_` to `index` then writes `palette_[index]` one past the end; `palette_get` reads `palette_[index]` without a bounds check | resizes to `index + 1` and writes `[index]`; `get` returns 0 when `index` is out of range |
| `kit/kit.trace.h` `trace` | `strchr(symbols[i], ')')[1] = '\0'` dereferences NULL when a symbol has no `)`; `backtrace_symbols` returning NULL is dereferenced; a zero `backtrace` result with positive `traces` makes the pre-increment loop run forever | keeps the whole symbol when `)` is absent; returns `""` when `backtrace` or `backtrace_symbols` fails or returns 0 |
| `kit.c` `language_import` | trusts the `.mo` header size and `keys_offset`/`values_offset`/offset-table/string offsets without bounds checks, and reads keys/values as NUL-terminated strings ignoring their length fields (can over-read a buffer whose last string lacks a NUL) | checks header/table/string bounds and the declared string lengths, skips out-of-range entries, and reads each string up to its NUL within the declared length |
| `kit.c` `archive_dir` | `SDL_GlobStorageDirectory` returning NULL is dereferenced by the loop condition `for (int i = 0; results[i]; i++)` | returns an empty `seq` when the glob returns NULL |
| `kit.c` `user_language`/`user_country` | after `SDL_GetPreferredLocales` returns NULL or an empty list, `list[0]->language` and `list[0]->country` dereference NULL | returns `""` when the locale list is NULL, its first entry is NULL, or the requested field is NULL |
| `kit.c` `locale_datetime` | dereferences the result of `localtime(&mtime)` without checking for NULL, and uses `ticks` even when `SDL_GetCurrentTime` fails | initializes the SDL time to 0 and converts it with `std/times`, whose local-zone lookup falls back to UTC when the zone cannot be determined |
| `kit.c` `font_hinting` | `modes[TTF_GetFontHinting(font)]` indexes `modes[-1]` when the hinting is `TTF_HINTING_INVALID` | returns `Invalid` when the hinting is invalid |
| `kit.c` `font_close`/`font_handle`/other font accessors | index `fonts[idx]` without checking `idx` against the number of open handles; `font_handle(0)` dereferences the reserved NULL entry (`fonts[0][0]`) | `close` ignores out-of-range handles and still zeroes the caller's handle; the other accessors use Nimony seq indexing (bounds-checked abort) |
| `kit.c` `image_open` | `va("%s%s", SDL_GetBasePath(), path)` passes a NULL base path to `%s` if `SDL_GetBasePath` fails, and the failure expression writes `*w = *h = *n = 0` even when callers pass NULL out-pointers | treats a nil base path as `""` and takes non-null `var int` out-params (`w`, `h`, `n`) as the manifest requires |
| `kits/kit.al/kit.h` `al_audio_duration` | for an invalid buffer the `alGetBufferi` queries can leave `size`, `bits`, `channels` and `freq` uninitialized; zero channels or `bits < 8` divides by zero, and a negative frequency reaches an out-of-range double-to-unsigned conversion | initializes the fields to 0 and returns 0 unless `channels > 0`, `bits >= 8` and `freq >= 0` |
| `kits/kit.al/kit.h` `al_speaker_playing`/`al_speaker_stopped`/`al_speaker_paused` | `ALint state` is uninitialized when `alGetSourcei` fails or returns early for an invalid source, then compared against the state enums | initializes `state` to 0, so a failed query reports neither playing, stopped nor paused and returns 0 |
| `kit.c` `display_width`/`display_height`/`display_bpp`/`display_hz` | `SDL_GetDesktopDisplayMode(did(monitor))` is dereferenced without checking for NULL | returns `0` / `0.0f` when the display mode is NULL |
| `kit.c` `did` (display index lookup) | when `SDL_GetDisplays` returns NULL (count 0), a nonzero index reads `ids[index % 1]` through a NULL pointer | falls back to `SDL_GetPrimaryDisplay()` |
| `kit.c` `window_aspect` | `int x, y;` is uninitialized and passed to `SDL_GetWindowSize`; if that call fails, `x` and `y` are read uninitialized | initializes `x` and `y` to 0 before the query |
| `kit.c` `texture_width`/`texture_height`/`texture_handle`/`texture_close` | index `textures[texture]` without a bounds check; `texture_close` passes the result to `SDL_DestroyTexture` | out-of-range `width`/`height` return 0, `handle` returns NULL, and `close` skips destroying but still zeroes the caller's handle |
| `kit.c` `webcam_capture` | dereferences `specs[i]->format` without checking that the supported-format entry is non-NULL | skips NULL entries in the supported-format list |
| `demos/01_tray.c` `on_tray_quit` | declares `SDL_Event e;` and sets only `e.type`, leaving the rest of the union uninitialized when passed to `SDL_PushEvent` | zero-initializes the event with `default(SDL_Event)` and sets `type` |
| `demos/01_undecorated.c` `hit_test_callback`/`handle_titlebar_click`/`visualize` | `int w`/`h` are uninitialized and passed to `SDL_GetWindowSize`; if the call fails they are read uninitialized | initializes them to 0 before the query |
| `demos/08_font.c` `main` | reads `text->h` in the `SDL_Log` call after `SDL_DestroySurface(text)` freed the surface | captures `text->h` before destroying the surface |
| `kits/kit.ui/kit.ui2.h` `igButton2` | passes the tooltip text (`tooltip + 1`) directly as the `igSetTooltip` printf format string; a tooltip containing a conversion reads missing varargs | calls `igSetTooltip("%s", tooltip + 1)` |
| `kits/kit.ui/kit.ui2.h` `ui2_bitmask` | `memcpy(&addr, ptr, numbits / 8)` overflows the `uintptr_t addr` local and `1ull << j` shifts by 64 or more when `numbits > 64`; a negative `numbits` passes a huge size to `memcpy`; `numbits` larger than the pointed-to integer reads/writes past it | takes a typed `var uint8`/`uint16`/`uint32`/`uint64`; treats bits outside 0..63 as unset and does not toggle them, and a negative `numbits` touches no bits |
| `kits/kit.ui/kit.ui2.h` `ui2_demo` (Container/SubPanel/SubRender windows) | calls `ui2_buffer("my string", string, 64)` with `string` from `ui2_string`, whose allocation is only `strlen(string) + 1` bytes (1 byte when empty), so typing into the 64-byte buffer writes past the allocation | maps `string` to a Nim `string` and `buffer` copies into a fresh buffer of `maxLen` bytes |
| `kits/kit.dd/dd3d.h` `dd_gizmoUpdateTranslate2D` | when `world_to_screen` returns false (gizmo origin behind the camera), `sx`/`sy` are uninitialized and read to compute `dx`/`dy` before the `visible &&` guard | initializes `sx`/`sy` to 0 and leaves the hot axis as `NONE` when the origin is not visible |
| `kits/kit.dd/dd3d.h` `dd_gizmoUpdateRotate` (`DD_GIZMO_AXIS_VIEW` press) | calls `world_to_screen(g->origin, inp, &cx, &cy)` without checking its result and stores `cx`/`cy` and their angle in the pick state even when the origin is behind the camera | initializes `cx`/`cy` to 0 before the call, so a forced press behind the camera stores the defined (0,0) projection |
| `kits/kit.dd/dd3d.h` `dd_pushColor` | the capacity check wraps the increment, so the 128th push increments `dd_color_inuse` to `dd_colors + DD_COLOR_CAPACITY` (aliasing the adjacent `dd_color_inuse` pointer field) and writes there; every later push also writes out of bounds | clamps the stack at the last slot: when `dd_color_inuse` is already at `dd_colors[127]`, writing a pushed colour replaces that slot instead of advancing past the array |
| `kits/kit.dd/dd3d.h` `dd_destroyContext` | frees the active context but leaves the module global `dd_ctx` pointing at freed memory; any later call reads freed memory | clears the module context to NULL when the destroyed context is the active one (later calls then dereference NULL as they do before `dd_createContext` succeeds) |
| `kits/kit.dd/dd3d.h` `dd__render_thick` | ignores the result of `SDL_GetRenderDrawColor`; if the query fails, `cr`/`cg`/`cb`/`ca` are uninitialized and converted to `SDL_FColor` | initializes the four colour bytes to 0 before the query |
| `kits/kit.dd/dd3d.h` `dd_label`, `dd_labelTimed`, `dd_label3d`, `dd_label3dTimed` | printf-style `fmt`/varargs are passed to `SDL_vsnprintf`; a format/argument mismatch reads missing varargs (undefined behaviour) | takes a finished `string` instead of `fmt, ...` (callers format with `&`/`$`); 2D label text is truncated to the 127-character `DdLabelMaxLen` buffer, while 3D label text is rendered in full |
| `demos/10_sprite.c` `dd_text` | `float bakx, baky;` are uninitialized and read after `SDL_GetRenderScale`, even if that call fails | initializes `bakx` and `baky` to 0 before the query |
| `demos/10_sprite.c` `main` (text input event) | `array_concat(str, ev.emit->text.text)` calls `strlen` on `text.text` without a NULL check | treats a nil `text.text` as empty, leaving `str` cleared |
