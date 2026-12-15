# Task card: a1-vendor (no build or run dependency on ../kit)

You are `a1-vendor`. Read `AGENTS.md`, `docs/STYLE.md` and the skills
`nim-c-bindings` and `nim-testing`. The KIT checkout at
`/home/ageralis/Projects/kit` is read-only; after this task nothing in this
repo may refer to it.

## Goal

The library and the demos must build and run from this repo alone. Today:

- `src/kit/ffi/vendor.nim` defines `KitDir = "/home/ageralis/Projects/kit"`,
  and `src/kit/ffi/{stb,al,sdl_gesture,cimgui}.nim` compile C from
  `src/kit/ffi/c/` with `-I`/`-idirafter` into `KitDir/3rd`, `KitDir/kits/kit.al`
  and `KitDir` (for `kit/kit.*.h`), and `cimgui.nim` uses
  `header: "<" & KitDir & "/3rd/hey_imgui.h>"`.
- `demos/run*.sh` run each demo with `../kit` as the working directory so
  it finds `demos/art/…` and `demos/res/…` there.

SDL3, SDL3_ttf and SDL3_net come from the system (`-lSDL3` …); keep that.

## Deliverable

1. Create `vendor/` at the repo root. Copy into it **only** the files the
   build actually includes, keeping the include paths the C sources use
   (e.g. `vendor/3rd/hey_imgui.h`, `vendor/3rd_stb_image.h` or whatever
   layout makes the existing `#include` lines resolve). Find the exact set
   with the compiler (`gcc -M`/`-MM` on each `src/kit/ffi/c/*` file with the
   current flags, or `nimony c` with `--verbose`), including transitive
   includes such as `kit/kit.common.h`, cimgui sources and `kits/kit.al`
   headers. Don't copy what isn't included (no SDL3 headers, no demos).
   Add `vendor/LICENSES.md` listing each vendored file's origin and license
   (KIT's `LICENSE.μ` is permissive; check each 3rd-party header's own
   license comment).
2. Replace `KitDir` with a path relative to the source (e.g.
   `currentSourcePath()`-based or `{.passC: "-I" & ….}` from a const computed
   from the module's directory); delete `vendor.nim` if nothing needs it.
   No absolute paths.
3. Copy into this repo's `demos/art/` and `demos/res/` only the asset files
   that demos and tests reference (grep the string literals; the list today
   includes `demos/art/Cursor_1.png`, `tray.png`, `tada.wav`, the `.ogg`
   tracks, `demos/art/fonts/*` used, `demos/art/fx/*.spv`, `demos/res/*.ttf`).
   Add the asset licenses to `vendor/LICENSES.md` (or `demos/art/LICENSES.md`)
   where KIT documents them.
4. `demos/run.sh`, `run2.sh`, `run3.sh`: run from this repo's root; delete
   `KIT_ROOT` and every `../kit` lookup. Keep their pass/fail rules.
5. `grep -rn "Projects/kit\b\|Projects/kit/\|\.\./kit\|KitDir\|KIT_ROOT" src demos vendor`
   must find nothing.

Don't touch `tests/tddcore.nim`, `tests/tddgizmo.nim`, `tests/c/`,
`tests/diff/`, `tools/kitref/`, `tests/tspike_compile.nim` (another agent
replaces the KIT comparisons there at the same time), or `docs/`.

## You own

`vendor/`, `src/kit/ffi/`, `demos/` (scripts and assets; demo `.nim` files
only for asset paths if needed), `.gitignore` if needed.

## Rules

Natural code, no workarounds; a Nimony problem gets `# GAP: …` and a note
in the report. Use `--nimcache:nimcache/a1-vendor`. To prove independence,
also build once with the KIT checkout hidden from the compiler: make sure no
flag or include resolves into `/home/ageralis/Projects/kit` (e.g. check
`gcc -M` output and the nimcache's compile commands). Then run
`sh tests/run.sh` (it must pass except tests that need the KIT C glue:
`tddcore`, `tddgizmo`, `tspike_compile`; list any other failure) and all
three `demos/run*.sh`. Don't commit.

## Report

Vendored files with sizes and licenses, copied assets, how the include path
is computed, commands and results, anything that still needs ../kit.
