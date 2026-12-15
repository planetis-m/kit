# kit

One import gives a [Nimony](https://github.com/nim-lang/nimony) program a
window, a renderer, input, audio, fonts, images, Dear ImGui widgets,
post-processing and debug draw. Each service starts its own C library on
first use (`openRender` calls `SDL_Init`, `openFont` calls `TTF_Init`), so a
program has no setup code. It started as a port of
[KIT](https://github.com/r-lyeh/kit) by r-lyeh.

![Debug draw: wireframe primitives, gizmos and 3D labels](docs/images/dd.jpg)

*`demos/demo11_dd.nim`: lines, boxes, spheres, cones, capsules, frustums,
gizmos and text placed in 3D, all drawn with the `dd` module.*

- **A window on screen in 17 lines**, the whole program [below](#example).
  `import kit` re-exports 21 service modules and every call reads without a
  module qualifier: `openRender`, `keyDown(Escape)`, `openFont`,
  `spk.play(snd)`.
- **Three system libraries, nothing else to install**: SDL3, SDL3_ttf and
  SDL3_net. Dear ImGui, MojoAL (OpenAL) and the decoders for WAV, Ogg Vorbis,
  MP3, FLAC, WebP and the stb_image formats are in `vendor/` and compile with
  your program. No Nim packages beyond the standard library.
- **A misspelt key is a compile error.** Keys, mouse buttons, gamepad buttons
  and axes are enums, so the type picks the device: `keyHeld(W)`,
  `mouseDown(Left)`, `gamepad(0).down(South)`. Options are sets
  (`set[WindowFlag]`), colours are `std/colors` `Color`, files are
  `std/paths` `Path`, durations are `std/times` `Duration`.
- **10,000 moving boxes, BVH rebuilt and every box collision-checked each
  frame**: 0.92 ms build, 6.56 ms check, 1.90 ms render
  (`demos/demo11_bvh.nim`, `-d:release`, Intel Core Ultra 5 225H).
- **Five modules have every index proven at compile time.** `ddcore`,
  `ddgizmo`, `language`, `private/inputstate` and `private/trace` compile under
  `{.feature: "staticContracts".}`, so they run no bounds checks.
- **Public procs don't raise.** A failure returns `false`, `0`, `""` or an
  invalid handle and logs one line.
- **Not a layer that hides SDL.** `import kit/sdl` gives the raw SDL3,
  SDL3_ttf and SDL3_net bindings and `kit/ffi/cimgui` the raw Dear ImGui
  ones; `renderHandle()` and `windowHandle()` return the SDL pointers kit
  uses.

## Install

Requires `nimony` on PATH and the system SDL3, SDL3_ttf and SDL3_net
development packages.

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

The window cycles through hues until Escape or close. The `echo` comment is
the output on the machine that built this README; yours prints the versions
it linked.

### Widgets and input

A settings window with a slider, a colour picker and a toast. Closing the
window clears `Open`; Space or the gamepad's south button sets it again.

```nim
import std/syncio
import kit

{.feature: "assumeSync".}  # this program keeps its state in globals

var open: set[UiFlag] = {Open}
var speed: float32 = 0.5
var tint = rgb(211, 45, 77)  # a std/colors Color

proc panel(ev: Event) =
  if ev.init:
    if not openRender(1280, 720, area = 0.75):
      quitApp(QuitFailure)
    openImGui()
  let sdlEvent = ev.emit
  if sdlEvent != nil:
    discard imguiEvent(sdlEvent)  # Dear ImGui sees the event first
  if ev.tick > 0:
    if keyDown(Space) or gamepad(0).down(South):
      open.incl Open  # closing the window removed the flag; bring it back
    clearRender(tint)
    beginImGui()
    if window("Settings", open):
      discard slider("speed", speed)
      discard color3("tint", tint)
      if button("notify"):
        notify("kit", "speed is " & $speed)
      windowEnd()
    finishImGui()
    presentRender()
  if ev.kind == Quit:
    quitApp(QuitSuccess)
  if ev.quit:
    closeImGui()

syncio.quit runApp(panel, "panel")
```

| | |
|---|---|
| ![Dear ImGui with kit's windows](docs/images/imgui.jpg) | ![Input panels](docs/images/input.jpg) |
| The Dear ImGui demo window, called through `kit/ffi/cimgui`, beside kit's own `ui` windows (`demos/demo06_imgui2.nim`). | Keyboard, mouse, gamepad, touch and gesture state (`demos/demo07_input.nim`). |

![10,000 boxes in a BVH](docs/images/bvh.jpg)

*`demos/demo11_bvh.nim`, with the timings quoted above on screen.*

## Demos and tests

`demos/` has 19 programs, from an empty window to positional audio, a webcam
texture, post-processing passes and the two debug-draw scenes above. The
runners build each demo in debug and release and run it for 3 seconds on
SDL's dummy video and audio drivers.

```sh
sh demos/run.sh [name ...]    # 00_entrypoints … 04_webcam, 08_font
sh demos/run2.sh [name ...]   # 06_imgui1 … 10_sprite
sh demos/run3.sh [name ...]   # 11_dd, 11_bvh
sh tests/run.sh               # every tests/t*.nim, debug and release
sh tests/run.sh tcolor        # one test
```

## Docs

Each module in `src/kit/` opens with a description of its service.
`docs/DESIGN.md` has the module table and the rules the API follows;
`docs/STYLE.md` has the naming and number-type rules.

## License

The vendored code is covered by `vendor/LICENSES.md`.
