# Morton BVH: kit (Nimony) vs C + raylib

Compares `demos/demo11_bvh.nim` (kit/Nimony) with `bench/raylib_bvh/bvh.c`,
the same program written in C and drawn with raylib. Both run on the same
machine, same session, on the real display.

## Build and run

Kit release build (the demo's default mode is unchanged; `--bench` is the
opt-in benchmark mode):

```sh
nimony c -d:release --nimcache:nimcache/a7-raylib -p:src \
  -o:nimcache/a7-raylib/demo11_bvh demos/demo11_bvh.nim
nimcache/a7-raylib/demo11_bvh --bench
```

Raylib build (clones raylib tag `6.2` into `nimcache/a7-raylib/raylib` if
missing, builds it static Release with raylib's SDL desktop backend against
the system SDL3 found through `pkg-config sdl3`, then builds `bvh.c`):

```sh
sh bench/raylib_bvh/build.sh
bench/raylib_bvh/bvh
```

The raylib build uses `PLATFORM=PLATFORM_DESKTOP_SDL` with
`-DUSING_SDL3_PACKAGE`; the SDL backend supplies windowing/input/OpenGL
context while raylib's OpenGL renderer still draws the 3D scene. Nimony's C
backend also uses GCC. Its build manifest in the nimcache shows that
`-d:release` compiles the generated C with:
`-Wno-attributes -fwrapv -fno-math-errno -Wno-stringop-overflow -O3
-Wno-builtin-declaration-mismatch -pthread` (plus kit-specific defines and
include paths). `bvh.c` is compiled with the same applicable flags:
`-O3 -fwrapv -fno-math-errno -Wno-attributes -Wno-stringop-overflow
-Wno-builtin-declaration-mismatch -pthread`. The raylib library stays on
its own Release Makefile build.

## Scale, DPI and framing

Both programs print their frame-1 sizes and projection:

Kit:

```text
frame 1 window: 1280x720
frame 1 output: 1280x720 logical=1280x720 mode=2
frame 1 projection: fovy=60.0 aspect=1.0 near=0.1 far=1000.0
frame 1 camera: pos=(5.0,4.0,5.0) target=(0.0,0.0,0.0) up=(0.0,1.0,0.0)
```

raylib:

```text
frame 1 window: 1280x720
frame 1 output: 1280x720 highdpi=0
frame 1 projection: fovy=60.0 aspect=1.0 near=0.1 far=1000.0
frame 1 camera: pos=(5.0,4.0,5.0) target=(0.0,0.0,0.0) up=(0.0,1.0,0.0)
```

Both therefore render 1280×720 pixels with the same camera and projection.
kit's dd `createContext()` initializes its projection with `aspect = 1` and
the demo never calls `viewportSize()`/`cameraState()`, so dd keeps fovy 60°
vertical with a 1:1 aspect, near 0.1, far 1000. The raylib port uses
`Camera3D.fovy` for the vertical 60° field of view and overrides the
projection after `BeginMode3D` via `rlSetMatrixProjection` with the same
matrix (aspect 1, near 0.1, far 1000), so the boxes have the same scale and
placement. Neither uses raylib's HighDPI flag (`highdpi=0`).

Frame-1 screenshots are saved before presenting/swapping:

- `nimcache/a7-raylib/kit_frame1.png`
- `nimcache/a7-raylib/raylib_frame1.png`

Both are 1280×720 RGBA PNGs. Comparing the rendered edge pixels (excluding
the HUD) shows the two frames line up within 1 pixel.

## Benchmark protocol

- Fixed 1280×720 window, vsync off in both.
- 60 warm-up frames, then 600 measured frames; exit after printing stats.
- Monotonic clock (`clock_gettime(CLOCK_MONOTONIC)` equivalent in both).
- Same phase boundaries:
  - **build**: sort the Morton-coded boxes and build the flat BVH.
  - **check**: run the recursive AABB collision query for every box and
    count the colliding boxes.
  - **render**: clear, draw the box edges and the HUD, and present the frame.
  - **whole frame**: box motion update, BVH build, collision query, flag
    counting, FPS update, render and present.
- Frame 1 checks, identical in both:
  - `frame 1 collisions: 3439`
  - `frame 1 draw: boxes=5462 (full=5461 partial=1) edges=65536`
- Equal render work: kit's dd keeps the first `DdLineCapacity = 65536`
  submitted lines per frame. With 12 edges per box that is all 12 edges of
  boxes 0..5460 (5,461 full boxes, 65,532 edges) plus the first four edges
  of box 5461 (the bottom-face edges in `ddcore.aabb` order), for 65,536
  edges across 5,462 boxes. The raylib port draws exactly the same set:
  `DrawCubeWires` for the 5,461 full boxes, then `DrawLine3D` for those same
  four partial-box edges. Simulation, BVH build and collision checks still
  process all 10,000 boxes in both.
- Three runs of each binary were run alternating
  (kit, raylib, kit, raylib, kit, raylib). The table is the median of the
  three per-run medians (each per-run median is over its 600 measured frames).

## Results (ms)

| phase | kit (Nimony) | C + raylib |
|---|---:|---:|
| BVH build | 0.701 | 0.616 |
| collision check | 5.457 | 5.828 |
| render (draw + present) | 2.564 | 2.700 |
| whole frame | 8.732 | 9.174 |

Per-run medians (build / check / render / frame, ms):

| run | kit | raylib |
|---|---|---|
| 1 | 0.7099 / 5.3708 / 2.4555 / 8.5554 | 0.6009 / 5.6760 / 2.6408 / 8.9398 |
| 2 | 0.7008 / 5.4570 / 2.5693 / 8.7318 | 0.6259 / 6.0282 / 2.8633 / 9.5727 |
| 3 | 0.7009 / 5.4839 / 2.5635 / 8.7416 | 0.6162 / 5.8280 / 2.6996 / 9.1742 |

## What matches

- 10,000 boxes, same box sizes, positions, velocities, motion bounds and
  seed/generator: Nimony's default `std/random` xoroshiro128+ state
  (`initRand(0x69B4C98C)`) and the same nine `frand()` calls per box in the
  same order.
- Same 30-bit Morton code, same stable iterative merge sort (including the
  per-frame temporary buffer), same flat BVH node pool and same recursive
  collision traversal on all boxes.
- Same submitted edge set, order and capacity cutoff: 65,536 edges over
  5,462 boxes (5,461 full + 1 partial).
- Same 1280×720 output pixels, camera, vertical fovy 60°, aspect 1, near 0.1,
  far 1000, and the same frame framing (verified by the frame-1 screenshots).
- Same HUD stats and same green/red collision colours.
- Same `--bench` semantics: without `--bench`, `demo11_bvh.nim` keeps its
  original window area, vsync setting, interactive loop and HUD.

## What differs

- **Renderer:** kit's dd projects and clips each edge in software, sets a
  2D draw colour and calls `SDL_RenderLine` per line through SDL's 2D
  renderer before `SDL_RenderPresent`. raylib batches the wireframe lines
  through its OpenGL renderer (`BeginMode3D` + `DrawCubeWires` for full
  boxes and four `DrawLine3D` calls for the partial box) for GPU transform,
  clipping and depth testing, with the buffer swap in `EndDrawing`. Both use
  SDL3 for windowing, but kit renders through SDL's 2D renderer while raylib
  renders through OpenGL.
- **Line cap:** kit's dd silently drops lines after
  `DdLineCapacity = 65536` per frame. The raylib port reproduces that cutoff
  exactly (5,461 full boxes + 4 edges of box 5461), instead of drawing all
  10,000 boxes; the remaining boxes still participate in the simulation,
  BVH and collision query.
- **HUD text:** kit uses SDL's built-in debug font (`SDL_RenderDebugText`);
  raylib uses its default bitmap font.
- **Event polling:** kit's SDL main-callback loop polls SDL events outside
  the demo `Tick`; raylib's `EndDrawing` polls input events inside the
  measured render phase.
- **Compiler/runtime:** both use GCC with the same release optimization
  flags where applicable, but Nimony's generated C also carries its release
  runtime checks, and raylib's library is built separately with its Release
  Makefile flags.
