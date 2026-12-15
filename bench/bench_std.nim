## Benchmark of std/vectors' Vec3[float32].

import std/[broadcast, math, syncio, vectors]
import bench_common

proc kernelChainShort(a, b, c: openArray[Vec3[float32]];
    s: openArray[float32]): float32 =
  var cx: float32 = 0
  var cy: float32 = 0
  var cz: float32 = 0
  for i in 0 ..< Count:
    let a0 = a[i]
    let b0 = b[i]
    let c0 = c[i]
    let r = a0 + b0 *! s[i] - c0
    cx += r.x
    cy += r.y
    cz += r.z
  result = cx + cy + cz

proc kernelChainLong(a, b, c, d: openArray[Vec3[float32]];
    s, t: openArray[float32]): float32 =
  var cx: float32 = 0
  var cy: float32 = 0
  var cz: float32 = 0
  for i in 0 ..< Count:
    let a0 = a[i]
    let b0 = b[i]
    let c0 = c[i]
    let d0 = d[i]
    let r = a0 + b0 *! s[i] + c0 *! t[i] - d0
    cx += r.x
    cy += r.y
    cz += r.z
  result = cx + cy + cz

proc kernelDot(a, b: openArray[Vec3[float32]]): float32 =
  var total: float32 = 0
  for i in 0 ..< Count:
    let a0 = a[i]
    let b0 = b[i]
    total += dot(a0, b0)
  result = total

proc kernelCross(a, b: openArray[Vec3[float32]]): float32 =
  var cx: float32 = 0
  var cy: float32 = 0
  var cz: float32 = 0
  for i in 0 ..< Count:
    let a0 = a[i]
    let b0 = b[i]
    let r = cross(a0, b0)
    cx += r.x
    cy += r.y
    cz += r.z
  result = cx + cy + cz

proc kernelLength(a: openArray[Vec3[float32]]): float32 =
  var total: float32 = 0
  for i in 0 ..< Count:
    let a0 = a[i]
    total += length(a0)
  result = total

proc kernelNormalize(a: openArray[Vec3[float32]]): float32 =
  var cx: float32 = 0
  var cy: float32 = 0
  var cz: float32 = 0
  for i in 0 ..< Count:
    let a0 = a[i]
    let r = normalize(a0)
    cx += r.x
    cy += r.y
    cz += r.z
  result = cx + cy + cz

proc kernelLerp(a, b: openArray[Vec3[float32]];
    t: openArray[float32]): float32 =
  var cx: float32 = 0
  var cy: float32 = 0
  var cz: float32 = 0
  for i in 0 ..< Count:
    let a0 = a[i]
    let b0 = b[i]
    let r = lerp(a0, b0, t[i])
    cx += r.x
    cy += r.y
    cz += r.z
  result = cx + cy + cz

proc kernelMouseRay(fwd, right, up: openArray[Vec3[float32]];
    x, y: openArray[float32]): float32 =
  var cx: float32 = 0
  var cy: float32 = 0
  var cz: float32 = 0
  for i in 0 ..< Count:
    let fwd0 = fwd[i]
    let right0 = right[i]
    let up0 = up[i]
    let dir = fwd0 + (right0 *! x[i] + up0 *! y[i])
    let r = normalize(dir)
    cx += r.x
    cy += r.y
    cz += r.z
  result = cx + cy + cz

proc kernelSphereRing(center, right, up: openArray[Vec3[float32]];
    angle, radius: openArray[float32]): float32 =
  var cx: float32 = 0
  var cy: float32 = 0
  var cz: float32 = 0
  for i in 0 ..< Count:
    let center0 = center[i]
    let right0 = right[i]
    let up0 = up[i]
    let r = center0 + (right0 *! (cos(angle[i]) * radius[i]) +
      up0 *! (sin(angle[i]) * radius[i]))
    cx += r.x
    cy += r.y
    cz += r.z
  result = cx + cy + cz

proc main() =
  cpuWarmup()
  var a: array[Count, Vec3[float32]] = default(array[Count, Vec3[float32]])
  var b: array[Count, Vec3[float32]] = default(array[Count, Vec3[float32]])
  var c: array[Count, Vec3[float32]] = default(array[Count, Vec3[float32]])
  var d: array[Count, Vec3[float32]] = default(array[Count, Vec3[float32]])
  var s: array[Count, float32] = default(array[Count, float32])
  var t: array[Count, float32] = default(array[Count, float32])
  var x: array[Count, float32] = default(array[Count, float32])
  var y: array[Count, float32] = default(array[Count, float32])
  var angle: array[Count, float32] = default(array[Count, float32])
  var radius: array[Count, float32] = default(array[Count, float32])
  for i in 0 ..< Count:
    a[i] = vec3(component(i, 0), component(i, 1), component(i, 2))
    b[i] = vec3(component(i, 3), component(i, 4), component(i, 5))
    c[i] = vec3(component(i, 6), component(i, 7), component(i, 8))
    d[i] = vec3(component(i, 9), component(i, 10), component(i, 11))
    s[i] = component(i, 12)
    t[i] = component(i, 13)
    x[i] = mouseX(i)
    y[i] = mouseY(i)
    angle[i] = ringAngle(i)
    radius[i] = ringRadius(i)

  measureKernel("chain_short", Count, kernelChainShort(a, b, c, s))
  measureKernel("chain_long", Count, kernelChainLong(a, b, c, d, s, t))
  measureKernel("dot", Count, kernelDot(a, b))
  measureKernel("cross", Count, kernelCross(a, b))
  measureKernel("length", Count, kernelLength(a))
  measureKernel("normalize", Count, kernelNormalize(a))
  measureKernel("lerp", Count, kernelLerp(a, b, t))
  measureKernel("mouse_ray", Count, kernelMouseRay(a, b, c, x, y))
  measureKernel("sphere_ring", Count, kernelSphereRing(a, b, c, angle, radius))

main()
