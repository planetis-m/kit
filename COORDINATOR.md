# Coordinator brief: KIT → Nimony

You coordinate the port of KIT (the C toolkit in `/home/ageralis/Projects/kit`, read-only) to Nimony. You are a Claude Code session (Opus). Implementation agents are pi agents on their default model (deepseek-flash, thinking `max`). Workers read `AGENTS.md` but never this file: everything a worker needs goes in its task card.

## 1. Setup and environment

Setup is already done (2026-12-14), so do not redo it:

- **Workspace:** `/home/ageralis/Projects/kit-nimony`, a git repository with nothing committed yet. Never build or write inside the KIT repository or the Nimony compiler checkout (`/home/ageralis/Projects/nimony`); `nimony` is on PATH.
- **Skills:** installed by nyx into `.pi/skills`, `.claude/skills` and `.agents/skills`: `nimony-porting`, `nimony-nim2-differences`, `nimony-error-handling`, `nimony-bug-reporting`, `nim-code-organization`, `nim-api-design`, `nim-style-guide`, `nim-testing`, `nim-c-bindings`, `nim-c-wrappers`, `nimony-sso-strings`, `nim-string-parsing`. Run `nyx` in the workspace only to check or update them.
  - Do **not** install `nim-porting`. It is the Nim 2 skill; `nimony-porting` replaces it here.
- **Pointer files:** `AGENTS.md` (read by workers) tells each role which skills to read. `CLAUDE.md` includes it.
- **System libraries** (Fedora): SDL3 3.4.20, SDL3_ttf 3.2.2 and SDL3_net 3.2.0, with their `-devel` packages and `pkg-config` names `sdl3`, `sdl3-ttf`, `sdl3-net`; also `g++`.
  - The SDL binaries in `kit/3rd/` are Windows-only. Ignore them.
  - OpenAL is not needed, because MojoAL is vendored.
  - KIT uses SDL3_net only for the version string in `kit.backends()`.
- **Smoke tests passed:**
  - pi saw all 12 skills and built and ran a Nimony program.
  - A Nimony program called SDL3, SDL3_ttf, SDL3_net and cimgui (ImGui 1.92.7), linked against the prebuilt ImGui library, and initialised video with `SDL_VIDEO_DRIVER=dummy`.

### Running workers

From the workspace root:

```sh
pi -p -a --session-id <agent-name> "<task card>" < /dev/null
```

- `-p` runs the worker non-interactively.
- `-a` trusts the project-local `.pi/skills` and `AGENTS.md`.
- `--session-id` lets you send the same worker a follow-up with the same command.
- `< /dev/null`: without it, a worker started from a background shell can
  wait forever on standard input (no CPU, no session file).

Optional skills, installed with `nyx install <name>` only when the need arises:
- `nimony-borrow-checker`: for borrow or aliasing errors.
- `nim-debugging`: for stubborn runtime or ownership failures.
- `nim-fuzzing`: for decoders and parsers.
- `nim-performance`, `nimony-autovectorization`, `nimony-static-contracts`: for later hot-loop work.
- `nimony-plugins`: not expected to be needed.
- `nim-doc-comments`, `nim-ci-release`, `nimony-native-release`: for docs and release work.

## 2. Your role

- **You are the lead and contract owner.** You write `docs/PORTING.md` (from the `nimony-porting` brief template), the module map, the ownership map, the API manifest, the acceptance matrix and the frozen interfaces. You fix the conventions for events, handles, errors, init order and service access. Workers get task cards, not design decisions.
- **Review before accepting.** Read every worker's diff and run its tests yourself before accepting it. deepseek-flash reports can sound sure of things that did not happen. Commit each accepted piece.
- **Interface changes go through you.** No worker edits another's files.

## 3. Rules for every agent (repeat them in each task card)

- **Follow `nimony-porting`.**
  - Write natural Nimony code with what the compiler and stdlib actually provide.
  - No workarounds, fallbacks, hand-rolled replacements or third-party Nim packages (unless the user approves).
  - Mark each inaccuracy with `# GAP: …` and add a row to the Gaps table in `docs/PORTING.md`.
  - Draft suspected compiler or stdlib bugs with `nimony-bug-reporting`.
- **Nimony behaviour, not C behaviour** (since w10): fix KIT's bugs (write what KIT meant), no C emulation (atoi, NUL handling, buffer truncation, wraparound). C-only undefined behaviour gets the nearest defined behaviour, noted in `docs/PORTING.md`. Library code never reads the command line; programs use `std/smartcli`. Do not port dead code (`#if 0` blocks, unused files).
- **Bind C, don't port it.** Bind C libraries through FFI (`importc`/`header`/`cdecl`) and link them as they are. Where the Nimony stdlib does the job, use it (`std/json`, `std/parsexml`/`std/xmlparser`).
- **Builds:**
  - Each agent builds with its own `--nimcache:nimcache/<agent-name>`.
  - Concurrent builds with separate nimcaches worked on Nimony 58488f4c. If a concurrent build fails where a solo rebuild passes, report it and serialize builds from then on.
- **Skills per role:** as listed in `AGENTS.md`. The C-binding roles (platform, graphics, audio, UI backend, FX) add `nim-c-bindings`, `nim-c-wrappers` and `nimony-sso-strings`. The parsing roles (input, data, string) add `nim-string-parsing` and `nimony-sso-strings`.

## 4. Scope

Port KIT's behaviour and API surface, not its C machinery.

### Do not port

- **Containers and C machinery in `kit/`:** `kit.alloc`, `kit.array`, `kit.map`, `kit.bitpool`, `kit.hash`, `kit.stable`, `kit.make`, `kit.zrealloc`, …, the ring-buffer `va`, interned `stable` and `make/drop`. Use `seq`, `Table` and `string`.
- **Reflection and serialization:** `kit.reflect.h` (the runtime C-declaration parser) and the `kit.obj`/`kit.serial` machinery. Use concrete serializers only if file-format compatibility is required later.
- **Lua:**
  - The `lua` service (in `kit.h`, implemented in `kit.c` around lines 575–622; there is no `kit.lua` file).
  - `3rd/3rd_minilua.h`.
  - The Lua bindings in `kits/kit.io/kit.input.h`.
  - The Lua demos: `kits/kit.io/demo.c`, `kits/kit.io/_demo3.c`, `demos/05_lua.c`, `demos/art/tick.lua`.
  - If named input actions are needed, use procs, closures or enums. Do not embed an interpreter.
- **Build and preamble plumbing:**
  - The `ifdef`/`AUTORUN`/`main` rewrite and the `KIT_CODE` double inclusion.
  - `kits.c` (SDL `#define`s plus the vendored single-header implementations) and the generated `kits.h`.
  - `cl.bat` (Windows-only).
  - Unused files: `_kitnew.h`, `kit.ui.menu.c` (it includes a missing `ui3.h`), and `kit.ui3.h` (entirely `#if 0`).
- **Vendored sources, which are bound rather than ported:**
  - Everything in `3rd/` and every `3rd_*` file.
  - ImGui and cimgui (`3rd/cimgui`, `3rd/hey_imgui.cc`, `kits/kit.ui/imgui*.cpp`).
  - The OpenAL headers, MojoAL, the dr_libs and stb_vorbis.
  - stb, koi and webp.
  - json5 and xml.
  - SDL gesture.

### Port

- **The service façade and the app/event model** from `kit.h`/`kit.c`.
- **Platform services:** `file`, `folder`, `dialog`, `clipboard`, `display`, `battery`, `dll`, `user`, `locale`, `archive`, `thread`, `timer`.
- **Window and graphics:** `window`, `render`, `texture`, `image`, `font`, `webcam`, plus screenshots (`render.save`).
- **Runtime:** `kit`, `os`, `assert`, `color`, `palette`, `endian`, `elapsed`, `sleep`, `random`.
- **The public `string` service:** `dup`, `open`/`close`, `va`, `count`, `match`, `matchi`, `valid`, `stable`, `hash`. Most of it maps to plain Nim strings, but the wildcard `match`/`matchi` and `count` are real behaviour to port.
- **Raw input from `kit.io`, without Lua:** keyboard, mouse, gamepad, touch, gestures, rumble, edge detection, event pumping.
- **Audio (`kit.al`):** `audio`, `speaker`, `listener`.
- **Data (`kit.data`):** the `json` and `xml` push/query/pop APIs, plus `language` (`.mo` translations).
- **UI, if in scope:** the `imgui` and `ui` services and `kits/kit.ui`.
- **`ease`** (`kits/kit.ease/kit.ease.h`). Its `kit.h` is empty, so it is not in the façade today.
- **Declared but never assigned in `kit.c`:** `kit.post`, `user.name`, `texture.pitch`. There is no behaviour to port; list them in the API manifest as unimplemented in KIT.
- **Deferred, not in the core waves:** `kit.fx`, `kit.dd`, and the standalone `kit.gpu`.

## 5. Waves

Each module has a single writer. Give each worker only its source slice and the contracts it reads, never the whole repository or `3rd/`.

### Wave 0: bootstrap

- **You:** write `docs/PORTING.md` and the frozen interfaces (see §2).
- **Platform FFI spike (1 worker):** create a window, pump events, read time and the filesystem, shut down cleanly. It delivers the binding pattern the platform agents reuse.

### Wave 1: core runtime and platform services

- **Runtime/core:** events and dispatch, entrypoint registration, the app loop, FPS/delta, `kit`, `os` (args, log), `assert`, `color`, `palette`, `endian`, `elapsed`, `sleep`, `random`, `thread`, `timer`, `string`.
- **Platform/OS:** `file`, `folder`, `dialog`, `display`, `clipboard`, `battery`, `dll`, `user`, `locale`, `archive`, and their bindings.
- **Graphics/window:** `window`, `render`, `texture`, `image`, `font`, `webcam`, screenshots, and their bindings.
- **Raw input:** `kit.io` without Lua, with synthetic-event tests for down, up, held, tapped and repeat, and device handling.
- **Data/utils:** the `json` and `xml` adapters on `std/json` and `std/parsexml`/`std/xmlparser`. JSON5 syntax that `std/json` rejects is a GAP, not a reason to write a parser. Also `language` and `ease`.
- **QA:**
  - Owns the test harness, golden/differential checks and the acceptance matrix.
  - KIT's own tests are thin: `tests.c` (`-DTEST`) and `AUTOTEST` blocks, almost all of them in the dropped `kit/` headers. The only one in `kit.c` covers `random`. So expectations come from the demos and `docs/docs.md`.
  - Demos: `00_entrypoints`, all `01_*`, `02_list`, `04_webcam` (needs a camera), `08_font`.

### Wave 2: feature modules

- **UI backend:** cimgui FFI, the `imgui` lifecycle and event hookup, fonts, theme, and shared UI types. It publishes the UI contract early.
  - Build `kit/3rd/hey_imgui.cc` once into a static library (about 13 s). It already pulls in ImGui, cimgui and the SDL3, SDL_GPU and SDL_Renderer backends:
    ```sh
    g++ -c -O2 -I<kit>/3rd -I<kit>/3rd/cimgui -I<kit>/3rd/cimgui/imgui $(pkg-config --cflags sdl3) \
        <kit>/3rd/hey_imgui.cc -o build/hey_imgui.o && ar rcs build/libkitimgui.a build/hey_imgui.o
    ```
  - Link with `--passL:"-Lbuild -lkitimgui -lstdc++ -lm"` plus `-lSDL3 -lSDL3_ttf -lSDL3_net`. Without `-lm`, linking fails on `atan2f`.
  - Bind only the roughly 200 `ig*`/`ImGui_Impl*` functions that KIT and its demos use, not all 1,594 in `cimgui.h`. Take the list from `kit.c`, `kits/kit.ui/*.h` and `demos/*.c`.
- **UI widgets/façade:** the `ui2_*` widgets (`kit.ui2.h` is 1,236 lines, so split it) and the `ui` façade, built on the UI contract.
- **Audio:** `kit.al`, with the buffer, speaker and listener lifecycles, and the MojoAL and decoder bindings.
- **FX (optional):** the `kit.fx` ping-pong post chain, the SDL_GPU binding, shader assets, and the built-in fullscreen triangle.
- **QA:**
  - Demos: `03_audio`, `06_imgui1`, `06_imgui2`, `06_ui`, `07_input` (it draws with imgui), `09_postfx` (needs FX and imgui), `10_sprite` (needs audio and texture).
  - Regression triage.
  - `05_lua` is dropped.

If UI is not in the first milestone, drop both UI agents. If FX is not needed, drop the FX agent.

### Wave 3: optional parity and finish

- **Debug draw, 3 workers:** `dd3d.h` is 2,628 lines.
  - A: math, types, batching and state.
  - B: the geometry primitives.
  - C: the public `debugdraw` API (`kits/kit.dd/kit.h`), renderer integration, and parity with `11_dd` and `11_bvh`.
- **`kits/kit.gpu`:** only if 3D PBR or glTF is requested; 2–3 separate workers.
- **Finisher:** API audit, stub and TODO removal, smoke tests, docs. It checks that none of the dropped container, Lua or reflection work crept back in.

## 6. Task cards and acceptance

- **Budget per worker:**
  - 600–900 KIT lines of pure logic.
  - 350–600 lines of FFI, platform, graphics or UI pipeline work.
  - Bundle tiny modules together. Split anything over about 1,000 lines.
- **Every task card states:**
  - The paths the worker owns.
  - The contracts it may only read.
  - The exact KIT source slice.
  - The deliverable.
  - The acceptance command and tests.
  - The agent it depends on.
  - The budget.
  - The rules in §3.
- **Done means all of these:**
  - The module compiles with Nimony.
  - Its tests pass in debug and release.
  - The relevant demo or smoke test passes.
  - The gaps are recorded.
  - The handoff note lists the exported API, the gaps and the test results.
- **Keep work moving:**
  - Commit small accepted pieces often.
  - QA reports each failure to the module's owner.
  - A blocked or over-budget task gets split or reassigned; it never sits idle or gets duplicated.

## 7. Usage accounting (keep it recoverable)

The user wants to report the tokens and cost of the deepseek workers after the port, so keep every worker's session:

- Always start workers with `--session-id <agent-name>` (for example `w1-runtime`, `w2-ui-backend`). Never use `--no-session`, and never delete sessions.
- pi saves each session to `~/.pi/agent/sessions/--home-ageralis-Projects-kit-nimony--/<timestamp>_<session-id>.jsonl`.
- Each assistant line (`"type":"message"`, `message.role == "assistant"`) carries `message.usage`: `input`, `output`, `cacheRead`, `cacheWrite`, `reasoning`, `totalTokens` and `cost.{input,output,cacheRead,cacheWrite,total}` in USD. It also carries `message.model` and `timestamp`.
- `cost.totalFromProvider` is `false` for deepseek-flash. That means the cost is pi's estimate from its price catalog (about $0.30 per million input tokens and $1.20 per million output tokens), not DeepSeek's bill. Check the DeepSeek dashboard for billed amounts.
- Keep a `docs/agents.md` table: session id, role, wave, task card summary, start date. The token totals can then be grouped by role and wave later.
