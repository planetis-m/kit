## Port of KIT's `demos/_mesh.h` immediate geometry helper.

{.feature: "assumeSync".}

import kit/ffi/[sdl_core, sdl_video]
import kit/[render, texture, types]

var vertices: seq[SDL_Vertex] = @[]
var indices: seq[cint] = @[]

proc clear*() =
  vertices = @[]
  indices = @[]

proc vertex*(pos: Float2; col: Float4; uv: Float2) =
  vertices.add SDL_Vertex(
    position: SDL_FPoint(x: pos.x, y: pos.y),
    color: SDL_FColor(r: col.x, g: col.y, b: col.z, a: col.w),
    tex_coord: SDL_FPoint(x: uv.x, y: uv.y))

proc triangle*(a, b, c: int) =
  indices.add cint(a)
  indices.add cint(b)
  indices.add cint(c)

proc quad*(a, b, c, d: int) =
  triangle(a, b, c)
  triangle(b, c, d)

proc push*(textureId: uint32) =
  let cnt = vertices.len
  let idx = indices.len
  if cnt > 0:
    let tex = cast[nil ptr SDL_Texture](texture.handle(Texture(textureId)))
    if idx > 0:
      discard SDL_RenderGeometry(render.handle(), tex, addr vertices[0],
        cint(cnt), addr indices[0], cint(idx))
    else:
      discard SDL_RenderGeometry(render.handle(), tex, addr vertices[0],
        cint(cnt), nil, cint(idx))
