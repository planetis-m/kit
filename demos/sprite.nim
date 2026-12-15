## Port of KIT's `demos/_sprite.h`: tile coordinates and mesh sprite blits.

import kit/types
import mesh

proc tileNum*(at, cols, rows: int): Float2 =
  var index = at
  let num = cols * rows
  while index < 0:
    index += num
  # KIT uses `at > num`, leaving tile `num` unwrapped outside the matrix.
  while index >= num:
    index -= num
  result = float2(index mod cols, index div cols)

proc tileRect*(tile: int; w, h, px: float32): Float4 =
  let at = tileNum(tile, int(w / px), int(h / px))
  let topLeft = at * px
  result = float4(topLeft.x, topLeft.y, px, px)

proc tileUv*(tile: int; w, h, px: float32): Float4 =
  let r = tileRect(tile, w, h, px)
  let shifted = r + float4(0, 0, r.x, r.y)
  result = shifted / float4(w, h, w, h)

proc spriteBlit*(tex: uint32; pos, dim, anchor: Float2; tint: Float4;
    scale: float32; region: Float4) =
  var p = pos
  var d = dim
  d *= scale
  p -= anchor
  let endp = p + d
  mesh.clear()
  mesh.vertex(p, tint, float2(region.x, region.y))
  mesh.vertex(float2(endp.x, p.y), tint, float2(region.z, region.y))
  mesh.vertex(float2(p.x, endp.y), tint, float2(region.x, region.w))
  mesh.vertex(endp, tint, float2(region.z, region.w))
  mesh.quad(0, 1, 2, 3)
  mesh.push(tex)

proc sprite*(tex: uint32; pos, dim, anchor: Float2; tint: Float4;
    scale: float32) =
  spriteBlit(tex, pos, dim, anchor, tint, scale, float4(0, 0, 1, 1))
