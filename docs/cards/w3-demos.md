# Task card: w3-demos (Wave 3B, debug draw demos)

You are `w3-demos`, one of several agents porting KIT (a C game toolkit on
SDL3) to Nimony. Read `AGENTS.md`, then `docs/PORTING.md` (your brief; read
all of it, especially *Layer 4: dd, debugdraw* and the Gaps row about
`import kit/dd`), then the skills `nimony-porting`, `nimony-nim2-differences`,
`nim-style-guide`, `nim-testing`, `nimony-bug-reporting`,
`nimony-sso-strings`.

All services are committed; `import kit` plus `import kit/dd` (the Gaps row
explains why both) give everything. The Wave 1 demos in `demos/demo0*.nim`
and `demos/mesh.nim` show the house style: read two of them and
`demos/run.sh` first. Another agent (`w2-demos`) is writing `demo06`–`demo10`
and `run2.sh` right now: do not touch those.

## You own

- `demos/demo11_dd.nim`, `demos/demo11_bvh.nim`
- `demos/ddconsole.nim` (port of `demos/_dd_console.h`) and
  `demos/meshdemo.nim` (port of `demos/_mesh_demo.h`), if the demos use them
- `demos/run3.sh` (smoke runner, same rules as `demos/run.sh`)
- new files under `docs/bugs/`; rows appended to the Gaps table

## KIT source slice

`demos/11_dd.c`, `11_bvh.c`, `_dd_console.h`, `_mesh_demo.h` (and
`_mesh.h`, already ported as `demos/mesh.nim`).

## Deliverable

Line-for-line ports as in Waves 1–2: same entry points (`app.main(fn,
"<file>.c")`), same calls, same output, `syncio.quit app.run()` last.
Notes:

- `dd_x(...)` → `dd.x(...)` per the brief's mapping rules; printf-style
  `dd_label`/`dd_label3d` take a finished string (format with `&`/`$`).
- `_dd_console.h` declares its own `struct dd dd` (`dd.color`, `dd.text`);
  in Nim that name is taken by the `dd` module, so the console is the module
  `ddconsole` and those calls become `ddconsole.text(…)` /
  `dd.color(…)` (the latter is `dd_color`, already in `dd`). Say in your
  report how you mapped each.
- C varargs (`SDL_Log`, `igText`): `"%s"` plus a `cstring`, `cint` for C
  `int`. Never pass user text as the format.
- A missing binding: do not declare it yourself; mark
  `# MISSING BINDING: <name>`, skip that part, list it in your report.

## Acceptance

```sh
sh demos/run3.sh
```

Both demos build and run in debug and release under the dummy drivers
(still running at `timeout 3`, or exiting 0). Then run each once on the real
display (`DISPLAY=:0`, `WAYLAND_DISPLAY=wayland-0` are available):
`SDL_AUDIO_DRIVER=dummy timeout 5 <binary>` from the KIT root, and report
whether it stayed up 5 seconds without a crash or an SDL error line.

Depends on: Wave 3A (done). Budget: about 1,000 KIT lines.
