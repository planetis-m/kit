## KIT's debugdraw service (kits/kit.dd/kit.h): 24 one-line members that
## forward to the debug-draw core.

import kit/ddcore

proc aabb*(mn, mx: Vec3) =
  ddcore.aabb(mn, mx)

proc aabbCorners*(mn, mx: Vec3) =
  ddcore.aabbCorners(mn, mx)

proc axes*(origin, axisX, axisY, axisZ: Vec3; length: float32) =
  ddcore.axes(origin, axisX, axisY, axisZ, length)

proc boid*(position, dir: Vec3) =
  ddcore.boid(position, dir)

proc box*(center, half: Vec3) =
  ddcore.box(center, half)

proc camera*(position, forward, up: Vec3) =
  ddcore.camera(position, forward, up)

proc capsule*(base, tip: Vec3; radius: float32) =
  ddcore.capsule(base, tip, radius)

proc circle*(center, normal: Vec3; radius: float32; segments: int) =
  ddcore.circle(center, normal, radius, segments)

proc cone*(apex, baseCenter: Vec3; radius: float32; segments: int) =
  ddcore.cone(apex, baseCenter, radius, segments)

proc diamond*(center, up: Vec3; size: float32) =
  ddcore.diamond(center, up, size)

proc frustum*(invViewProj: Mat4) =
  ddcore.frustum(invViewProj)

proc grid*(center: Vec3; cellSize: float32; cells: int;
    majorColor, minorColor: Rgba; subdivisions: int) =
  ddcore.grid(center, cellSize, cells, majorColor, minorColor, subdivisions)

proc line*(a, b: Vec3) =
  ddcore.line(a, b)

proc lineDashed*(a, b: Vec3) =
  ddcore.lineDashed(a, b)

proc normal*(pos, normal: Vec3) =
  ddcore.normal(pos, normal)

proc obb*(center, axisX, axisY, axisZ: Vec3) =
  ddcore.obb(center, axisX, axisY, axisZ)

proc point*(p: Vec3; size: float32) =
  ddcore.point(p, size)

proc position*(pos: Vec3; radius: float32) =
  ddcore.position(pos, radius)

proc positionDir*(pos, dir: Vec3; radius: float32) =
  ddcore.positionDir(pos, dir, radius)

proc prism*(center: Vec3; radius, height: float32; normal: Vec3;
    segments: int) =
  ddcore.prism(center, radius, height, normal, segments)

proc ray*(origin, direction: Vec3; length: float32) =
  ddcore.ray(origin, direction, length)

proc sphere*(center: Vec3; radius: float32) =
  ddcore.sphere(center, radius)

proc sphereEx*(center: Vec3; radius: float32; segments: int) =
  ddcore.sphereEx(center, radius, segments)

proc triangle*(a, b, c: Vec3) =
  ddcore.triangle(a, b, c)
