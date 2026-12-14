# Follow-up for w2-demos: restore skipped parts, 09_postfx as KIT

Your demos are committed. Now available: `ui.tick()`, `ui.demo(n)` and the
rest of `kit.ui2.h` in `ui` (brief: `ui2_x` → `ui.x`), and in
`ffi/sdl_video`: `SDL_SetRenderDrawColorFloat`, `SDL_WINDOWPOS_CENTERED`.

1. Restore every `# MISSING BINDING:` part in `demo06_imgui2.nim` and
   `demo06_ui.nim`.
2. `09_postfx`: the lead's card was wrong to say KIT keeps running when
   `fx.open()` fails; you verified KIT exits with -1. Port KIT's behaviour
   exactly. Drop the nil guard on `fx.uniform` if KIT's flow makes the nil
   case unreachable, and then also your UB row for it; keep both if the
   NULL dereference is still reachable in KIT.
3. `demos/run2.sh`: under the dummy driver `09_postfx` now exits -1 by
   design: make the runner accept exactly that exit for that demo (say so in
   its output), and keep requiring the real-display run to stay up.

Acceptance: `sh demos/run2.sh`, plus one 5-second real-display run of
`06_imgui2`, `06_ui` and `09_postfx`. Same rules and report format as
before.
