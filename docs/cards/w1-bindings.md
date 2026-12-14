# Follow-up: bindings the Wave 1 demos need

The demo port (`demos/*.nim`, owner `w1-demos`) skipped parts of KIT demos
because these SDL names are not bound. Add them to the ffi module you own,
following the binding pattern in `docs/PORTING.md` (constants as `const`
with the SDL value, or `importc` from the header, as the module already
does). Bind the whole family where it is a small closed set: all `SDLK_*`
keycodes and all `SDL_BUTTON_*` constants, not only the ones listed.

- `w1-input`, `src/kit/ffi/sdl_input.nim`: `SDLK_*` (the demos need
  ESCAPE, V, F, A, B, I, S, U, O, DOWN, UP, H, R, COMMA, PERIOD) and
  `SDL_BUTTON_*` (LEFT, MIDDLE, RIGHT, X1, X2 and the `SDL_BUTTON_MASK`
  helper if it is a macro you can express as a proc).
- `w1-runtime`, `src/kit/ffi/sdl_runtime.nim`: `SDL_sin`, `SDL_cos`,
  `SDL_sinf`, `SDL_cosf`, and `SDL_PI_D`, `SDL_PI_F`.
- `w1-graphics`, `src/kit/render.nim`: `proc setHandle*(r: nil ptr
  SDL_Renderer)` (now in the manifest, mirroring `window.setHandle`), for
  KIT code that assigns `render.handle`.

Add one assertion per new name to your existing test. Edit only your own
files. Acceptance: your usual `sh tests/run.sh …`. Same rules and report
format as before.
