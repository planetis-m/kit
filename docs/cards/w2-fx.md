# Task card: w2-fx (Wave 2A, post-processing passes on SDL_GPU)

You are `w2-fx`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it, especially *Binding pattern* and the *Layer 4: imgui, ui, fx*
manifest), then the skills `nimony-porting`, `nimony-nim2-differences`,
`nimony-error-handling`, `nim-code-organization`, `nim-style-guide`,
`nim-testing`, `nimony-bug-reporting`, `nim-api-design`, `nim-c-bindings`,
`nim-c-wrappers`, `nimony-sso-strings`.

All of Wave 1 is in the tree and frozen for you: import it, never redeclare
it (`ffi/sdl_core`, `ffi/sdl_video`, `window`, `render`, `file`, `os`, …).

## You own

- `src/kit/ffi/sdl_gpu.nim`: the SDL_GPU API that `kit.fx.h` calls
  (device, shaders, pipelines, samplers, textures, transfer buffers, command
  buffers, render/copy passes, fences, and their create-info structs and
  enums), in the binding pattern of the brief.
- `src/kit/fx.nim`
- `tests/tfx.nim`
- new files under `docs/bugs/`; rows appended to the Gaps and UB tables

## KIT source slice

`kit.c` 316–320 and `kits/kit.fx/kit.fx.h` (691 lines). The shaders are
prebuilt SPIR-V in `<kitDir>/demos/art/fx/*.spv`; paths are passed as KIT
passes them (relative to the working directory).

## Deliverable

The manifest's `fx` members, behaving as KIT, including its limits
(`FX_MAX_PASSES`, `FX_MAX_UNIFORMS`), log messages, the built-in fullscreen
vertex shader when `vertSpv` is empty, `enable`'s query mode (`on` outside
0..1), `uniform` returning a pointer into the pass state (nil for an invalid
pass or slot) and `begin` returning nil when no pass is enabled. `handle()`
is KIT's `fx.handle` field: set by `open`, nil after `close`.

## Acceptance

`tests/tfx.nim` must run without a GPU: under `SDL_VIDEO_DRIVER=dummy`
`SDL_CreateGPUDevice` is expected to fail, so test that `fx.open()` returns
false, `handle()` stays nil, and every other member is safe and returns
KIT's invalid-argument results (`add` -1 or as KIT does without a device,
`enable` false, `uniform` nil, `begin` nil, `finish`/`close` no-ops). If
`SDL_GPUSupportsShaderFormats(SDL_GPU_SHADERFORMAT_SPIRV, nil)` reports
support on this machine, also run a real pass chain in a block guarded by
that check, using `demos/art/fx/passthrough.frag.spv`. Then:

```sh
sh tests/run.sh tfx
```

passes in debug and release.

Depends on: Wave 1 (done). Budget: about 700 lines of KIT code plus the
SDL_GPU binding subset.
