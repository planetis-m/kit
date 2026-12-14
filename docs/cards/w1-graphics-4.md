# Follow-up for w1-graphics: renderer bindings the demos need

The Wave 2/3 demos skipped lines for these missing names. Add them to
`src/kit/ffi/sdl_video.nim` (binding pattern as before), one assertion each
in `tests/twindow.nim` or `tests/ttexture.nim`:

- `SDL_SetRenderDrawColorFloat`, `SDL_GetRenderDrawColorFloat`
- `SDL_SetRenderDrawBlendMode`, `SDL_GetRenderDrawBlendMode`, and the
  `SDL_BLENDMODE_*` constants (`SDL_BlendMode` type)
- `SDL_WINDOWPOS_CENTERED`, `SDL_WINDOWPOS_UNDEFINED` (and the
  `SDL_WINDOWPOS_CENTERED_DISPLAY(n)`/`UNDEFINED_DISPLAY(n)` macros as procs)

If one of them is already declared in another ffi module, do not redeclare
it: say where it is. Acceptance: `sh tests/run.sh twindow ttexture`. Same
rules and report format as before.
