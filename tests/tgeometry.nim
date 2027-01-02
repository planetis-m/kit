import std/[assertions, math, syncio]
import kit/geometry

const Quarter = float32(PI / 2)

proc near(a, b: float32): bool = abs(a - b) < 1e-5
proc near(a, b: Vec3): bool = near(a.x, b.x) and near(a.y, b.y) and near(a.z, b.z)
proc near(a, b: Mat4): bool =
  result = true
  for c in 0..<4:
    for r in 0..<4:
      if not near(a.m[c][r], b.m[c][r]): result = false

let (right, up, back) = (vec3(1, 0, 0), vec3(0, 1, 0), vec3(0, 0, 1))
let some = vec3(0.3, -2, 1.5)

block numbers:
  assert mix(2'f32, 4, 0.25) == 2.5
  assert fraction(-0.25) == 0.75
  assert smooth(-1) == 0 and smooth(0.5) == 0.5 and smooth(2) == 1
  assert smoother(-1) == 0 and smoother(0.5) == 0.5 and smoother(2) == 1
  assert smoother(0.1) < smooth(0.1)
  assert wrap(-1, 24) == 23 and wrap(25, 24) == 1
  assert near(wrapAngle(3 * Quarter), -Quarter) and near(wrapAngle(Quarter), Quarter)
  assert near(softCap(0.01, 1), 0.01) and softCap(50, 1) <= 1 and softCap(-50, 1) >= -1
  assert softMax(5, 1, 0.1) == 5 and softMax(1, 1, 0.1) > 1
  assert softMin(1, 5, 0.1) == 1 and softMin(1, 1, 0.1) < 1

block vectors:
  assert dot(vec2(1, 2), vec2(3, 4)) == 11
  assert length(vec2(3, 4)) == 5
  assert distance(vec2(1, 1), vec2(4, 5)) == 5
  assert distance(vec3(1, 1, 1), vec3(1, 4, 5)) == 5
  assert near(cross(right, up), back)
  assert near(mix(right, up, 0.25), vec3(0.75, 0.25, 0))
  assert mix(vec2(0, 2), vec2(4, 4), 0.5).x == 2
  assert mix(vec4(0, 0, 0, 0), vec4(1, 2, 3, 4), 0.5).w == 2
  assert vec4(some, 7).w == 7 and near(xyz(vec4(some, 7)), some)
  let turned = rotate(vec2(3, 1), vec2(2, 1), Quarter)
  assert near(turned.x, 2) and near(turned.y, 2)
  let still = rotate(vec2(0.1, 0.2), vec2(5, 7), 0)
  assert still.x == 0.1'f32 and still.y == 0.2'f32

block quaternions:
  # Right-handed: about y, z goes to x.
  assert near(rotation(up, Quarter) * back, right)
  assert near(QuatIdentity * some, some)
  let (a, b) = (rotation(up, 0.7), rotation(right, -1.1))
  assert near((a * b) * some, a * (b * some))
  assert near(inverse(a) * (a * some), some)
  assert near((-a) * some, a * some)
  assert near(rotationBetween(right, up) * right, up)
  for way in [right, up, back]:
    assert near(rotationBetween(way, -way) * way, -way)
    assert near(rotationBetween(way, way) * some, some)
  let none = normalize(Quat(x: 0, y: 0, z: 0, w: 0))
  assert none.w == 1 and none.x == 0

  # Halfway is half the angle, also from the other sign of the same turn.
  let half = rotation(up, 0.35)
  for share in [slerp(QuatIdentity, a, 0.5), nlerp(QuatIdentity, a, 0.5),
      slerp(QuatIdentity, -a, 0.5), nlerp(QuatIdentity, -a, 0.5)]:
    assert near(share * some, half * some)
  assert near(slerp(a, b, 0) * some, a * some)
  assert near(slerp(a, b, 1) * some, b * some)
  assert near(slerp(QuatIdentity, rotation(up, 2), 0.25) * some,
    rotation(up, 0.5) * some)

block matrices:
  let q = rotation(normalize(vec3(1, 2, -1)), 0.9)
  assert near(transformVector(mat4(q), some), q * some)
  let m = translation(vec3(4, 5, 6)) * mat4(q) * scaling(vec3(2, 3, 0.5))
  let there = q * vec3(some.x * 2, some.y * 3, some.z * 0.5)
  assert near(transformVector(m, some), there)
  assert near(transformPoint(m, some), there + vec3(4, 5, 6))
  assert near(xyz(m * vec4(some, 1)), transformPoint(m, some))
  assert near(m * inverse(m), Mat4Identity)
  assert near(inverse(m) * m, Mat4Identity)
  assert near(inverse(mat4(q)), transpose(mat4(q)))
  assert transpose(translation(some)).m[1][3] == some.y
  assert near(inverse(scaling(vec3(1, 0, 1))), scaling(vec3(0, 0, 0)) *
    Mat4(m: default(array[4, array[4, float32]])))

block cameras:
  let view = lookAt(vec3(0, 0, 5), vec3(0, 0, 0), up)
  assert near(transformPoint(view, vec3(0, 0, 0)), vec3(0, 0, -5))
  # What is nearest and farthest gets the ends of the depth range.
  proc depthAt(m: Mat4; z: float32): float32 =
    let p = m * vec4(0, 0, z, 1)
    result = p.z / p.w
  let (gl, gpu) = (perspective(60, 1.5, 1, 100), gpuPerspective(60, 1.5, 1, 100))
  assert near(depthAt(gl, -1), -1) and near(depthAt(gl, -100), 1)
  assert near(depthAt(gpu, -1), 0) and near(depthAt(gpu, -100), 1)
  assert near(gl.m[0][0], gpu.m[0][0]) and near(gl.m[1][1], gpu.m[1][1])
  let both = gpu * view
  let p = both * vec4(some, 1)
  let home = inverse(both) * p
  assert abs(home.x / home.w - some.x) < 1e-3
  assert abs(home.z / home.w - some.z) < 1e-3

echo "ok"
