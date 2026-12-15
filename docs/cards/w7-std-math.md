# Task card: w7-std-math (SDL math to std/math)

You are `w7-std-math`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the first bullet
of *FFI rules* ("C math is `std/math`, not FFI": your rule), then the skills
`nim-style-guide` and `nimony-porting`.

## Problem

The port copied KIT's `SDL_sinf`/`SDL_cosf`/`SDL_sin`/`SDL_cos` calls and the
`SDL_PI_D`/`SDL_PI_F` constants through FFI. They are plain C math: use
`std/math` (`sin`, `cos`, `PI`). The lead already checked that `tddcore` and
`tddgizmo` stay bit-exact against KIT's C with `std/math` `sin`/`cos`.

## Deliverable

1. Replace every use with `std/math`, adding `import std/math` where missing:
   - `src/kit/ddcore.nim`, `src/kit/ddgizmo.nim`, `demos/demo11_dd.nim`:
     `SDL_sinf(x)` → `sin(x)`, `SDL_cosf(x)` → `cos(x)` (the float32
     overloads; the arguments are already float32 — check, and don't add
     conversions that weren't there).
   - `demos/demo01_loop.nim`: `SDL_sin` → `sin`, `SDL_PI_D` → `PI`.
2. Delete the now-unused bindings `SDL_PI_D`, `SDL_PI_F`, `SDL_sin`,
   `SDL_cos`, `SDL_sinf`, `SDL_cosf` from `src/kit/ffi/sdl_runtime.nim`,
   and the block in `tests/ttypes.nim` that tests them ("SDL math bindings
   used by the demos"). Drop `sdl_runtime` from an import list only if that
   file no longer uses anything from it.
3. Comments that quote KIT's C (`# C: SDL_cosf(t)`) stay as they are.
   `src/kit/random.nim`'s `SDL_clamp` is only named in a `# KIT bug` comment:
   leave it.
4. If you find any other C math reached through FFI (grep `src/kit/ffi/`
   for `sqrt`, `pow`, `floor`, `fabs`, `atan2`, `fmod` …), convert it the
   same way and list it.

No other edits, and no behaviour change beyond the documented ulp question.

## You own

- `src/kit/ddcore.nim`, `src/kit/ddgizmo.nim`, `src/kit/ffi/sdl_runtime.nim`
- `demos/demo11_dd.nim`, `demos/demo01_loop.nim`
- `tests/ttypes.nim`
- any other file only for item 4, listed in your report

## Rules

- Follow `nimony-porting`: natural code, no workarounds. If a differential
  test (`tddcore`, `tddgizmo`) now differs from KIT's C, don't switch back:
  mark `# GAP: …` at the call, add a row to the Gaps table in
  `docs/PORTING.md` next to the `ease` row, and report it with the failing
  output.
- If removing a binding breaks a file you don't own, report it.
- Use `--nimcache:nimcache/w7-std-math` (`-rel` for release). Don't commit.

## Acceptance

```sh
for t in tddcore tddgizmo ttypes; do
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w7-std-math -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w7-std-math-rel -p:src tests/$t.nim
done
for d in demo11_dd demo01_loop; do nimony c --nimcache:nimcache/w7-std-math -p:src demos/$d.nim; done
grep -rnE '\bSDL_(PI_[DF]|sinf?|cosf?)\b' --include=*.nim src demos tests   # no hits
```

Report: changes per file, anything found under item 4, any gaps, and the
commands above with their output.
