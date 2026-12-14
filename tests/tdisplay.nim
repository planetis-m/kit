import std/[assertions, syncio]
import kit/ffi/sdl_core
import kit/[display, types]

block display_init:
  assert SDL_Init(SDL_INIT_VIDEO)

block display_queries:
  let n = display.count()
  assert n >= 1
  assert display.name(0).len >= 0
  assert display.width(0) > 0
  assert display.height(0) > 0
  assert display.bpp(0) > 0
  assert display.hz(0) >= 0.0'f32
  assert display.scale(0) > 0.0'f32
  assert display.dpi(0) == display.scale(0) * 160.0'f32
  let wa = display.workarea(0)
  assert wa.z >= 0.0'f32 and wa.w >= 0.0'f32

block display_index_rule:
  # 0 is the primary display; negative indices wrap by adding count, then
  # nonzero indices select ids[index % count].
  let n = display.count()
  assert n >= 1
  assert display.name(0) == display.name(-n)
  assert display.name(n) == display.name(2 * n)
  assert display.name(n + 1) == display.name(1)
  assert display.name(-n - 1) == display.name(n - 1)
  assert display.width(n) == display.width(2 * n)
  assert display.height(n + 1) == display.height(1)

SDL_Quit()
echo "ok"
