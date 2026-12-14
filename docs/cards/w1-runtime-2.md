# Follow-up for w1-runtime: the app module (Wave 1C)

Your layer-1 work is accepted and committed. Two tasks.

## 1. Fix in `dialog.nim`

`dialogCallback` sets `slot.done = true` before `slot.path`. Another thread
can see `done` with an empty path while a file was chosen. Assign `path`
first and `done` last, and keep a comment saying why.

## 2. `src/kit/app.nim` and `tests/tapp.nim`

You own both. Implement layer 4 of the API manifest in `docs/PORTING.md`
(`Event`, `EntryPoint`, `main`, `run`, `quit`, `reload`, `event`), porting
`kit.c` 13–66 and 1048–1089:

- Registration: `main(fn, name)` appends; `run` sorts by name, then by
  registration order (KIT's `app_cmp`), and picks the entry with
  `os.arg("--main=-1")` using KIT's modulo rule.
- `run(hints)`: what KIT's `AUTORUN` at 1052–1089 does (metadata, the
  debug-only Linux `SDL_HINT_VIDEO_DRIVER=x11` and `NO_SIGNAL_HANDLERS`
  hints, the user hint lines with the `SDL_HINT_` → `SDL_` rewrite and the
  `SDL.app.metadata.` properties, unknown names → `dialog.alert`, then
  `SDL_Init(SDL_INIT_VIDEO)` or `os.die`), plus the ANSI reset at exit
  (`kit.c` 13–15) using Nimony's exit-proc support if it has one, then
  `SDL_EnterAppMainCallbacks` with the process arguments (see the Gaps row
  about `cmdCount`/`cmdLine`). It returns the callbacks' exit code.
- The four callbacks, as KIT's `SDL_AppInit`/`Iterate`/`Event`/`Quit`:
  iterate calls `kit.loop(false)`, sends a tick event with
  `render.delta()`, every 10th frame a step event with
  `1.0 / fmod(display.hz(0), 10)` (keep it, even if it looks wrong), then
  `input.nextFrame()`; event converts coordinates with
  `SDL_ConvertEventToRenderCoordinates(render.handle(), e)`, calls
  `input.pumpEvent(e)`, and sends the emit event; quit keeps the dev-only
  screenshot branch (`USERDOMAIN == "DESKTOP-GPTNFKB"`).
- `quit(rc)` and `reload()` exactly as `app_quit`/`app_reload` (`execv` of
  the process arguments; bind it if the stdlib has no exec).

`app.nim` imports `kitapi`, `render`, `display`, `window`, `file`, `input`
and the others it needs. They are all committed now; read their exports, do
not change them. `tests/tapp.nim` runs a registered entry point through
`app.run()` under the dummy driver: it sees `init`, a few `tick` events with
increasing `frame`, a `step` event, an `emit` for a pushed `SDL_EVENT_USER`,
then calls `app.quit(0)` and sees `quit`; also checks the sort order and the
`--main=` selection (build without `-r` and run the executable with
arguments, see the brief's Build section).

Acceptance: `sh tests/run.sh tapp tos` passes, and your own debug and release
runs of `tapp` with `--main=` arguments. Same rules and report format as
before.
