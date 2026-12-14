# Follow-up for w2-ui: the rest of kit.ui2.h that programs reach

Your `imgui`/`ui` work is committed. The Wave 2 demos call `ui2_tick()` and
`ui2_demo(1)` directly (`demos/06_ui.c`, `06_imgui2.c`); they are public C
functions in `kits/kit.ui/kit.ui2.h` (190–221 and 940–1127), and
`ui2_demo` uses most of the other `ui2_*` widgets. The brief now says how
they map (*Layer 4: imgui, ui, fx*, the paragraph on `kit.ui2.h`): `ui2_x`
→ `ui.x`, exported from `src/kit/ui.nim`.

Port `ui2_tick`, `ui2_demo`, and every `ui2_*` function and helper (macros,
statics, globals, `kit.ui.igextra.h` helpers, cimgui bindings) that they
reach, as KIT has them. Keep KIT's bugs (marked), note C UB in the UB table,
do not port `#if 0` code. Extend `ffi/cimgui.nim` with what they call
(still not the whole of cimgui.h). Things that need an input callback or a
resizable `char*` (e.g. `ui2_string` with `ImGuiInputTextFlags_CallbackResize`)
use a Nim `string` the natural way; say in your report how you mapped them.

Tests: extend `tests/tui.nim`: several headless frames of `ui.tick()` and
`ui.demo(1)` and `ui.demo(0)` between `imgui.begin`/`imgui.finish`, plus
each newly exported widget called once with its return value checked where
it is observable without input. Acceptance: `sh tests/run.sh tui timgui
tkit`. Same rules and report format as before.
