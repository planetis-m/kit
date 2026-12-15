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
| `w4-unqualify-demos` | drop needless `dd.` qualifiers | 4 | `demos/demo11_dd`, `demo11_bvh`, `ddconsole`, `meshdemo` | 2026-12-15 |
| `w4-unqualify-tests` | drop needless `dd.`/`ddcore.` qualifiers | 4 | `tests/tkit`, `tddcore`, `tddgizmo` | 2026-12-15 |
| `w5-consts` | constants to PascalCase | 5 | whole repo: `const` names, `kit` colour prefix dropped | 2026-12-15 |
| `w5-lit-dd` | literal cleanup | 5 | `ddcore`, `ddgizmo`, `debugdraw` | 2026-12-15 |
| `w5-lit-ddtests` | literal cleanup | 5 | `tests/tddcore`, `tddgizmo`, `diff/probe` | 2026-12-15 |
| `w5-lit-src` | literal cleanup | 5 | the rest of `src/kit`, `src/kit/ffi` | 2026-12-15 |
| `w5-lit-demos` | literal cleanup | 5 | `demos/*.nim` | 2026-12-15 |
| `w5-lit-tests` | literal cleanup | 5 | the rest of `tests/*.nim` | 2026-12-15 |
| `w6-input-enums` | input identifiers as pure enums | 6 | `Key`/`MouseInput`/`GamepadInput` in `input`, `keyboard`, `mouse`, `gamepad`; `tinput`, `tkit` | 2026-12-15 |
| `w6-input-demos` | demos to the input enums | 6 | `demos/*.nim` | 2026-12-15 |
| `w6-pure-enums` | prefixed enums to pure enums | 6 | `GizmoAxis`, xml `PathKind`, test enums in `tddcore`/`tddgizmo`; `demo11_dd` | 2026-12-15 |
| `w7-std-math` | SDL math to std/math | 7 | `ddcore`, `ddgizmo`, `ffi/sdl_runtime`, `demo11_dd`, `demo01_loop`, `ttypes` | 2026-12-15 |
| `w8-owned` | destructors for C memory (stopped and reverted: the originals stay) | 8 | `owned.nim`, SDL_free/DestroySurface sites | 2026-12-15 |
| `w9-stdlib-fs` | SDL → stdlib: files, folders, env, dll, platform | 9 | `folder`, `image`, `file`, `app`, `dll`, `os` | 2026-12-15 |
| `w9-stdlib-rt` | SDL → stdlib: time, random, threads, byte swaps, helpers | 9 | `random`, `elapsed`, `locale`, `input`, `endian`, `thread`, `font`, `json`; 3 demos | 2026-12-15 |
| `w10-cli-data` | command line via smartcli; json/xml dropped; app.run entry, font.open sdf | 10 | `os`, `app`, `font`, `json`, `xml`, CLI demos, `tests/diff` | 2026-12-15 |
| `w10-fix-io` | fix KIT bugs, drop C emulation | 10 | `input`, `touch`, `gesture`, `ui`, `fx`, `webcam`, `window`, `render`, `texture`, `kitapi` | 2026-12-15 |
| `w10-fix-rt` | fix KIT bugs, drop C emulation | 10 | `random`, `elapsed`, `dll`, `clipboard`, `locale`, `listener`, `language`, `ddcore`, `strings`, `color`, `trace`; demos | 2026-12-15 |

## Cost by session (pi workers, deepseek-flash)

Summed from the `usage` records in `~/.pi/agent/sessions/`. Excludes the lead's own tokens and the two Opus bug-report subagents.

| Session | Turns | Input | Output | Cache read | Cost (USD) |
|---|---|---|---|---|---|
| `w0-spike` | 102 | 257,415 | 135,415 | 25,397,248 | 0.39 |
| `w1-data` | 77 | 196,583 | 135,786 | 16,869,504 | 0.32 |
| `w1-qa` | 91 | 227,767 | 170,556 | 21,712,128 | 0.40 |
| `w1-runtime` | 188 | 374,477 | 311,333 | 69,334,272 | 0.90 |
| `w1-input` | 71 | 213,481 | 168,424 | 17,964,416 | 0.37 |
| `w1-platform` | 68 | 158,808 | 76,870 | 10,862,208 | 0.21 |
| `w1-media` | 78 | 182,771 | 95,167 | 15,091,584 | 0.26 |
| `w1-audio` | 56 | 201,864 | 100,231 | 11,630,848 | 0.25 |
| `w1-graphics` | 116 | 289,280 | 209,788 | 35,725,184 | 0.55 |
| `w1-demos` | 66 | 237,728 | 102,746 | 14,992,640 | 0.28 |
| `w2-ui` | 158 | 380,148 | 307,592 | 61,419,520 | 0.85 |
| `w2-fx` | 59 | 197,076 | 98,339 | 11,412,992 | 0.25 |
| `w2-demos` | 89 | 242,762 | 143,830 | 21,759,232 | 0.38 |
| `w3-dd` | 95 | 201,760 | 172,462 | 22,459,904 | 0.40 |
| `w3-gizmo` | 83 | 179,842 | 123,192 | 16,203,392 | 0.30 |
| `w3-demos` | 41 | 190,679 | 65,363 | 6,875,008 | 0.18 |
| `w4-unqualify-demos` | 9 | 39,367 | 7,533 | 255,872 | 0.02 |
| `w4-unqualify-tests` | 14 | 47,075 | 10,124 | 520,704 | 0.03 |
| `w5-consts` | 33 | 164,433 | 34,052 | 4,290,944 | 0.12 |
| `w5-lit-dd` | 29 | 112,858 | 44,145 | 2,896,000 | 0.10 |
| `w5-lit-ddtests` | 48 | 166,107 | 42,049 | 6,219,264 | 0.14 |
| `w5-lit-src` | 84 | 253,279 | 109,373 | 16,960,640 | 0.31 |
| `w5-lit-demos` | 68 | 148,124 | 105,255 | 11,028,224 | 0.24 |
| `w5-lit-tests` | 54 | 181,227 | 71,044 | 8,446,592 | 0.19 |
| `w6-input-enums` | 37 | 126,131 | 47,746 | 4,218,368 | 0.12 |
| `w6-pure-enums` | 12 | 87,085 | 9,064 | 801,152 | 0.04 |
| `w6-input-demos` | 9 | 49,304 | 8,007 | 306,816 | 0.03 |
| `w7-std-math` | 14 | 62,360 | 14,571 | 699,904 | 0.04 |
| `w8-owned` (reverted) | 78 | 242,144 | 98,643 | 17,783,936 | 0.30 |
| `w9-stdlib-fs` | 27 | 153,451 | 43,650 | 3,576,704 | 0.12 |
| `w9-stdlib-rt` | 36 | 147,111 | 49,956 | 5,007,872 | 0.13 |
| `w10-cli-data` | 65 | 169,909 | 84,320 | 11,006,592 | 0.22 |
| `w10-fix-io` | 35 | 236,390 | 87,061 | 7,247,104 | 0.22 |
| `w10-fix-rt` (two instances ran by mistake) | 92 | 444,754 | 167,019 | 27,291,776 | 0.50 |
| `w11-services` | 46 | 230,948 | 69,656 | 8,722,688 | 0.21 |
| `w11-strings` | 64 | 291,135 | 82,127 | 15,420,672 | 0.28 |
| `w11-facade` | 66 | 297,567 | 69,225 | 16,263,680 | 0.27 |
| `w12-enums` | 100 | 408,272 | 157,212 | 39,417,856 | 0.55 |
| `w13-sets-options` (first start stopped before editing; includes both runs) | 62 | 298,574 | 97,298 | 16,470,016 | 0.31 |
| `w14-accessors` | 103 | 407,457 | 110,488 | 37,312,640 | 0.48 |
| `w16-vecmath` | 49 | 269,975 | 97,805 | 12,684,544 | 0.27 |
| `bench-vectors2` | 70 | 139,461 | 101,344 | 10,420,224 | 0.23 |
| `w18-paths` | 60 | 242,883 | 89,188 | 12,439,168 | 0.25 |
| `w19-vecfix` | 55 | 230,193 | 73,100 | 10,518,656 | 0.22 |
| `w20a-media2` | 59 | 266,192 | 115,311 | 14,470,912 | 0.31 |
| `w20v-vectors` | 42 | 322,222 | 75,671 | 10,605,440 | 0.25 |
| `w20b-input` | 49 | 202,671 | 89,480 | 9,914,624 | 0.23 |
| `w20c-platform` | 66 | 216,183 | 86,406 | 12,828,800 | 0.25 |
| `w20d-app` (stopped: contract overdid raylib names) | 117 | 610,168 | 192,296 | 35,605,248 | 0.63 |
| `w20d-app2` (stopped: naming changed to KIT words in full) | 75 | 424,225 | 92,067 | 24,477,440 | 0.38 |
| `w20d-names` | 137 | 498,686 | 194,157 | 59,312,384 | 0.74 |
| `w22-demo-input` | 25 | 97,243 | 35,976 | 2,264,832 | 0.09 |
| `w23-demo-api` | 38 | 154,871 | 45,072 | 5,296,000 | 0.13 |
| `w21-contracts` (stopped, rejected: see docs/feedback) | 128 | 264,472 | 107,909 | 30,535,168 | 0.39 |
| `w21-opus` (Claude Opus subagent: inputstate, ddcore; 285,792 tokens, 130 tool uses; cost not in pi logs) | — | — | — | — | — |
| **total** | 3,593 | 12,436,948 | 5,432,494 | 893,249,536 | **15.64** |
