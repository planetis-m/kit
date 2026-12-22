# Design rules

How code in kit is shaped, and how a new proc, type or module should look so
it fits. `docs/STYLE.md` covers case, number types and literals; this file
covers everything above that. The library began as a port of KIT, a C
toolkit, and most of its vocabulary comes from there.

## Names

A call reads without a module qualifier. After `import kit` every public name
is unambiguous by itself or by its argument types, so no program writes
`module.proc`. Don't shadow a stdlib name with the same argument types
(`quit`, `log`, `sleep`, `rand`). A name that needs a qualifier to resolve is
a naming bug.

Names use KIT's words, said in full, at most two words:

- **Actions** are verb + noun: `openFont`, `openImage`, `openTexture`,
  `openSound`, `openRender`, `clearRender`, `presentRender`, `browseUrl`,
  `quitApp`, `alertDialog`.
- **Properties without a receiver** are noun + property word, as a read/write
  overload pair: `windowTitle()` / `windowTitle(s)`, `windowFullscreen()` /
  `windowFullscreen(on)`, `clipboardText()` / `clipboardText(s)`,
  `paletteColor(i)` / `paletteColor(i, c)`, `mouseCursor()` /
  `mouseCursor(c)`.
- **Queries** are noun + word: `osName()`, `osMemory()`, `desktopFolder()`,
  `localeDate()`.
- **Input** is device + verb: `keyDown(k)`, `keyUp`, `keyHeld`, `keyTapped`,
  `keyRepeat(k, frames)`, `anyKey()`; `mouseDown(m)` …; `touchDown(t)` …;
  `swipeUp()`, `gestureRecord(name)`.
- **On a receiver** the value names the thing, so short names are right:
  `fnt.bold = true`, `spk.play(snd)`, `pad.axis(LeftX)`, `pad.down(South)`,
  `close(tex)`.
- **ui widgets** keep their widget words: `window`, `panel`, `button`,
  `label`, `slider`, `color3`, `windowEnd`. Where one clashes, add the kind:
  `alertPopup` beside `alertDialog`.
- Not used: `load…`, `…pressed`, `set…`, `is…`, `get…`. A setter is the write
  overload of its reader's name, or `name=` on a receiver.
- Where a word is a Nim keyword or clashes with the stdlib, pick the plainest
  alternative: `finishImGui` (not `end`), `kind` (not `type`),
  `addPass` (`add` clashes with `std/paths.add`).
- Closed sets of names are `{.pure.}` enums, not strings: `keyDown(Escape)`,
  not `keyDown("escape")`. A misspelt key is then a compile error. Names the
  user chooses (gesture names, translation keys) stay strings.

## API shape

- **No chaining, no echo.** A setter returns nothing: not the object and not
  the new or old value. A caller who wants the value calls the reader. A
  call that can fail raises (see *Errors*); it never returns a success
  flag.
- **Resources are values.** `openTexture(path): Texture`, `openFont(files,
  size): Font`, `openSound(path): Sound`, `openSpeaker(): Speaker`,
  `addPass(spv): Pass`. Everything after overloads on the type:
  `close(tex)`, `tex.width`, `snd.duration`, `spk.play(snd)`. Handles are
  `distinct` integers with 0 (or -1 for `Pass`) meaning none: not opened
  yet, or closed. An `open…` call never returns it; it raises instead.
  `close` takes `var` and resets the handle.
- **Queries return data.** `displays(): seq[Display]`, `battery():
  Opt[Battery]`, `userLocale(): Opt[Locale]`, `touches(): seq[Touch]`,
  `viewportSize(): tuple[w, h: int]`. No out-parameters, no index-per-field
  accessors. Where absence is a normal answer (no battery, no such user
  folder) the result is `std/opt` `Opt[T]`, never an empty or zero
  sentinel; `files` and `platform` re-export `std/opt`.
- **Public fields over getters.** State the library owns is a public field
  or variable (`event`, `Context.cam`, `Context.stats`, `Style`). A proc is
  needed only where reading or writing goes through C (window position,
  vsync, cursor) or where setting must be disabled; then it is a read/write
  overload pair, never one proc with a magic "only read" default.
- **Field defaults, not zero-means-default.** An options object declares its
  defaults, so callers name only what they change: `lineStyle(Style(thickness:
  3))`. Build an object in one constructor rather than `default(T)` plus
  assignments.
- **Enums, bools and sets, not int flags.** A value holding one of a few
  choices is a `{.pure.}` enum; a yes/no is a `bool`; independent on/off
  choices are a `set` of a pure enum (`set[WindowFlag]`, `set[UiFlag]`), or of
  a range for numbered bits (`set[GroupId]`). An integer stays an integer only
  when it counts, sizes or indexes. Where the value crosses into C, the
  enum's ordinals equal the C constants (or bit positions) and the
  conversion happens at that call.
- **One of several shapes is a sum object.** A value whose fields depend on
  which case it is uses a Nimony sum object (`case` without a discriminator
  field), not flags plus fields left zero: `Event` is `Init`, `Tick(dt)`,
  `Step(dt)`, `Sdl(emit, kind)` or `Quit`, with `frame` in every case.
  Callers `case ev` and bind fields by position, in declaration order:
  `of Sdl(emit, kind):`, `of Sdl(_, kind):`, `of Tick(dt):`.
- **Named parameters** only where a real call would read badly: bare numbers
  whose meaning the reader can't see, or same-typed parameters a caller can
  swap (`openRender(640, 480, area = 0.75)`, `bake(f, s, fg = …, bg = …)`).
- **No new API without need.** Add a proc, type or overload when a program or
  another module needs it, not for symmetry. If the stdlib already does it,
  use or re-export the stdlib.

## Values and types

- **Colours** are `std/colors` `Color` (`0xRRGGBBAA`) everywhere in the API.
  Use the stdlib's `rgb`/`rgba`, `parseColor`, CSS names (`colWhite`) and
  `r`/`g`/`b`/`a` directly. `color` adds only what the stdlib lacks
  (`hsvColor`, `hsvaColor`, float `rgbaColor`, the palette). Byte order changes
  only where a colour is handed to C as a packed integer (ImGui's `ImU32`,
  pixel buffers), converted in one place per boundary.
- **Vectors**: one family, `Vec2`, `Vec3`, `Vec4` in `types`, with plain
  `float32` fields `x, y, z, w` and `{.plugin: "std/deps/avoidtemps".}`. The
  plugin's contract binds the type's author: for every operator `op` in
  `+ - * /` and every `y` that `x op y` accepts, `x op= y` exists and
  `x op y` means `(var t = x; t op= y; t)`, so each binary operator is written
  `result = a; result op= b`. Every vector operator and vector proc
  (`vec3`, `dot`, `cross`, `length`, `normalize`, `safeNormalize`) is
  `{.inline.}`. `normalize` makes no promise for a zero vector; where input or
  geometry can be zero, call `safeNormalize(v, fallback, threshold)`. `Mat4`
  has no plugin (`Mat4 * Vec4` returns a different type). `Rect` and `Quat`
  are plain objects. No other float vector types.
- **Paths** are `std/paths` `Path` in parameters, results and fields, never
  `string`. Join with `/`; folder results have no trailing separator. Where a
  stdlib proc still takes a string, pass `$p` at that call.
- **Time** is `std/times` `Duration` (`types` adds `milliseconds(n)` and
  `seconds(n)`). Per-frame deltas (`Tick(dt)`, `renderDelta()`) stay
  `float32` seconds.
- **Text** is `string` in and out. Convert at the C boundary only: shadow the
  parameter and pass `toCString` (`var file = file; TTF_OpenFont(toCString(file),
  size)`); read C strings with `$p` (a nil `p` gives `""`). Bytes that are not
  text go through `readRawData` and `beginStore`/`endStore`. Build messages
  with `&` and `$`, never a printf format.
- **Raw handles stay raw at C boundaries.** Where a program drops to C on
  purpose, the API hands out the C pointer (`renderHandle()`,
  `windowHandle()`, `fxHandle()`, `tex.handle`, `font.bake` returning an
  `SDL_Surface`), as `nil ptr T` when it can be nil. Don't wrap them.
- Numbers follow `docs/STYLE.md`: C `int` becomes `int` in the API and `cint`
  at the FFI edge.

## Stdlib first

Call the stdlib wherever it covers the need: files and folders
(`std/syncio`, `std/files`, `std/dirs`, `std/appdirs`), environment, time
(`std/times`, `std/monotimes`), random numbers, threads (`std/rawthreads`,
`std/cpuinfo`), byte swaps (`std/bitops`), dynamic libraries, maths
(`std/math`, not `SDL_sinf` and the like), JSON and XML. SDL stays only where
the stdlib lacks the feature (user folders, SDL's pref path, title storage,
locales, precise delays) or where SDL needs its own object back. No
third-party Nim packages.

Library code never reads the command line; a switch becomes a parameter
(`runApp(hints, entry)`, `openFont(files, size, sdf)`). Programs that take
options use `std/smartcli`'s `cliapp`.

## Errors

- **A public proc that can fail is `{.raises.}`** and raises a stdlib
  `ErrorCode`: `IOError` for a file that can't be read, decoded or written,
  `Failure` for an SDL, GPU or TTF call that fails without a finer cause,
  and a specific code where one fits (`FormatMismatch`, `FullError`,
  `ResourceExhaustedError`, `SyntaxError`, `ValueError`). It returns its
  value, or nothing; never a success flag or a failure handle. Its doc
  comment names the codes.
- **The raise site sets the message.** An `ErrorCode` carries no text, so
  the public proc calls `sdlFail(code, msg)` (`kit/private/sdllog`), which
  sets SDL's error string to `"<proc>: <file or SDL_GetError() text>"` and
  raises. Nothing is logged there. A stdlib error is caught at the public
  proc and re-raised through `sdlFail` with the file name.
- **Uncaught errors end the app.** `EntryPoint` is `{.nimcall, raises.}`, so
  every callback is marked `{.raises.}`. An error the callback lets escape
  stops the app after that event: `runApp` logs `"<entry name>: <code>:
  <SDL_GetError()>"` once and returns 1. A program that wants a resource
  to be optional wraps the call in `try … except ErrorCode`.
- **What does not raise:** queries, per-frame calls (input, drawing,
  `presentRender`, `finishFx`), `close`, and best-effort calls whose result
  is a normal answer (`rumble…` and `gestureRecord` return whether it
  happened; `windowIcon` ignores a missing file, as KIT does). Per-frame
  failures (fx resize and readback) still log through `sdlLog`.
- Internally, a helper that can fail returns `Opt[T]` or `bool`, or raises
  when its public caller would only pass the error on.
- `sdlCheck(ok, expr)` (`kit/private/sdlcheck`) guards SDL calls that should
  never fail: in debug builds a false `ok` shows the fatal prompt with `expr`,
  `SDL_GetError()` and a stack trace; in release it does nothing (the call
  still runs). Debug means `not (defined(release) or defined(danger))`.
- `fatalDialog(msg)` (`{.noreturn.}`) is for failures where nothing can
  raise: OpenAL failing to open at import, `runApp` failing to start SDL.
  Programs report their own fatal errors with `quit(msg)`.
- `sdlLog` leaves SDL's log output alone; the first `log` call installs kit's
  formatter for the whole process. Library code calls `sdlLog`.
- Programs follow `nimony-error-handling`: options read in a `main` proc that
  runs top to bottom, a bad option reported once with `quit(msg)`.

## Behaviour

- Write what the code means, not what C did by accident: no
  `atoi`-style prefix parsing (a malformed number is a failure), no
  NUL-terminated handling of Nim strings, no truncation to C buffer sizes, no
  emulated unsigned wraparound or modulo-wrapped indices. A fixed size that is
  a design choice stays: bounded per-frame storage such as `ddcore`'s 2D
  label text (`DdLabelMaxLen`) keeps a hot path free of allocations.
- Bad input gets the nearest defined behaviour, documented where it is not
  obvious: an out-of-range handle is ignored by `close` and reads as 0 or
  nil elsewhere; a colour component outside 0..255 is clamped; a colour push
  past the stack capacity replaces the top slot.
- Closing the app quits by default. When SDL's quit request
  (`EventKind.Quit`: last window closed, Cmd+Q, SIGTERM) reaches the entry
  point and the callback does not end the app itself, `runApp` calls
  `quitApp()` after it. A program that asks before closing sets
  SDL's `SDL_QUIT_ON_LAST_WINDOW_CLOSE` hint to `"0"` and handles
  `WindowCloseRequested` instead.

## State and threads

Services are main-thread singletons over module state. A module that owns
mutable state puts `{.feature: "assumeSync".}` at its top and keeps that
state private. Code that runs on another thread (thread bodies, timer
callbacks, SDL dialog callbacks) does not touch module state; where it must,
a comment says why. A program with its own globals also uses `assumeSync`.
Module top-level statements run at start in import order (`audio` opens
OpenAL at import and dies on failure).

## Modules

One module per service, split by C library: a module's imports decide what a
program links, so a module never mixes libraries. A module imports only from
its own layer or lower, at top level.

| Module | Purpose | C library |
|---|---|---|
| `kit` (`src/kit.nim`) | the façade: re-exports every service below, no raw bindings | — |
| `types` | units (`KiB`…), `Vec2/3/4`, `Rect`, `Quat`, handle types, `milliseconds`/`seconds` | — |
| `color` | re-exports `std/colors`; HSV and float RGBA conversions; the palette | — |
| `ease` | easing curves (`Ease`, `easePing` …) | — |
| `language` | `.mo` translation tables (`importLanguage`, `translateText`) | — |
| `thread` | re-exports `std/rawthreads`; `threadPrimary` | SDL3 |
| `timer` | `timerOnce`, `timerEvery` (callbacks on SDL's timer thread) | SDL3 |
| `dialog` | message boxes: `promptDialog`, `alertDialog`, `fatalDialog` | SDL3 |
| `platform` | displays, battery, locale, clipboard, OS queries, `log` | SDL3 |
| `files` | user folders, title storage, file dialogs; re-exports `std/appdirs` | SDL3 |
| `window` | window properties as read/write pairs | SDL3 |
| `render` | `openRender`, frame timing, clear/present, screenshots | SDL3 (+ stb_image_write) |
| `kitapi` | `Version`, `kitBackends`, `kitLoop` | SDL3, SDL3_ttf, SDL3_net, OpenAL |
| `app` | entry points, SDL main callbacks, `event`, `runApp`, `quitApp` | SDL3 |
| `input` | keyboard, mouse, gamepads, touch, gestures, rumble | SDL3 |
| `image` | image decoding, textures, webcams | SDL3, stb/koi/webp |
| `font` | TrueType fonts | SDL3_ttf |
| `audio` | sounds, speakers, the listener | MojoAL (OpenAL) + decoders |
| `imgui` | Dear ImGui context, theme, fonts, frames | cimgui |
| `ui` | immediate-mode widgets over Dear ImGui | cimgui |
| `fx` | post-processing passes | SDL GPU |
| `dd` | debug draw: re-exports `ddcore` (math, camera, primitives, labels) and `ddgizmo` (gizmos) | SDL3 renderer |
| `sdl` | raw SDL3/SDL3_ttf/SDL3_net bindings, for programs that call SDL directly (not in `kit`) | — |

- Raw bindings live only in `src/kit/ffi/`. A program that calls cimgui
  imports `kit/ffi/cimgui`; one that calls SDL imports `kit/sdl`.
- Library internals other modules need but programs must not call live in
  `src/kit/private/` (`inputstate`, `timing`, `sdlcheck`, `sdllog`, `trace`),
  which the façade does not export.
- Merge modules only within one C library, and only when a program gains
  from it.

## C bindings

- Bind with `importc` plus the library's `header`, keeping C names
  (`SDL_CreateWindow`), so the C compiler checks the signatures. Each C
  symbol is declared once in the tree: grep `src/kit/ffi/` before adding one.
- Structs: `{.bycopy, importc, header.}` objects with fields in C order and
  exact C types; unions add `union`. C enums are `importc` aliases of the
  integer type with `const` values. Nullable pointers are `nil ptr T`,
  `nil pointer`, `nil cstring`.
- Callbacks: proc type and implementation are both `{.cdecl.}`. Never pass
  user text as a printf format.
- Link flags sit next to the bindings that need them (`-lSDL3` in
  `sdl_core`, `-lSDL3_ttf` in `ttf`, `-lSDL3_net` in `net`).
- Vendored C (`vendor/`) is bound, never ported: a small glue file in
  `src/kit/ffi/c/` sets the implementation define and includes the header,
  compiled with `{.compile.}`. Vendored headers go on the include path with
  `-idirafter`, so the system SDL3 headers win.

## staticContracts

`app`, `audio`, `ddcore`, `ddgizmo`, `dialog`, `language`, `platform`,
`render`, `private/inputstate` and `private/trace` compile with
`{.feature: "staticContracts".}`: every index and contract in them is proven
at compile time, with no runtime check left except the `ddcore` gap listed
below. Keep them that way, and turn it on in other hot modules once they prove
(`fx` and `ui` are held back by gaps, also below). Read the
`nimony-static-contracts` skill first. The code should read at least as well
after the proof as before, and behave the same.

- Loop over a range: `for i in 0 ..< s.len` proves by itself. Turn C-style
  `while i < n` loops into `for` loops. Iterate elements (`for x in s`) when
  the index is not needed.
- Put `requires` on leaf procs that take an index, and prove it at the
  caller. A static `{.assert: ord(high(E)) < N.}` (an assert emits no code)
  documents an enum's bound but does not prove `ord(e)` for a caller.
- Index an array by the enum (`array[E, T]`) when the index is an enum. A
  parameter `e: E` is still not a proven index, because enum conversions are
  not range checked; a loop over `a..c` is.
- Use `{.assume.}` only for a bound the module itself guarantees, never for a
  value decided by input.
- State the bound; don't clamp. A fallback branch (`if i < N: a[i] else:
  a[0]`) changes behaviour and is a runtime check, not a proof. Don't wrap
  loops in length guards (`if s.len > 0:`); guard only when the body touches
  `s[0]` or `s[^1]`, and for wrap-around use one guarded index
  (`var next = i + 1`, then `if next == s.len: next = 0`).
- When code does bound a value, write the comparison out
  (`if n > Max: n = Max`) instead of `min(n, Max)`.
- A range type is for a count (`range[0..MaxPasses]`) or a real index; a
  two-state choice is a `bool` or an enum.
- A call to `fatalDialog` does not end the path for the prover unless the
  callee is `{.noreturn.}`; prefer the shapes above to fatal guards.

## Nimony gaps

No workarounds, fallbacks or hand-rolled replacements for missing Nimony
compiler or stdlib features. Write the natural code; if it doesn't compile,
use the simplest form that does, and mark it:

```nim
# GAP: <what is inaccurate>, because <what is missing>; <issue URL>
```

Confirm the bug with the `nimony-bug-reporting` skill and file it in
`planetis-m/nimony-bugs-llms` (never `nim-lang/nimony`), then put the issue
URL in the comment and add it below. If a gap weakens security, stop and
report it. When a gap is fixed upstream, remove the marker and the
workaround together.

### Known Nimony gaps

| Where | Gap | Issue |
|---|---|---|
| `src/kit/ffi/sdl_core.nim` | `cstring` is emitted as `unsigned char*`, which C rejects in a `const char*` callback parameter; the log callback uses `SDL_ConstCString` | [#931](https://github.com/planetis-m/nimony-bugs-llms/issues/931) |
| `src/kit/ffi/sdl_video.nim` | function-pointer parameter types lose `const`; the hit-test callback uses `SDL_ConstPoint` | [#932](https://github.com/planetis-m/nimony-bugs-llms/issues/932) |
| `src/kit/app.nim` (event dispatch) | a by-value object parameter over 24 bytes aliases the global it came from; each entry point gets a local copy of `event` | [#930](https://github.com/planetis-m/nimony-bugs-llms/issues/930) |
| `src/kit/app.nim`, `tests/tspike_callbacks.nim` | no stdlib API exposes the C `argc`/`argv`; the runtime globals `cmdCount`/`cmdLine` are imported and cast | not filed |
| `src/kit/app.nim` (`quitApp`) | `std/syncio` has no process-wide flush of every open stream; only stdout and stderr are flushed | not filed |
| `src/kit/platform.nim` (`osName`) | Nimony has no `hostOS`; the platform name comes from `SDL_GetPlatform` | not filed |
| `src/kit/files.nim`, `src/kit/fx.nim` | `std/os`/`std/syncio` have no `Path` overloads or results; `$p` and `path(...)` at those calls | [#948](https://github.com/planetis-m/nimony-bugs-llms/issues/948) |
| `src/kit/ddcore.nim` (`frustum`) | the prover skips indexing inside object-constructor fields; `ndc[i]` keeps a runtime check | [#944](https://github.com/planetis-m/nimony-bugs-llms/issues/944) |
| `src/kit/fx.nim` (`enabled=`, `setUniform`) | the prover loses a range-typed sibling field's bound at a store into an array element's field; `fx` can't enable `staticContracts` | [#945](https://github.com/planetis-m/nimony-bugs-llms/issues/945) |
| `src/kit/ui.nim` (`demo`) | `std/random`'s `rand` states no `ensures`; `kinds[rand(3)]` keeps a runtime check and `ui` can't enable `staticContracts` | [#946](https://github.com/planetis-m/nimony-bugs-llms/issues/946) |
| `src/kit/ease.nim` | `std/math`'s own float32 `sin`/`cos`/`pow` can differ from C libm by 1 ulp | not filed |
| `src/kit/platform.nim` (`verbose` … `critical`) | a template's `varargs` parameter binds to the first argument only, so `info("a", x)` logs just `"a"`; library code passes one string built with `&` | [#462](https://github.com/planetis-m/nimony-bugs-llms/issues/462) |

Not a Nimony gap but marked the same way: `src/kit/font.nim` (`spacing`)
returns 0 and ignores its argument, because SDL3_ttf 3.2 has no
`TTF_SetFontCharSpacing`/`TTF_GetFontCharSpacing` (added in 3.3).

## Tests

- Each module has `tests/t<module>.nim` (a group of small modules may share
  one). Tests use `std/assertions` (`assert`), print nothing on success except
  a final `ok`, put temporary files under their nimcache, and pass in debug
  and release.
- A test that needs a real display, camera, audio device or gamepad checks
  for it and prints `skip: <reason>` as its last line instead of failing.
- Every demo compiles with only `import kit` (plus `kit/sdl` or
  `kit/ffi/cimgui` where it calls C directly) and no module qualifiers.
