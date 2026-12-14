# Follow-up for w1-demos: restore skipped parts, rename files

Your demos are accepted and committed. Two changes:

1. The missing bindings are now in: `SDLK_*` and `SDL_BUTTON_*`
   (`ffi/sdl_input`), `SDL_sin`/`SDL_cos`/`SDL_sinf`/`SDL_cosf`/`SDL_PI_D`/
   `SDL_PI_F` (`ffi/sdl_runtime`), and `render.setHandle` (manifest:
   `window.setHandle`/`render.setHandle` for KIT code that assigns the handle
   field). Restore every part you skipped with `# MISSING BINDING:` in
   `01_loop`, `01_undecorated` (click handling, and pass the renderer through
   `render.setHandle` instead of a demo global), `01_vsync`, `08_font`, and
   remove the Gaps rows you added for them from `docs/PORTING.md` (only your
   rows).
2. Generated include wrappers are a workaround. Nimony rejects
   digit-leading module names by design, so rename the files with a `demo`
   prefix: `demos/demo00_entrypoints.nim`, `demo01_empty.nim`, … (keep the
   KIT names in `app.main(fn, "01_empty.c")` and wherever KIT prints its
   file name). Use `git mv`. `demos/run.sh` then compiles them directly and
   keeps accepting the KIT names (`sh demos/run.sh 01_empty`). Replace your
   digit-leading-names Gaps row with a one-line note in the Gaps table saying
   the files are renamed because of the language rule.

Acceptance: `sh demos/run.sh`, all pass in both modes. Same rules and report
format as before.
