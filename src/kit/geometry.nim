## What games calculate with: numbers between others, vectors, quaternions for turns,
## and matrices.
## The vectors themselves and their operators are in `types`.
##
## Angles are in radians, but for the field of view. Turns are right-handed.
## Matrices are column-major and stand left of what they change: `a * b` does `b`
## first, then `a`.

{.feature: "staticContracts".}

import std/math
import kit/types
export types

type
  Mat4* = object
    m*: array[4, array[4, float32]]   # column-major

const FullTurn: float32 = 6.28318530717959

# -----------------------------------------------------------------------------
# Numbers

func mix*(a, b, share: float32): float32 {.inline.} = a + (b - a) * share
  ## `a` at 0, `b` at 1, and on the line through them otherwise.

func fraction*(x: float32): float32 {.inline.} = x - floor(x)

func smooth*(t: float32): float32 =
  ## From 0 to 1, slow at both ends.
  let c = clamp(t, 0, 1)
  result = c * c * (3 - 2 * c)

func smoother*(t: float32): float32 {.inline.} =
  ## The same, with no acceleration at the ends either.
  let c = clamp(t, 0, 1)
  result = c * c * c * (c * (6 * c - 15) + 10)

func wrap*(x, length: float32): float32 {.inline.} =
  ## `x` on a clock that starts anew every `length`.
  x - length * floor(x / length)

func wrapAngle*(a: float32): float32 {.inline.} =
  ## The same angle between -pi and pi.
  a - FullTurn * floor(a / FullTurn + 0.5)

func softCap*(x, cap: float32): float32 {.inline.} =
  ## `x` where it is small, never past `cap` either way.
  let share = x / cap
  let square = share * share
  result = x / sqrt(sqrt(1 + square * square))

func softMax*(x, floor, blend: float32): float32 {.inline.} =
  ## The larger of the two, rounded where they are close: 0.7 `blend` more
  ## where they meet, nothing 4 `blend` away.
  let width = blend * 4.16
  let near = max(0'f32, 1 - abs(x - floor) / width)
  result = max(x, floor) + near * near * near * width * (1'f32 / 6)

func softMin*(x, ceiling, blend: float32): float32 {.inline.} = -softMax(-x, -ceiling, blend)
  ## The smaller of the two, rounded the same way.

# -----------------------------------------------------------------------------
# Vectors

proc dot*(a, b: Vec2): float32 {.inline.} =
  result = a.x * b.x + a.y * b.y

proc dot*(a, b: Vec3): float32 {.inline.} =
  result = a.x * b.x + a.y * b.y + a.z * b.z

proc length*(a: Vec2): float32 {.inline.} =
  result = sqrt(dot(a, a))

proc length*(a: Vec3): float32 {.inline.} =
  result = sqrt(dot(a, a))

proc cross*(a, b: Vec3): Vec3 {.inline.} =
  result = Vec3(
    x: a.y * b.z - a.z * b.y,
    y: a.z * b.x - a.x * b.z,
    z: a.x * b.y - a.y * b.x)

proc normalize*(a: Vec3): Vec3 {.inline.} =
  result = a / length(a)

proc safeNormalize*(v, fallback: Vec3; threshold: float32): Vec3 {.inline.} =
  let l = length(v)
  if l < threshold:
    result = fallback
  else:
    result = v / l

proc distance*(a, b: Vec2): float32 {.inline.} = length(a - b)
proc distance*(a, b: Vec3): float32 {.inline.} = length(a - b)

proc mix*(a, b: Vec2; share: float32): Vec2 {.inline.} = a + (b - a) * share
  ## `a` at 0, `b` at 1, and on the line through them otherwise.
proc mix*(a, b: Vec3; share: float32): Vec3 {.inline.} = a + (b - a) * share
proc mix*(a, b: Vec4; share: float32): Vec4 {.inline.} = a + (b - a) * share

proc rotate*(p, about: Vec2; angle: float32): Vec2 =
  ## `p` after a turn from x towards y: clockwise where y goes down.
  result = p
  if angle != 0:
    let way = p - about
    let (c, s) = (cos(angle), sin(angle))
    result = about + vec2(way.x * c - way.y * s, way.x * s + way.y * c)

# -----------------------------------------------------------------------------
# Quaternions: turns that mix

const QuatIdentity* = Quat(x: 0, y: 0, z: 0, w: 1)

proc dot*(a, b: Quat): float32 {.inline.} =
  result = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w

proc `-`*(q: Quat): Quat {.inline.} = Quat(x: -q.x, y: -q.y, z: -q.z, w: -q.w)
  ## The same turn, come to the other way round.

proc inverse*(q: Quat): Quat {.inline.} = Quat(x: -q.x, y: -q.y, z: -q.z, w: q.w)
  ## Of a quaternion of length 1.

proc normalize*(q: Quat): Quat =
  ## No turn when `q` is zero.
  let size = sqrt(dot(q, q))
  result = if size == 0: QuatIdentity
    else: Quat(x: q.x / size, y: q.y / size, z: q.z / size, w: q.w / size)

proc `*`*(a, b: Quat): Quat =
  ## `b` first, then `a`.
  Quat(x: a.x * b.w + a.w * b.x + a.y * b.z - a.z * b.y,
    y: a.y * b.w + a.w * b.y + a.z * b.x - a.x * b.z,
    z: a.z * b.w + a.w * b.z + a.x * b.y - a.y * b.x,
    w: a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z)

proc `*`*(q: Quat; v: Vec3): Vec3 =
  ## `v`, turned.
  let axis = vec3(q.x, q.y, q.z)
  let side = cross(axis, v) * 2
  result = v + side * q.w + cross(axis, side)

proc rotation*(axis: Vec3; angle: float32): Quat =
  ## A turn about a unit axis.
  let s = sin(angle / 2)
  result = Quat(x: axis.x * s, y: axis.y * s, z: axis.z * s, w: cos(angle / 2))

proc rotationBetween*(a, b: Vec3): Quat =
  ## The shortest turn that takes one unit vector to another.
  let w = dot(a, b) + 1
  if w < 1e-6:
    result = if abs(a.x) > abs(a.z): Quat(x: -a.y, y: a.x, z: 0, w: 0)
      else: Quat(x: 0, y: -a.z, z: a.y, w: 0)
  else:
    let c = cross(a, b)
    result = Quat(x: c.x, y: c.y, z: c.z, w: w)
  result = normalize(result)

proc nlerp*(a, b: Quat; share: float32): Quat {.inline.} =
  ## Part of the way from one turn to another, the shorter way round. Faster than
  ## `slerp`, and not quite even in speed when they are far apart.
  let to = if dot(a, b) < 0: -share else: share
  let keep = 1 - share
  result = normalize(Quat(x: a.x * keep + b.x * to, y: a.y * keep + b.y * to,
    z: a.z * keep + b.z * to, w: a.w * keep + b.w * to))

proc slerp*(a, b: Quat; share: float32): Quat =
  ## Part of the way from one turn to another, the shorter way round, at an even
  ## speed.
  var to = b
  var along = dot(a, b)
  if along < 0:
    to = -b
    along = -along
  var (keep, take) = (1 - share, share)
  if along < 0.9995:
    let angle = arccos(along)
    let s = sin(angle)
    keep = sin(keep * angle) / s
    take = sin(take * angle) / s
  result = normalize(Quat(x: a.x * keep + to.x * take, y: a.y * keep + to.y * take,
    z: a.z * keep + to.z * take, w: a.w * keep + to.w * take))

# -----------------------------------------------------------------------------
# Matrices

proc zeroMat4(): Mat4 =
  result = Mat4(m: default(array[4, array[4, float32]]))

const Mat4Identity* = Mat4(m: [[1'f32, 0, 0, 0], [0, 1, 0, 0],
  [0, 0, 1, 0], [0, 0, 0, 1]])

proc `*`*(m: Mat4; v: Vec4): Vec4 {.inline.} =
  result = Vec4(
    x: m.m[0][0] * v.x + m.m[1][0] * v.y + m.m[2][0] * v.z + m.m[3][0] * v.w,
    y: m.m[0][1] * v.x + m.m[1][1] * v.y + m.m[2][1] * v.z + m.m[3][1] * v.w,
    z: m.m[0][2] * v.x + m.m[1][2] * v.y + m.m[2][2] * v.z + m.m[3][2] * v.w,
    w: m.m[0][3] * v.x + m.m[1][3] * v.y + m.m[2][3] * v.z + m.m[3][3] * v.w)

proc `*`*(a, b: Mat4): Mat4 {.inline.} =
  var r = zeroMat4()
  for c in 0..<4:
    for row in 0..<4:
      for k in 0..<4:
        r.m[c][row] += a.m[k][row] * b.m[c][k]
  result = r

proc transformPoint*(m: Mat4; p: Vec3): Vec3 {.inline.} =
  ## Where `m` puts a point. Not for projections, which need the `w`.
  result = vec3(m.m[0][0] * p.x + m.m[1][0] * p.y + m.m[2][0] * p.z + m.m[3][0],
    m.m[0][1] * p.x + m.m[1][1] * p.y + m.m[2][1] * p.z + m.m[3][1],
    m.m[0][2] * p.x + m.m[1][2] * p.y + m.m[2][2] * p.z + m.m[3][2])

proc transformVector*(m: Mat4; v: Vec3): Vec3 {.inline.} =
  ## The same for a direction, which moving doesn't change.
  result = vec3(m.m[0][0] * v.x + m.m[1][0] * v.y + m.m[2][0] * v.z,
    m.m[0][1] * v.x + m.m[1][1] * v.y + m.m[2][1] * v.z,
    m.m[0][2] * v.x + m.m[1][2] * v.y + m.m[2][2] * v.z)

proc translation*(by: Vec3): Mat4 =
  Mat4(m: [[1'f32, 0, 0, 0], [0'f32, 1, 0, 0], [0'f32, 0, 1, 0],
    [by.x, by.y, by.z, 1'f32]])

proc scaling*(by: Vec3): Mat4 =
  Mat4(m: [[by.x, 0, 0, 0], [0'f32, by.y, 0, 0], [0'f32, 0, by.z, 0],
    [0'f32, 0, 0, 1]])

proc mat4*(q: Quat): Mat4 =
  ## The turn `q`, of length 1.
  let (x, y, z) = (q.x * 2, q.y * 2, q.z * 2)
  result = Mat4(m: [
    [1 - q.y * y - q.z * z, q.x * y + q.w * z, q.x * z - q.w * y, 0],
    [q.x * y - q.w * z, 1 - q.x * x - q.z * z, q.y * z + q.w * x, 0],
    [q.x * z + q.w * y, q.y * z - q.w * x, 1 - q.x * x - q.y * y, 0],
    [0'f32, 0, 0, 1]])

proc transpose*(a: Mat4): Mat4 =
  result = zeroMat4()
  for c in 0..<4:
    for row in 0..<4: result.m[c][row] = a.m[row][c]

proc inverse*(a: Mat4): Mat4 =
  ## What undoes `a`; all zeros when nothing can.
  let m = a.m
  # Determinants of the 2 by 2 blocks in the first two columns, then the last two.
  let a0 = m[0][0] * m[1][1] - m[0][1] * m[1][0]
  let a1 = m[0][0] * m[1][2] - m[0][2] * m[1][0]
  let a2 = m[0][0] * m[1][3] - m[0][3] * m[1][0]
  let a3 = m[0][1] * m[1][2] - m[0][2] * m[1][1]
  let a4 = m[0][1] * m[1][3] - m[0][3] * m[1][1]
  let a5 = m[0][2] * m[1][3] - m[0][3] * m[1][2]
  let b0 = m[2][0] * m[3][1] - m[2][1] * m[3][0]
  let b1 = m[2][0] * m[3][2] - m[2][2] * m[3][0]
  let b2 = m[2][0] * m[3][3] - m[2][3] * m[3][0]
  let b3 = m[2][1] * m[3][2] - m[2][2] * m[3][1]
  let b4 = m[2][1] * m[3][3] - m[2][3] * m[3][1]
  let b5 = m[2][2] * m[3][3] - m[2][3] * m[3][2]
  let size = a0 * b5 - a1 * b4 + a2 * b3 + a3 * b2 - a4 * b1 + a5 * b0
  let k = if size != 0: 1 / size else: 0'f32
  result = Mat4(m: [
    [(m[1][1] * b5 - m[1][2] * b4 + m[1][3] * b3) * k,
      (m[0][2] * b4 - m[0][1] * b5 - m[0][3] * b3) * k,
      (m[3][1] * a5 - m[3][2] * a4 + m[3][3] * a3) * k,
      (m[2][2] * a4 - m[2][1] * a5 - m[2][3] * a3) * k],
    [(m[1][2] * b2 - m[1][0] * b5 - m[1][3] * b1) * k,
      (m[0][0] * b5 - m[0][2] * b2 + m[0][3] * b1) * k,
      (m[3][2] * a2 - m[3][0] * a5 - m[3][3] * a1) * k,
      (m[2][0] * a5 - m[2][2] * a2 + m[2][3] * a1) * k],
    [(m[1][0] * b4 - m[1][1] * b2 + m[1][3] * b0) * k,
      (m[0][1] * b2 - m[0][0] * b4 - m[0][3] * b0) * k,
      (m[3][0] * a4 - m[3][1] * a2 + m[3][3] * a0) * k,
      (m[2][1] * a2 - m[2][0] * a4 - m[2][3] * a0) * k],
    [(m[1][1] * b1 - m[1][0] * b3 - m[1][2] * b0) * k,
      (m[0][0] * b3 - m[0][1] * b1 + m[0][2] * b0) * k,
      (m[3][1] * a1 - m[3][0] * a3 - m[3][2] * a0) * k,
      (m[2][0] * a3 - m[2][1] * a1 + m[2][2] * a0) * k]])

# -----------------------------------------------------------------------------
# Cameras

proc lookAt*(eye, target, up: Vec3): Mat4 =
  ## From the world to a camera that looks along its -z.
  let f = safeNormalize(target - eye, vec3(0, 1, 0), 1e-8)
  let r = safeNormalize(cross(f, up), vec3(0, 1, 0), 1e-8)
  let u = cross(r, f)
  var m = zeroMat4()
  m.m[0][0] = r.x
  m.m[1][0] = r.y
  m.m[2][0] = r.z
  m.m[0][1] = u.x
  m.m[1][1] = u.y
  m.m[2][1] = u.z
  m.m[0][2] = -f.x
  m.m[1][2] = -f.y
  m.m[2][2] = -f.z
  m.m[3][0] = -dot(r, eye)
  m.m[3][1] = -dot(u, eye)
  m.m[3][2] = dot(f, eye)
  m.m[3][3] = 1
  result = m

proc perspective*(fovYDeg, aspect, nearZ, farZ: float32): Mat4 =
  ## With depth from -1 to 1, as OpenGL and `dd` have it.
  let f = 1 / tan(degToRad(fovYDeg) * 0.5)
  var m = zeroMat4()
  m.m[0][0] = f / aspect
  m.m[1][1] = f
  m.m[2][2] = (farZ + nearZ) / (nearZ - farZ)
  m.m[2][3] = -1
  m.m[3][2] = (2 * farZ * nearZ) / (nearZ - farZ)
  result = m

proc gpuPerspective*(fovYDeg, aspect, nearZ, farZ: float32): Mat4 =
  ## The same with depth from 0 to 1, as SDL's GPU API has it.
  let f = 1 / tan(degToRad(fovYDeg) * 0.5)
  let depth = farZ / (nearZ - farZ)
  result = Mat4(m: [[f / aspect, 0, 0, 0], [0'f32, f, 0, 0],
    [0'f32, 0, depth, -1], [0'f32, 0, depth * nearZ, 0]])
