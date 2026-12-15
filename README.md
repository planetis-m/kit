# kit

A game and app toolkit for [Nimony](https://github.com/nim-lang/nimony) over
SDL3, SDL3_ttf, SDL3_net, Dear ImGui (cimgui) and OpenAL (MojoAL): windows and
rendering, input, audio, images and textures, fonts, immediate-mode UI,
post-processing, debug draw, files, dialogs and platform queries. It started
as a port of [KIT](https://github.com/r-lyeh/kit) by r-lyeh.

- One import, no module qualifiers: `import kit`, then `openRender`,
  `keyDown(Escape)`, `openFont`, `spk.play(snd)`.
- Stdlib types in the API: colours are `std/colors` `Color`, files are
  `std/paths` `Path`, durations are `std/times` `Duration`, options are enums
  and sets (`flags: set[WindowFlag]`).
- Public procs don't raise: a failure returns `false`, `0`, `""` or an invalid
  handle and logs one line.
- Not a wrapper that hides SDL: `import kit/sdl` gives the raw SDL3, SDL3_ttf
  and SDL3_net bindings, `kit/ffi/cimgui` the raw Dear ImGui ones.

## Install

Requires `nimony` on PATH and the system SDL3, SDL3_ttf and SDL3_net
development packages. Dear ImGui, cimgui, MojoAL and the image and audio
decoders are vendored in `vendor/` and compiled with your program.

```sh
git clone https://github.com/planetis-m/kit
nimony c -r -p:kit/src hello.nim
```

## Example

```nim
import std/syncio
import kit

proc game(ev: Event) =
  if ev.init:
    echo kitBackends()  # SDL3-3.4.20 NET-3.2.0 TTF-3.2.2 AL-1.1 MOJOAL 2.9.9
    if not openRender(640, 480, area = 0.75):  # 640x480 logical units, window 75% of the screen
      quitApp(QuitFailure)
    windowTitle("hello kit")
  if ev.tick > 0:
    let hue = float32(ev.frame mod 256)  # colour channels are 0..255
    clearRender(hsvColor(hue, 160, 230))
    presentRender()
  if ev.kind == Quit or keyDown(Escape):
    quitApp(QuitSuccess)

syncio.quit runApp(game, "hello")
```

The window cycles through hues until Escape or close. `demos/` has one program
per service.

## Tests and demos

```sh
sh tests/run.sh               # every tests/t*.nim, debug and release
sh tests/run.sh tcolor        # one test
sh demos/run.sh [name ...]    # 00_entrypoints … 04_webcam, 08_font
sh demos/run2.sh [name ...]   # 06_imgui1 … 10_sprite
sh demos/run3.sh [name ...]   # 11_dd, 11_bvh
```

The demo runners build each demo in debug and release and run it for 3 seconds
on SDL's dummy video and audio drivers.

## Docs

Each module in `src/kit/` opens with a description of its service. Design and
style rules: `docs/DESIGN.md`, `docs/STYLE.md`.

## License

The vendored code is covered by `vendor/LICENSES.md`.
