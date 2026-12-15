## Self-contained copy of the Vec3 type and operations from
## `src/kit/ddcore.nim` (with the avoidtemps plugin). No `kit` imports.

import std/math

type
  Vec3* {.plugin: "std/deps/avoidtemps".} = object
    x*, y*, z*: float32

proc vec3*(x, y, z: float32): Vec3 =
  result = Vec3(x: x, y: y, z: z)

proc `+=`*(a: var Vec3; b: Vec3) =
  a.x += b.x
  a.y += b.y
  a.z += b.z

proc `-=`*(a: var Vec3; b: Vec3) =
  a.x -= b.x
  a.y -= b.y
  a.z -= b.z

proc `*=`*(a: var Vec3; s: float32) =
  a.x *= s
  a.y *= s
  a.z *= s

proc `/=`*(a: var Vec3; s: float32) =
  a.x /= s
  a.y /= s
  a.z /= s

proc `+`*(a, b: Vec3): Vec3 =
  result = a
  result += b

proc `-`*(a, b: Vec3): Vec3 =
  result = a
  result -= b

proc `*`*(a: Vec3; s: float32): Vec3 =
  result = a
  result *= s

proc `*`*(s: float32; a: Vec3): Vec3 =
  result = a
  result *= s

proc `/`*(a: Vec3; s: float32): Vec3 =
  result = a
  result /= s

proc `-`*(a: Vec3): Vec3 =
  result = Vec3(x: -a.x, y: -a.y, z: -a.z)

proc dot*(a, b: Vec3): float32 =
  result = a.x * b.x + a.y * b.y + a.z * b.z

proc length*(a: Vec3): float32 =
  result = sqrt(dot(a, a))

proc cross*(a, b: Vec3): Vec3 =
  result = Vec3(
    x: a.y * b.z - a.z * b.y,
    y: a.z * b.x - a.x * b.z,
    z: a.x * b.y - a.y * b.x)

proc normalize*(a: Vec3): Vec3 =
  let l = length(a)
  if l < 1e-8:
    result = Vec3(x: 0, y: 1, z: 0)
  else:
    result = a * (1 / l)

proc lerp*(a, b: Vec3; t: float32): Vec3 =
  result = a + (b - a) * t
