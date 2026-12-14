# Worker sessions

Every pi worker runs with `--session-id <agent-name>`. Sessions are kept in
`~/.pi/agent/sessions/--home-ageralis-Projects-kit-nimony--/<timestamp>_<session-id>.jsonl`;
token and cost totals can be summed from the assistant lines' `message.usage`
and grouped by the role and wave below. Costs there are pi's estimates
(`cost.totalFromProvider` is `false` for deepseek-flash), not DeepSeek's bill.

| Session id | Role | Wave | Task card summary | Start date |
|---|---|---|---|---|
| `w0-spike` | platform FFI spike | 0 | `ffi/sdl_core.nim` + `ffi/vendor.nim`: window, events, time, filesystem, main callbacks, clean shutdown | 2026-12-14 |
| `w1-qa` | QA: harness, acceptance matrix, KIT reference build, differential probes | 1A | `tests/run.sh`, `tests/acceptance.md`, `tools/kitref/`, `tests/diff/` | 2026-12-14 |
| `w1-data` | data/utils | 1A | `json`, `xml`, `language`, `ease` on std/json and std/xml | 2026-12-14 |
| `w1-runtime` | core runtime, layer 1 (later `app`) | 1A | types, asserts, color, palette, endian, elapsed, sleep, random, strings, thread, timer, trace, dialog, os, file; `ffi/sdl_runtime` | 2026-12-14 |
| `w1-input` | raw input (kit.io without Lua) | 1A | input, keyboard, mouse, gamepad, rumble, touch, gesture; `ffi/sdl_input`, `ffi/sdl_gesture` | 2026-12-14 |
| `w1-platform` | platform services | 1B | archive, battery, clipboard, dll, folder, user, locale; `ffi/sdl_system` | 2026-12-14 |
| `w1-media` | image decoding, TrueType fonts | 1B | image, font; `ffi/stb` (+ glue), `ffi/ttf` | 2026-12-14 |
| `w1-audio` | audio on MojoAL | 1B | audio, speaker, listener; `ffi/al` (+ MojoAL and decoder glue) | 2026-12-14 |
| `w1-graphics` | window, render, texture, webcam, frame loop | 1B | display, window, render, kitapi, texture, webcam; `ffi/sdl_video`, `ffi/net` | 2026-12-14 |
| `w1-demos` | Wave 1 demo ports | 1C | `demos/*.nim` for 00–04 and 08, `demos/mesh.nim`, `demos/run.sh` | 2026-12-14 |
| `w2-ui` | Dear ImGui backend and ui widgets | 2A | `ffi/cimgui` + C++ glue, `imgui`, `ui`, tests | 2026-12-14 |
| `w2-fx` | post-processing on SDL_GPU | 2A | `ffi/sdl_gpu`, `fx`, test | 2026-12-14 |
| `w2-demos` | Wave 2 demo ports | 2B | `demos/demo06_*`, `demo07_input`, `demo09_postfx`, `demo10_sprite`, `demos/sprite.nim`, `demos/run2.sh` | 2026-12-14 |
| `w3-dd` | debug draw core and the debugdraw service | 3A | `ddcore`, `debugdraw`, differential test vs KIT C | 2026-12-14 |
| `w3-gizmo` | debug draw gizmos | 3A | `ddgizmo`, differential test vs KIT C | 2026-12-14 |
| `w3-demos` | debug draw demos | 3B | `demos/demo11_dd`, `demo11_bvh`, `ddconsole`, `meshdemo`, `run3.sh` | 2026-12-14 |
