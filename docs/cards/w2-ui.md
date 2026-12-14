# Task card: w2-ui (Wave 2A, Dear ImGui backend and KIT's ui widgets)

You are `w2-ui`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it, especially *Binding pattern*, which now covers C++ glue, and the
*Layer 4: imgui, ui, fx* manifest), then the skills `nimony-porting`,
`nimony-nim2-differences`, `nimony-error-handling`, `nim-code-organization`,
`nim-style-guide`, `nim-testing`, `nimony-bug-reporting`, `nim-api-design`,
`nim-c-bindings`, `nim-c-wrappers`, `nimony-sso-strings`.

All of Wave 1 is in the tree and frozen for you: import it, never redeclare
it (`ffi/sdl_core`, `ffi/sdl_video`, `ffi/sdl_input`, `window`, `render`,
`app`, `os`, …).

## You own

- `src/kit/ffi/cimgui.nim`: the cimgui C API (types, enums, functions) that
  your modules and the Wave 2 demos call, plus the SDL3 / SDLRenderer3
  backend functions; and its glue in `src/kit/ffi/c/` (a `.cc` file that
  includes `<kitDir>/3rd/hey_imgui.cc`, and whatever C glue KIT's vendored
  `kits/kit.ui/3rd_imgui_notify.h` / `3rd_icon_ms.h` need). Bind, don't port,
  anything under `3rd/` or named `3rd_*`.
- `src/kit/imgui.nim`, `src/kit/ui.nim`
- `tests/timgui.nim`, `tests/tui.nim`
- new files under `docs/bugs/`; rows appended to the Gaps and UB tables

## KIT source slice

`kit.c` 369–472 (`imgui`) and 902–920 (`ui`); `kits/kit.ui/kit.h`,
`kit.theme.h` (`igThemeKit`), `kit.fonts.h` (`igLoadFonts`),
`kit.ui.igextra.h` (e.g. `igButton2`), and from `kit.ui2.h` only what
`ui2_window`, `ui2_button`, `ui2_buttons`, `ui2_bool`, `ui2_window_end`
reach (with the macros and globals they use). Read the cimgui headers in
`3rd/cimgui/` and `3rd/hey_imgui.h` for the C API.

Binding scope for `ffi/cimgui.nim`: everything your modules call, plus what
these demos call: `demos/06_imgui1.c`, `06_imgui2.c`, `07_input.c`
(`igBegin`, `igEnd`, `igButton`, `igCheckbox`, `igColorEdit4`, `igSliderFloat`,
`igText`, `igTextColored`, `igTextDisabled`, `igSameLine`, `igShowDemoWindow`,
`igGetIO_Nil` and the `ImGuiIO` fields they read, `igDummy`,
`igGetCursorScreenPos`, `igGetWindowDrawList`, `igNewLine`,
`igPushStyleColor_Vec4`, `igPopStyleColor`, `igProgressBar`, `igSeparator`,
`igSetNextWindowPos`, `igSetNextWindowSize`, the `ImGuiCol_*`, `ImGuiCond_*`
and `ImGuiWindowFlags_*` values, `ImVec2`, `ImVec4`). Do not bind the whole
of cimgui.h. Varargs text functions (`igText`) are `varargs` imports: call
them with `"%s"` and the text, never user text as a format.

## Deliverable

The manifest's `imgui` and `ui` members, behaving as KIT: `imgui.open`
creates the context, sets KIT's IO flags, style and DPI scale, initialises
the SDL3 + SDLRenderer3 backends on `window.handle()`/`render.handle()`,
applies KIT's theme and fonts; `begin`/`finish`/`event`/`close` as KIT.
`ui.window` keeps KIT's flags round trip and window placement rules;
`ui.buttons` keeps KIT's `"..."` special case and its 16-label capacity
`os.die`. KIT keeps a map from window labels to flag pointers: port it only
if something you port reads it (do not port dead code).

## Acceptance

`tests/timgui.nim` and `tests/tui.nim` run headless (`SDL_VIDEO_DRIVER=dummy`,
software renderer): `render.open`, `imgui.open`, then several frames of
`imgui.begin`, ui calls, `imgui.finish`, `render.present`, then
`imgui.close`. Test what is observable: return values, the flags round trip
(`uiOpen` cleared when ImGui reports the window closed is not drivable
headless, so test that an open window stays open and a closed one is not
drawn), `buttons` with 0/1/2/"..." labels, `boolean` returning 0 without
input, `event` returning the event for a non-UI event. Then:

```sh
sh tests/run.sh timgui tui
```

passes in debug and release. Note the first build compiles Dear ImGui
(about 15 s).

Depends on: Wave 1 (done). Budget: about 600 lines of KIT code plus the
binding subset.
