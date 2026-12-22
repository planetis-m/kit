# kit

A game toolkit for [Nimony](https://github.com/nim-lang/nimony) in one
`import kit`: windows and rendering, keyboard, mouse, gamepad, touch and
gestures, positional audio, fonts with CJK and emoji fallback, images,
webcams, Dear ImGui, GPU post-processing and 3D debug draw.

![Debug draw: wireframe primitives, gizmos and 3D labels](docs/images/dd.jpg)

## Why KIT

[KIT](https://github.com/r-lyeh/kit) by r-lyeh has a tiny vocabulary where
every call does one thing: `openRender`, `keyDown(Escape)`, `openFont`,
`spk.play(snd)`. There is no engine to learn and no init code: each service
starts its C library on first use. It is a thin layer over SDL3, Dear ImGui
and OpenAL, small enough to read in an afternoon, and made for jams, tools
and small games, where your code should be the game and nothing else.

## Why Nimony

Nimony keeps that brevity and adds types and proofs:

- It reads like a script and compiles to C. Dear ImGui, MojoAL and the image
  and audio decoders are vendored and build with your program in one
  command: no CMake, no build step.
- Mistakes are compile errors. Keys and buttons are enums, so
  `keyDown(Escpae)` doesn't compile; colours are `Color`, files `Path`,
  durations `Duration`.
- Bounds are proven, not checked. Debug draw, gizmos and input state compile
  under `staticContracts`: the compiler proves every index, so the hot loops
  run without bounds checks.

KIT's few words, with Nimony catching your mistakes before the game runs.

## Install

Needs `nimony` on PATH and the SDL3, SDL3_ttf and SDL3_net development
packages. Nothing else.

```sh
git clone https://github.com/planetis-m/kit
nimony c -r -p:kit/src hello.nim
```

## Example

```nim
import std/[paths, syncio]
import kit

{.feature: "assumeSync".}

var music: Sound
var speaker: Speaker

proc game(ev: Event) {.raises.} =
  case ev
  of Init:
    openRender(640, 480, area = 0.75)
    music = openSound(path("music.ogg"))
    speaker = openSpeaker()
  of Tick:
    let hue = mousePosition().x / 640 * 255
    clearRender(hsvColor(hue, 160, 230))
    presentRender()
    if mouseDown(Left):
      speaker.play(music)
  else:
    discard

quit runApp(game, "hello")
```

| | |
|---|---|
| ![Dear ImGui with kit's windows](docs/images/imgui.jpg) | ![Input panels](docs/images/input.jpg) |
| Dear ImGui beside kit's own `ui` widgets | Keyboard, mouse, gamepad, touch and gestures |

![10,000 boxes in a BVH](docs/images/bvh.jpg)

*10,000 moving boxes: BVH rebuilt in 0.92 ms and every box collision-checked
in 6.56 ms, each frame, in a release build.*

![glTF viewer](docs/images/gltf.jpg)

*A glTF viewer with physically based materials and image-based lighting.*

More in `demos/`: 20 programs, from an empty window to positional audio,
post-processing and the scenes above. Raw SDL3 and Dear ImGui bindings are
one import away: `kit/sdl`, `kit/ffi/cimgui`.

## License

MIT-0 (`LICENSE`). Vendored code: `vendor/LICENSES.md`. Demo assets:
`demos/art/LICENSES.md`.
