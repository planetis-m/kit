# Follow-up for w1-runtime: Event aliasing in app.nim

`app.nim` calls `currentEntry(appEvent)` with the module global. Nimony may
pass an object parameter of this size by reference, so inside the entry
point `ev` aliases `appEvent`. When the entry point calls `app.quit(0)`
during a tick, `quit` overwrites `appEvent` with the quit event, and the
caller's `ev` changes under it: after `app.quit` returns, `ev.quit` is true
in the tick handler. KIT passes `event` by value (`os_app(app.event =
(event){...})`), so its handler never sees that. Reproducer (lead's run):

```nim
proc demo(ev: Event) =
  if ev.tick > 0:
    inc frames
    if frames == 30: app.quit(0)
  if ev.quit: echo "quit"      # prints twice in the port, once in KIT
```

Fix it in `app.nim` with natural code: every dispatch passes a local copy
(`let e = appEvent; currentEntry(e)`, or build the event in a local and
assign it to `appEvent` after copying), in all four places (init, tick,
step, emit, quit). Add this case to `tests/tapp.nim`: an entry point that
calls `app.quit(0)` from a tick and then checks that its own `ev.quit` is
still false and that the quit event arrived exactly once. Also check
whether this is documented Nimony behaviour (read the Nimony manual on
parameter passing in `/home/ageralis/Projects/nimony/doc/`); if it is not
documented, draft a bug report under `docs/bugs/`.

Acceptance: `sh tests/run.sh tapp tkit`. Same rules and report format as
before.

Update: the lead has already drafted the report,
`docs/bugs/byvalue-param-aliases-global.md`, and added the Gaps row for
`app.nim`; do not write another. Mark the dispatch site with
`# GAP: see docs/bugs/byvalue-param-aliases-global.md`.

Also in this run: the `w1-runtime` part of `docs/cards/w1-bindings.md`
(`SDL_sin`, `SDL_cos`, `SDL_sinf`, `SDL_cosf`, `SDL_PI_D`, `SDL_PI_F` in
`src/kit/ffi/sdl_runtime.nim`, one assertion each in your tests).
