## Port of KIT's `demos/_sprite.h`: tile coordinates and mesh sprite blits.

import kit/types
import mesh

proc tileNum*(at, cols, rows: int): Float2 =
  var index = at
  let num = cols * rows
  while index < 0:
    index += num
  # KIT bug: the loop condition is `at > num`, so `at == num` is not wrapped
  # and selects row `rows` outside the tile matrix.
  while index > num:
    index -= num
  result = float2(index mod cols, index div cols)

proc tileRect*(tile: int; w, h, px: float32): Float4 =
  let at = tileNum(tile, int(w / px), int(h / px))
  result = float4(at.x * px, at.y * px, px, px)

proc tileUv*(tile: int; w, h, px: float32): Float4 =
  var r = tileRect(tile, w, h, px)
  r.z += r.x
  r.w += r.y
  result = float4(r.x / w, r.y / h, r.z / w, r.w / h)

proc spriteBlit*(tex: uint32; pos, dim, anchor: Float2; tint: Float4;
    scale: float32; region: Float4) =
  var p = pos
  var d = dim
  d.x *= scale
  p.x -= anchor.x
  d.y *= scale
  p.y -= anchor.y
  mesh.clear()
  mesh.vertex(float2(p.x, p.y), tint, float2(region.x, region.y))
  mesh.vertex(float2(p.x + d.x, p.y), tint, float2(region.z, region.y))
  mesh.vertex(float2(p.x, p.y + d.y), tint, float2(region.x, region.w))
  mesh.vertex(float2(p.x + d.x, p.y + d.y), tint, float2(region.z, region.w))
  mesh.quad(0, 1, 2, 3)
  mesh.push(tex)

proc sprite*(tex: uint32; pos, dim, anchor: Float2; tint: Float4;
    scale: float32) =
  spriteBlit(tex, pos, dim, anchor, tint, scale, float4(0, 0, 1, 1))
