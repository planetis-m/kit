# Task card: w23-demo-api (demos use kit's API where it covers a raw SDL call)

You are `w23-demo-api`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, in `docs/PORTING.md` *Names and modules
(w20)* rule 2 and the API manifest, then the skill `nim-style-guide`.

## Goal

The demos were ported line by line from KIT's C demos, which often call
SDL directly. Where kit has a proc that does the same thing, the demo
should use kit's proc. Example: `demo01_vsync` reads and sets vsync with
`SDL_GetRenderVSync`/`SDL_SetRenderVSync` and fullscreen with
`SDL_GetWindowFlags`/`SDL_SetWindowFullscreen`; kit has
`renderVsync()`/`renderVsync(n)` and `windowFullscreen()`/`windowFullscreen(on)`.

## Deliverable

In `demos/demo01_undecorated.nim`, `demo01_tray.nim`, `demo01_vsync.nim`,
`demo06_imgui2.nim`, `demo07_input.nim`, `demo09_postfx.nim`,
`demo11_dd.nim` and `mesh.nim`:

1. For each raw `SDL_*` call, check `src/kit/` for a kit proc that does the
   same thing (same effect, same result). If there is one, use it. If
   there isn't, leave the SDL call as it is.
2. **Add no API and don't change `src/`.** Only replace with what exists.
   Don't restructure a demo beyond the replaced lines and what they make
   unnecessary (a variable that only fed the SDL call, an `import kit/sdl`
   that is no longer needed).
3. Keep each demo's behaviour, including what it logs.

Leave `demo08_font` (bare SDL program in KIT). Don't touch
`demo10_sprite` or `demo11_bvh`: another agent (`w21-contracts`) is
editing them and `src/` right now.

## You own

The eight demo files above. Nothing else.

## Rules

- Natural code, no workarounds.
- Use `--nimcache:nimcache/w23-demo-api`. Compile each changed demo in debug
  and release and run it briefly under `SDL_VIDEO_DRIVER=dummy` the way
  `demos/run*.sh` does (read the scripts; don't run them whole). Don't
  commit.

## Report

Per demo: each SDL call replaced and by what; SDL calls left and why
(no kit equivalent); commands run and results.
