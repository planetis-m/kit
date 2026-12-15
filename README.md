# kit

A game and app toolkit for [Nimony](https://github.com/nim-lang/nimony):
windows, rendering, input, audio, fonts, images, Dear ImGui widgets,
post-processing and debug drawing over SDL3, SDL3_ttf, SDL3_net, Dear ImGui
(cimgui) and OpenAL (MojoAL). kit started as a port of
[KIT](https://github.com/r-lyeh/kit) by r-lyeh and keeps its vocabulary.

- One import, no module qualifiers: `import kit`, then `openRender`,
  `keyDown(Escape)`, `openFont`, `spk.play(snd)`.
- Values over flags: colours are `std/colors` `Color`, paths are `std/paths`
  `Path`, durations are `std/times` `Duration`, options are enums and sets.
- Public procs don't raise: a failure returns `false`, `0`, `""` or an
  invalid handle and logs one line.
- Raw SDL stays reachable: `import kit/sdl` for SDL3, `kit/ffi/cimgui` for
  Dear ImGui.

## Requirements

- `nimony` on PATH.
- System SDL3, SDL3_ttf and SDL3_net (headers and libraries). The other C
  dependencies (Dear ImGui, cimgui, MojoAL, the image and audio decoders)
  are vendored in `vendor/` and compiled with the program.

## Example

```nim
import std/syncio
import kit

proc game(ev: Event) =
  if ev.init:
    if not openRender(640, 480, area = 0.75):
      quitApp(QuitFailure)
    windowTitle("hello kit")
  if ev.tick > 0:
    if keyDown(Escape):
      quitApp(QuitSuccess)
    let hue = float32(ev.frame mod 256)    # colour channels are 0..255
    clearRender(hsvColor(hue, 160, 230))
    presentRender()
  if ev.kind == Quit:
    quitApp(QuitSuccess)

syncio.quit runApp(game, "hello")
```

```sh
nimony c -r -p:path/to/kit/src hello.nim
```

The window cycles through hues until Escape or close. More examples are in
`demos/`.

## Tests and demos

```sh
sh tests/run.sh               # every test, debug and release
sh tests/run.sh tcolor        # one test
sh demos/run.sh [name ...]    # build and smoke-run demos on the dummy drivers
```

Design and style rules for contributors: `docs/DESIGN.md`, `docs/STYLE.md`.

## License

See `vendor/LICENSES.md` for the licenses of the vendored code.
