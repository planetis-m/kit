## Golden test for ddcore and the dd re-export.
##
## Expected pixel hashes, stats, math values and glyph stroke counts were
## recorded from the reference C implementation on 2026-12-15. Pixel hashes
## depend on SDL's software renderer under the same driver settings as
## tests/run.sh: SDL_VIDEO_DRIVER=dummy and SDL_AUDIO_DRIVER=dummy.

import std/[assertions, colors, math, strutils, syncio]
import kit/sdl
import kit/[dd, ddcore]
import dd_render

{.feature: "assumeSync".}

const
  W = 256
  H = 256

type
  Backend {.pure.} = enum
    Nim
    Debug
  SceneProc = proc(b: Backend; now: float64) {.nimcall.}

var
  gRenderer: DdRenderer = DdRenderer()
  gNCtx: nil ptr Context = nil
  gLastStats = Stats()

# -----------------------------------------------------------------------------
# Backend-dispatching helpers

proc bSetCamera(b: Backend; cam: Camera) =
  case b
  of Nim, Debug: cameraState(cam)

proc bSetViewport(b: Backend; w, h: int) =
  case b
  of Nim, Debug: viewportSize(w, h)

proc bSetGroup(b: Backend; id: GroupId) =
  case b
  of Nim, Debug: selectGroup(id)

proc bSetGroupVisible(b: Backend; id: GroupId; visible: bool) =
  case b
  of Nim, Debug: groupVisible(id, visible)

proc bSetAllGroupsVisible(b: Backend; visible: bool) =
  case b
  of Nim, Debug: groupsVisible(visible)

proc bSetDepthFade(b: Backend; settings: DepthFade) =
  case b
  of Nim, Debug: depthFade(settings)

proc bEnableDepthFade(b: Backend; enable: bool) =
  case b
  of Nim, Debug: enableDepthFade(enable)

proc bSetStyle(b: Backend; style: Style) =
  case b
  of Nim, Debug: lineStyle(style)

proc bResetStyle(b: Backend) =
  case b
  of Nim, Debug: resetStyle()

proc bBeginFrame(b: Backend; now: float64; width, height: int) =
  case b
  of Nim, Debug: beginFrame(now, width, height)

proc bEndFrame(b: Backend) =
  case b
  of Nim, Debug: endFrame()

proc bColor(b: Backend; c: Color) =
  case b
  of Nim, Debug: color(c)

proc bPushColor(b: Backend; c: Color) =
  case b
  of Nim, Debug: pushColor(c)

proc bPopColors(b: Backend; num: int) =
  case b
  of Nim, Debug: popColors(num)

proc bClearTimed(b: Backend) =
  case b
  of Nim, Debug: clearTimed()

proc bLine(b: Backend; a, c: Vec3) =
  case b
  of Nim, Debug: line(a, c)

proc bLineDashed(b: Backend; a, c: Vec3) =
  case b
  of Nim, Debug: lineDashed(a, c)

proc bPoint(b: Backend; p: Vec3; size: float32) =
  case b
  of Nim, Debug: point(p, size)

proc bAabb(b: Backend; mn, mx: Vec3) =
  case b
  of Nim, Debug: aabb(mn, mx)

proc bAabbCorners(b: Backend; mn, mx: Vec3) =
  case b
  of Nim, Debug: aabbCorners(mn, mx)

proc bBox(b: Backend; center, half: Vec3) =
  case b
  of Nim, Debug: box(center, half)

proc bObb(b: Backend; center, axisX, axisY, axisZ: Vec3) =
  case b
  of Nim, Debug: obb(center, axisX, axisY, axisZ)

proc bSphere(b: Backend; center: Vec3; radius: float32) =
  case b
  of Nim, Debug: sphere(center, radius)

proc bSphereEx(b: Backend; center: Vec3; radius: float32; segments: int) =
  case b
  of Nim, Debug: sphereEx(center, radius, segments)

proc bCapsule(b: Backend; base, tip: Vec3; radius: float32) =
  case b
  of Nim, Debug: capsule(base, tip, radius)

proc bCone(b: Backend; apex, baseCenter: Vec3; radius: float32;
    segments: int) =
  case b
  of Nim, Debug: cone(apex, baseCenter, radius, segments)

proc bCircle(b: Backend; center, normal: Vec3; radius: float32;
    segments: int) =
  case b
  of Nim, Debug: circle(center, normal, radius, segments)

proc bRay(b: Backend; origin, direction: Vec3; length: float32) =
  case b
  of Nim, Debug: ray(origin, direction, length)

proc bFrustum(b: Backend; invViewProj: Mat4) =
  case b
  of Nim, Debug: frustum(invViewProj)

proc bTriangle(b: Backend; a, c, d: Vec3) =
  case b
  of Nim, Debug: triangle(a, c, d)

proc bNormal(b: Backend; pos, dir: Vec3) =
  case b
  of Nim, Debug: normal(pos, dir)

proc bAxes(b: Backend; origin, axisX, axisY, axisZ: Vec3; length: float32) =
  case b
  of Nim, Debug: axes(origin, axisX, axisY, axisZ, length)

proc bGrid(b: Backend; center: Vec3; cellSize: float32; cells: int;
    majorColor, minorColor: Color; subdivisions: int) =
  case b
  of Nim, Debug: grid(center, cellSize, cells, majorColor, minorColor,
      subdivisions)

proc bPrism(b: Backend; center: Vec3; radius, height: float32;
    normal: Vec3; segments: int) =
  case b
  of Nim, Debug: prism(center, radius, height, normal, segments)

proc bCamera(b: Backend; position, forward, up: Vec3) =
  case b
  of Nim, Debug: camera(position, forward, up)

proc bPosition(b: Backend; pos: Vec3; radius: float32) =
  case b
  of Nim, Debug: position(pos, radius)

proc bPositionDir(b: Backend; pos, dir: Vec3; radius: float32) =
  case b
  of Nim, Debug: positionDir(pos, dir, radius)

proc bBoid(b: Backend; pos, dir: Vec3) =
  case b
  of Nim, Debug: boid(pos, dir)

proc bDiamond(b: Backend; center, up: Vec3; size: float32) =
  case b
  of Nim, Debug: diamond(center, up, size)

proc bLineTimed(b: Backend; a, c: Vec3; lifetimeSeconds: float32) =
  case b
  of Nim, Debug: lineTimed(a, c, lifetimeSeconds)

proc bPointTimed(b: Backend; p: Vec3; size, lifetimeSeconds: float32) =
  case b
  of Nim, Debug: pointTimed(p, size, lifetimeSeconds)

proc bSphereTimed(b: Backend; center: Vec3; radius,
    lifetimeSeconds: float32) =
  case b
  of Nim, Debug: sphereTimed(center, radius, lifetimeSeconds)

proc bBoxTimed(b: Backend; center, half: Vec3; lifetimeSeconds: float32) =
  case b
  of Nim, Debug: boxTimed(center, half, lifetimeSeconds)

proc bRayTimed(b: Backend; origin, dir: Vec3; length,
    lifetimeSeconds: float32) =
  case b
  of Nim, Debug: rayTimed(origin, dir, length, lifetimeSeconds)

proc bLabel(b: Backend; pos: Vec3; s: string) =
  case b
  of Nim, Debug: label(pos, s)

proc bLabelTimed(b: Backend; pos: Vec3; lifetimeSeconds: float32; s: string) =
  case b
  of Nim, Debug: labelTimed(pos, lifetimeSeconds, s)

proc bLabel3d(b: Backend; pos: Vec3; scale: float32; s: string) =
  case b
  of Nim, Debug: label3d(pos, scale, s)

proc bLabel3dTimed(b: Backend; pos: Vec3; scale, lifetimeSeconds: float32;
    s: string) =
  case b
  of Nim, Debug: label3dTimed(pos, scale, lifetimeSeconds, s)

# -----------------------------------------------------------------------------
# Scenes

proc setupCommon(b: Backend) =
  let cam = Camera(
    position: Vec3(x: 5, y: 4, z: 5),
    target: Vec3(x: 0, y: 0, z: 0),
    up: Vec3(x: 0, y: 1, z: 0),
    fovY: 60, nearZ: 0.1, farZ: 1000)
  bSetCamera(b, cam)

proc defaultDepthFade(): DepthFade =
  result = DepthFade(enabled: false, fadeNear: 5, fadeFar: 200,
    minAlpha: 30)

proc scenePrimitives(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bSetStyle(b, Style())
  bSetDepthFade(b, defaultDepthFade())
  bEnableDepthFade(b, false)
  bSetAllGroupsVisible(b, true)
  bSetGroup(b, 0)

  bColor(b, DdWhite)
  bLine(b, vec3(-4, 0, 0), vec3(4, 0, 0))
  bLineDashed(b, vec3(-4, 0, 1),
    vec3(4, 0.5, 1))
  bColor(b, DdCyan)
  bPoint(b, vec3(0, 1, 0), 0.3)
  bColor(b, DdRed)
  bAabb(b, vec3(-3, 0, -2),
    vec3(-1, 2, 0))
  bColor(b, DdOrange)
  bAabbCorners(b, vec3(1, 0, -2),
    vec3(3, 2, 0))
  bColor(b, DdGreen)
  bBox(b, vec3(0, 1.5, 2),
    vec3(0.5, 0.5, 0.5))
  bObb(b, vec3(-2, 1, 2),
    vec3(1, 0, 0),
    vec3(0, 0.5, 0),
    vec3(0, 0, 0.7))
  bColor(b, DdYellow)
  bSphere(b, vec3(2, 1, 1), 0.6)
  bSphereEx(b, vec3(-1, 1, 4), 0.5, 12)
  bColor(b, DdLime)
  bCapsule(b, vec3(3, -0.5, 3),
    vec3(3, 1.5, 3), 0.4)
  bColor(b, DdBlue)
  bCone(b, vec3(0, 3, 0),
    vec3(0, 0, 0), 1, 12)
  bCircle(b, vec3(5, 0.01, -2),
    vec3(0, 1, 0), 1, 24)
  bColor(b, DdMagenta)
  bRay(b, vec3(0, 0.1, 0),
    vec3(1, 0.4, 1), 3)
  let fr = perspective(45, 1, 0.5, 20) * lookAt(vec3(8, 5, -4),
      vec3(0, 0, 0),
      vec3(0, 1, 0))
  bColor(b, DdPurple)
  bFrustum(b, fr)
  bColor(b, DdTurquoise)
  bTriangle(b, vec3(-3, 0.2, -3),
    vec3(-1, 0.2, -3),
    vec3(-2, 2, -3))
  bColor(b, DdWhite)
  bNormal(b, vec3(1, 0, 0),
    vec3(0, 1, 0))
  bAxes(b, vec3(0, 0, -4),
    vec3(1, 0, 0),
    vec3(0, 1, 0),
    vec3(0, 0, 1), 1.5)
  bGrid(b, vec3(0, 0, 0), 1, 4,
    rgb(100, 100, 100), rgb(50, 50, 50), 2)
  bColor(b, DdPurple)
  bPrism(b, vec3(4, 0, -4), 0.8, 0,
    vec3(0, 1, 0), 5)
  bColor(b, DdCyan)
  bPrism(b, vec3(6, 0, -4), 0.8, 0,
    vec3(0, 1, 0), 6)
  bColor(b, DdGreen)
  bPrism(b, vec3(5, 0, -6), 0.6, -1.5,
    vec3(0, 1, 0), 6)
  bColor(b, DdYellow2)
  bPrism(b, vec3(1, 0, -6), 0.6, 1,
    vec3(0, 1, 0), 6)
  bColor(b, DdOrange)
  bCamera(b, vec3(8, 5, -4),
    vec3(-8, -5, 4),
    vec3(0, 1, 0))
  bColor(b, rgba(255, 160, 80, 200))
  bPosition(b, vec3(-6, 3, 2), 0.6)
  bPositionDir(b, vec3(-8, -3, 2),
    vec3(1, 0, 0), 0.5)
  bColor(b, DdMagenta)
  bBoid(b, vec3(6, 0.1, 0),
    vec3(-1, 0, -0.5))
  bColor(b, DdCyan)
  bDiamond(b, vec3(-4, 1, -4),
    vec3(0, 1, 0), 0.4)

  bPushColor(b, DdRed)
  bLine(b, vec3(-4, 2, 0),
    vec3(-3, 2, 0))
  bColor(b, DdGreen)
  bLine(b, vec3(-4, 2.2, 0),
    vec3(-3, 2.2, 0))
  bPopColors(b, 1)
  bLine(b, vec3(-4, 2.4, 0),
    vec3(-3, 2.4, 0))
  bEndFrame(b)

proc sceneTimedDraw(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, DdYellow)
  bLineTimed(b, vec3(-3, 1, 0),
    vec3(3, 1, 0), 0.5)
  bLineTimed(b, vec3(-3, 1.5, 0),
    vec3(3, 1.5, 0), 0.2)
  bColor(b, DdCyan)
  bPointTimed(b, vec3(0, 2, 0), 0.4, 0.5)
  bColor(b, DdRed)
  bSphereTimed(b, vec3(1, 1, 0), 0.5, 0.5)
  bColor(b, DdGreen)
  bBoxTimed(b, vec3(-1, 1, 1),
    vec3(0.3, 0.3, 0.3), 0.5)
  bColor(b, DdBlue)
  bRayTimed(b, vec3(0, 0, 0),
    vec3(1, 0, 0), 2, 0.5)
  bColor(b, DdWhite)
  bLabelTimed(b, vec3(0, 2.5, 0), 0.5, "timed label")
  bLabelTimed(b, vec3(0, 2.8, 0), 0.2, "short timed")
  bColor(b, DdMagenta)
  bLabel3dTimed(b, vec3(1, 3, 0), 0.02, 0.5, "T3D")
  bColor(b, DdWhite)
  bLine(b, vec3(-2, 0, 0),
    vec3(2, 0, 0))
  bEndFrame(b)

proc sceneTimedMid(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, DdCyan)
  bLine(b, vec3(-2, -1, 0),
    vec3(2, -1, 0))
  bEndFrame(b)

proc sceneTimedExpire(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bEndFrame(b)

proc sceneTimedClear(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, DdWhite)
  bLineTimed(b, vec3(-2, 0, 0),
    vec3(2, 0, 0), 5)
  bLabelTimed(b, vec3(0, 1, 0), 5, "will clear")
  bClearTimed(b)
  bEndFrame(b)

proc sceneGroupsA(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bSetGroup(b, 0)
  bColor(b, DdWhite)
  bLine(b, vec3(-2, 0, 0),
    vec3(2, 0, 0))
  bSetGroup(b, 1)
  bColor(b, DdRed)
  bLine(b, vec3(-2, 1, 0),
    vec3(2, 1, 0))
  bLabel(b, vec3(0, 1.5, 0), "g1 label")
  bSetGroup(b, 2)
  bColor(b, DdGreen)
  bLine(b, vec3(-2, 2, 0),
    vec3(2, 2, 0))
  bSetGroup(b, 0)
  bSetGroupVisible(b, 1, false)
  bSetGroup(b, 1)
  bLine(b, vec3(-2, 1.2, 0),
    vec3(2, 1.2, 0))
  bSetGroup(b, 3)
  bColor(b, DdCyan)
  bLine(b, vec3(-2, 3, 0),
    vec3(2, 3, 0))
  bSetGroupVisible(b, 3, false)
  bSetGroup(b, 0)
  bEndFrame(b)

proc sceneGroupsAllOff(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bSetAllGroupsVisible(b, false)
  bSetGroup(b, 0)
  bColor(b, DdYellow)
  bLine(b, vec3(-2, 0.5, 0),
    vec3(2, 0.5, 0))
  bLabel(b, vec3(0, 0.8, 0), "hidden")
  bSetGroup(b, 2)
  bLine(b, vec3(-2, 2.5, 0),
    vec3(2, 2.5, 0))
  bSetGroup(b, 0)
  bEndFrame(b)

proc sceneGroupsRestore(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bSetAllGroupsVisible(b, true)
  bSetGroupVisible(b, 1, false)
  bSetGroup(b, 0)
  bColor(b, DdMagenta)
  bLine(b, vec3(-2, -0.5, 0),
    vec3(2, -0.5, 0))
  bSetGroup(b, 1)
  bLine(b, vec3(-2, 1, 0),
    vec3(2, 1, 0))
  bSetGroup(b, 4)
  bColor(b, DdWhite)
  bLine(b, vec3(-1, 1, 0),
    vec3(1, 1, 0))
  bSetGroup(b, 0)
  bEndFrame(b)

proc sceneDepthFade(b: Backend; now: float64) =
  setupCommon(b)
  bSetDepthFade(b, DepthFade(enabled: true, fadeNear: 2,
    fadeFar: 8, minAlpha: 30))
  bEnableDepthFade(b, true)
  bBeginFrame(b, now, W, H)
  bColor(b, DdWhite)
  bLine(b, vec3(-3, 0, 3),
    vec3(3, 0, 3))
  bLine(b, vec3(-4, 2, -8),
    vec3(4, 2, -8))
  bSphere(b, vec3(0, 1, 0), 0.5)
  bLabel(b, vec3(0, 1.5, 0), "fade label")
  bLabel(b, vec3(0, 3, -8), "far label")
  # KIT's timed labels skip depth fade; the port fades them like per-frame
  # labels, so timed-label fade is checked separately below.
  bEndFrame(b)

proc sceneDepthFadeZero(b: Backend; now: float64) =
  setupCommon(b)
  bSetDepthFade(b, DepthFade(enabled: true, fadeNear: 0,
    fadeFar: 1, minAlpha: 0))
  bEnableDepthFade(b, true)
  bBeginFrame(b, now, W, H)
  bColor(b, DdWhite)
  # Faded all the way to alpha 0: render_line returns before projecting.
  bLine(b, vec3(-4, 2, -8),
    vec3(4, 2, -8))
  bLabel(b, vec3(0, 3, -8), "gone")
  bEndFrame(b)

proc sceneDepthFadeOff(b: Backend; now: float64) =
  setupCommon(b)
  bEnableDepthFade(b, false)
  bBeginFrame(b, now, W, H)
  bColor(b, DdWhite)
  bLine(b, vec3(-4, 2, -8),
    vec3(4, 2, -8))
  bEndFrame(b)

proc sceneStyle(b: Backend; now: float64) =
  setupCommon(b)
  bEnableDepthFade(b, false)
  bBeginFrame(b, now, W, H)
  bSetStyle(b, Style(thickness: 3))
  bColor(b, DdRed)
  bLine(b, vec3(-4, 0, 0),
    vec3(4, 0, 0))
  bBox(b, vec3(0, 1, 0),
    vec3(0.5, 0.5, 0.5))
  bSetStyle(b, Style(stipple: DdStippleDash))
  bColor(b, DdCyan)
  bLine(b, vec3(-4, 1, 0),
    vec3(4, 1, 0))
  bBox(b, vec3(2, 2, 0),
    vec3(0.4, 0.4, 0.4))
  bSetStyle(b, Style(thickness: 2, stipple: DdStippleDot, stipplePx: 12,
    stippleSpeed: 8))
  bColor(b, DdYellow)
  bLine(b, vec3(-4, 2, 0),
    vec3(4, 2, 0))
  bSetStyle(b, Style(thickness: 4, stipple: DdStippleDashDot, stipplePx: 20,
    stippleSpeed: -6))
  bColor(b, DdMagenta)
  bCircle(b, vec3(0, 1, 1),
    vec3(0, 1, 0), 1, 16)
  bSetStyle(b, Style(thickness: 0, stipple: 0,
    stipplePx: 0, stippleSpeed: 0))
  bColor(b, DdWhite)
  bLine(b, vec3(-4, -1, 0),
    vec3(4, -1, 0))
  bLine(b, vec3(0, 0, 0),
    vec3(0.001, 0, 0))
  bResetStyle(b)
  bColor(b, DdGreen)
  bLine(b, vec3(-4, -2, 0),
    vec3(4, -2, 0))
  bEndFrame(b)

proc sceneText(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, DdYellow)
  bLabel(b, vec3(0, 1, 0), "hello dd label")
  bColor(b, DdCyan)
  bLabelTimed(b, vec3(0, 0, 0), 10,
    "timed hello")
  bColor(b, DdWhite)
  bLabel(b, vec3(0, 2, 0),
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!@$%^&*()_+-=[]{}|;:',.<>/?`~ more text to exceed one hundred twenty eight chars total and be truncated")
  bColor(b, DdLime)
  bLabel3d(b, vec3(-3, 3, 0), 0.02, "hello\ndd3d v5")
  bColor(b, DdWhite)
  let all = " !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~"
  assert all.len == 95
  var start = 0
  var row = 0
  while start < all.len:
    var endp = start + 16
    if endp > all.len:
      endp = all.len
    var chunk = ""
    var k = start
    while k < endp:
      chunk.add all[k]
      inc k
    bLabel3d(b, vec3(-4, 2 - float32(row) * 0.35, 0),
      0.015, chunk)
    start = endp
    inc row
  # KIT truncates 3D labels to 255 characters; the port draws the full string,
  # checked separately below.
  bLabel3dTimed(b, vec3(1, 3, 0), 0.01, 10,
    "timed 3d")
  bEndFrame(b)

proc sceneClipping(b: Backend; now: float64) =
  let cam = Camera(
    position: Vec3(x: 0, y: 0, z: 5),
    target: Vec3(x: 0, y: 0, z: 0),
    up: Vec3(x: 0, y: 1, z: 0),
    fovY: 60, nearZ: 0.5, farZ: 10)
  bSetCamera(b, cam)
  bBeginFrame(b, now, W, H)
  bColor(b, DdWhite)
  # Inside to inside.
  bLine(b, vec3(-1, -1, 0),
    vec3(1, 1, 0))
  # Crosses the near plane (one endpoint behind the camera).
  bLine(b, vec3(0, 0, 6),
    vec3(0, 0, 0))
  # Entirely behind the camera.
  bLine(b, vec3(-1, 0, 6),
    vec3(1, 0, 7))
  # Crosses the far plane.
  bLine(b, vec3(0, 0.5, 0),
    vec3(0, 0.5, -10))
  # Entirely beyond the far plane.
  bLine(b, vec3(-1, -0.5, -12),
    vec3(1, -0.5, -15))
  # Outside the right plane, both endpoints.
  bLine(b, vec3(100, 0, 0),
    vec3(120, 0, 0))
  # Crosses the right plane.
  bLine(b, vec3(100, 0, 0),
    vec3(0, 0, 0))
  # Outside the left/top planes.
  bLine(b, vec3(-100, 100, 0),
    vec3(-120, 120, 0))
  # Crosses near and right planes together.
  bLine(b, vec3(10, 0, 6),
    vec3(0, 0, 0))
  # Exactly on the near plane threshold.
  bLine(b, vec3(-1, 0, 4.5),
    vec3(1, 0, 4.5))
  bEndFrame(b)

proc sceneCapLines(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, DdRed)
  var i = 0
  while i < DdLineCapacity + 4:
    bLine(b, vec3(1000, 0, 0),
      vec3(1001, 0, 0))
    inc i
  bEndFrame(b)

proc sceneCapTimed(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, DdCyan)
  var i = 0
  while i < DdTimedCapacity + 4:
    bLineTimed(b, vec3(1000, 0, 0),
      vec3(1001, 0, 0), 10)
    inc i
  bEndFrame(b)

proc sceneCapLabels(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, DdWhite)
  var i = 0
  while i < DdLabelCapacity + 4:
    bLabel(b, vec3(0, 0, 0), "x")
    inc i
  bEndFrame(b)

proc sceneCapTimedLabels(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, DdWhite)
  var i = 0
  while i < DdTLabelCapacity + 4:
    bLabelTimed(b, vec3(0, 0, 0), 10, "y")
    inc i
  bEndFrame(b)


# -----------------------------------------------------------------------------
# Frame runner and golden comparison

type
  SceneGolden = object
    name: string
    linesSubmitted: int
    linesDrawn: int
    linesClipped: int
    linesCulled: int
    timedLinesActive: int
    labelsDrawn: int
    hash: uint64

const
  SceneGoldens: array[22, SceneGolden] = [
    SceneGolden(name: "primitives", linesSubmitted: 922, linesDrawn: 642, linesClipped: 0, linesCulled: 280, timedLinesActive: 0, labelsDrawn: 0, hash: 0x9ADC6610FB401487'u64),
    SceneGolden(name: "dd", linesSubmitted: 922, linesDrawn: 642, linesClipped: 0, linesCulled: 280, timedLinesActive: 0, labelsDrawn: 0, hash: 0x9ADC6610FB401487'u64),
    SceneGolden(name: "timed/draw", linesSubmitted: 1, linesDrawn: 155, linesClipped: 0, linesCulled: 0, timedLinesActive: 154, labelsDrawn: 2, hash: 0x607EDD2696B5365F'u64),
    SceneGolden(name: "timed/mid", linesSubmitted: 1, linesDrawn: 154, linesClipped: 0, linesCulled: 0, timedLinesActive: 153, labelsDrawn: 1, hash: 0xFFAB3D3E4E3E7BB5'u64),
    SceneGolden(name: "timed/expire", linesSubmitted: 0, linesDrawn: 0, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 0, hash: 0x53EB0CBE294A2325'u64),
    SceneGolden(name: "timed/clear", linesSubmitted: 0, linesDrawn: 0, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 0, hash: 0x53EB0CBE294A2325'u64),
    SceneGolden(name: "groups/a", linesSubmitted: 5, linesDrawn: 2, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 0, hash: 0x8155412C81B9B1A5'u64),
    SceneGolden(name: "groups/all-off", linesSubmitted: 2, linesDrawn: 0, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 0, hash: 0x53EB0CBE294A2325'u64),
    SceneGolden(name: "groups/restore", linesSubmitted: 3, linesDrawn: 2, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 0, hash: 0xEBBFD14E15B20C00'u64),
    SceneGolden(name: "depthFade/on", linesSubmitted: 98, linesDrawn: 98, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 2, hash: 0x9F1548E7842AE59D'u64),
    SceneGolden(name: "depthFade/zero", linesSubmitted: 1, linesDrawn: 0, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 0, hash: 0x53EB0CBE294A2325'u64),
    SceneGolden(name: "depthFade/off", linesSubmitted: 1, linesDrawn: 1, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 0, hash: 0x98EE09154EC872F2'u64),
    SceneGolden(name: "style/0", linesSubmitted: 46, linesDrawn: 46, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 0, hash: 0x81FC7FD2A88B8D77'u64),
    SceneGolden(name: "style/1", linesSubmitted: 46, linesDrawn: 46, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 0, hash: 0xB10ED59D0B94E3BB'u64),
    SceneGolden(name: "style/2", linesSubmitted: 46, linesDrawn: 46, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 0, hash: 0x822CA6278B78B18E'u64),
    SceneGolden(name: "text", linesSubmitted: 1027, linesDrawn: 1108, linesClipped: 0, linesCulled: 0, timedLinesActive: 81, labelsDrawn: 3, hash: 0x76F8749A0782724A'u64),
    SceneGolden(name: "boundaries", linesSubmitted: 36, linesDrawn: 35, linesClipped: 0, linesCulled: 1, timedLinesActive: 0, labelsDrawn: 5, hash: 0x4A479A2A3E5C5D85'u64),
    SceneGolden(name: "clipping", linesSubmitted: 10, linesDrawn: 6, linesClipped: 0, linesCulled: 4, timedLinesActive: 0, labelsDrawn: 0, hash: 0x8CAE386ABDC086AA'u64),
    SceneGolden(name: "capacity/lines", linesSubmitted: 65536, linesDrawn: 0, linesClipped: 0, linesCulled: 65536, timedLinesActive: 0, labelsDrawn: 0, hash: 0x53EB0CBE294A2325'u64),
    SceneGolden(name: "capacity/timed", linesSubmitted: 0, linesDrawn: 0, linesClipped: 0, linesCulled: 16384, timedLinesActive: 16384, labelsDrawn: 0, hash: 0x53EB0CBE294A2325'u64),
    SceneGolden(name: "capacity/labels", linesSubmitted: 0, linesDrawn: 0, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 1024, hash: 0xF8A5A1F0D1F65756'u64),
    SceneGolden(name: "capacity/timed-labels", linesSubmitted: 0, linesDrawn: 0, linesClipped: 0, linesCulled: 0, timedLinesActive: 0, labelsDrawn: 512, hash: 0x7A155537B93418E5'u64)
  ]

  Mat4IdentityBits: array[16, uint32] = [
    0x3F800000, 0x00000000, 0x00000000, 0x00000000, 0x00000000, 0x3F800000, 0x00000000, 0x00000000, 0x00000000, 0x00000000, 0x3F800000, 0x00000000, 0x00000000, 0x00000000, 0x00000000, 0x3F800000
  ]
  LookAtBits: array[4, array[16, uint32]] = [
    [0x3F3504F4, 0xBEB2416A'u32, 0x3F1D8E9E, 0x00000000, 0x00000000, 0x3F5ED1C4, 0x3EFC1764, 0x00000000, 0xBF3504F4'u32, 0xBEB2416A'u32, 0x3F1D8E9E, 0x00000000, 0x80000000'u32, 0x80000000'u32, 0xC101FC10'u32, 0x3F800000],
    [0xBEE4F92E'u32, 0xBEDF7482'u32, 0x3F47DD45, 0x00000000, 0x00000000, 0x3F5F7483, 0x3EF9D496, 0x00000000, 0xBF64F92E'u32, 0x3E5F7482, 0xBEC7DD45'u32, 0x00000000, 0x80000000'u32, 0xB4C00000'u32, 0xC123F383'u32, 0x3F800000],
    [0x3F800000, 0x00000000, 0x80000000'u32, 0x00000000, 0x80000000'u32, 0x3F800000, 0x80000000'u32, 0x00000000, 0x00000000, 0x00000000, 0x3F800000, 0x00000000, 0x80000000'u32, 0x80000000'u32, 0xC0A00000'u32, 0x3F800000],
    [0x3EF9FF08, 0x3F39412B, 0xBEF9BCCE'u32, 0x00000000, 0xBDCC1EFF'u32, 0x3F19FC82, 0x3F4AE967, 0x00000000, 0x3F5DF26B, 0xBEAD4314'u32, 0x3EBB4D9A, 0x00000000, 0xC004FA1E'u32, 0x3F6A9F00, 0xC072E8A4'u32, 0x3F800000]
  ]
  PerspectiveBits: array[4, array[16, uint32]] = [
    [0x3FDDB3D8, 0x00000000, 0x00000000, 0x00000000, 0x00000000, 0x3FDDB3D8, 0x00000000, 0x00000000, 0x00000000, 0x00000000, 0xBF80068D'u32, 0xBF800000'u32, 0x00000000, 0x00000000, 0xBE4CD20B'u32, 0x00000000],
    [0x3FADE642, 0x00000000, 0x00000000, 0x00000000, 0x00000000, 0x401A8279, 0x00000000, 0x00000000, 0x00000000, 0x00000000, 0xBF88D3DD'u32, 0xBF800000'u32, 0x00000000, 0x00000000, 0xBF8469EE'u32, 0x00000000],
    [0x40000000, 0x00000000, 0x00000000, 0x00000000, 0x00000000, 0x3F800000, 0x00000000, 0x00000000, 0x00000000, 0x00000000, 0xBF8295FB'u32, 0xBF800000'u32, 0x00000000, 0x00000000, 0xC0014AFD'u32, 0x00000000],
    [0x40332371, 0x00000000, 0x00000000, 0x00000000, 0x00000000, 0x406ED9EC, 0x00000000, 0x00000000, 0x00000000, 0x00000000, 0xBF800150'u32, 0xBF800000'u32, 0x00000000, 0x00000000, 0xBCA3D7E1'u32, 0x00000000]
  ]
  MulBits: array[16, uint32] = [
    0xBEDF2E76'u32, 0xBF41848F'u32, 0xBF47E780'u32, 0xBF47DD45'u32, 0x00000000, 0x3FC18490, 0xBEF9E15F'u32, 0xBEF9D496'u32, 0xBF5F2E76'u32, 0x3EC1848F, 0x3EC7E780, 0x3EC7DD45, 0x00000000, 0xB52646E2'u32, 0x4120C89F, 0x4123F383
  ]
  MulVecBits: array[4, array[4, uint32]] = [
    [0x00000000, 0xB52646E2'u32, 0x4120C89F, 0x4123F383],
    [0x400B7D09, 0x3F912368, 0x40E3DCBA, 0x40EA374E],
    [0xC08B7D0A'u32, 0x3FF1E5AE, 0x414004CB, 0x41432E16],
    [0xC0A762D8'u32, 0x41050B22, 0x417905CE, 0x417C2C2E]
  ]
  ProjectBits: array[5, array[4, uint32]] = [
    [0x00000000, 0x00000000, 0x40FD9EDE, 0x4101FC10],
    [0x409CC472, 0x408713BC, 0x4102C000, 0x4105EC6E],
    [0xC16B26AB'u32, 0xBE1A5FC0'u32, 0x40973020, 0x409D8EA0],
    [0x3DFAD3C0, 0x3D76FF00, 0xBE0DC8C0'u32, 0x3D7C1800],
    [0xBDFAD400'u32, 0xBD770000'u32, 0xBE85ED60'u32, 0xBD7C1700'u32]
  ]
  NdcBits: array[4, array[2, uint32]] = [
    [0x43000000, 0x43000000],
    [0x00000000, 0x43800000],
    [0x43800000, 0x00000000],
    [0x43200000, 0x43600000]
  ]

  GlyphStrokes: array[95, int] = [0, 5, 2, 4, 21, 26, 33, 6, 9, 9, 3, 2, 7, 1, 4, 1, 16, 3, 13, 14, 3, 16, 22, 2, 28, 22, 8, 11, 2, 2, 2, 17, 48, 3, 18, 17, 12, 4, 3, 19, 3, 1, 9, 3, 2, 4, 3, 20, 10, 21, 11, 19, 2, 9, 2, 4, 2, 3, 3, 4, 1, 4, 5, 1, 6, 14, 14, 13, 14, 16, 5, 19, 7, 5, 8, 3, 1, 13, 7, 16, 14, 14, 5, 16, 5, 7, 2, 4, 2, 6, 3, 34, 1, 34, 20]

proc pairBegin() =
  gNCtx = createContext(gRenderer.renderer)
  assert gNCtx != nil
  viewportSize(W, H)

proc pairEnd() =
  destroyContext(gNCtx)
  gNCtx = nil

proc goldenFor(name: string): SceneGolden =
  result = SceneGoldens[0]
  var found = false
  for entry in SceneGoldens:
    if entry.name == name:
      result = entry
      found = true
      break
  assert found, &("missing golden data for ", name)

proc pairStep(scene: SceneProc; name: string; now: float64;
    nimBackend = Nim) =
  let total = W * H * 4
  clearDdRenderer(gRenderer, 0, 0, 0, 255)
  scene(nimBackend, now)
  let stats = ctx.stats
  gLastStats = stats
  let pixels = readDdPixels(gRenderer)
  assert pixels.len == total
  let hash = pixelHash(pixels)
  let expected = goldenFor(name)
  assert stats.linesSubmitted == expected.linesSubmitted,
    &(name, " linesSubmitted=", stats.linesSubmitted,
      " expected=", expected.linesSubmitted)
  assert stats.linesDrawn == expected.linesDrawn,
    &(name, " linesDrawn=", stats.linesDrawn,
      " expected=", expected.linesDrawn)
  assert stats.linesClipped == expected.linesClipped,
    &(name, " linesClipped=", stats.linesClipped,
      " expected=", expected.linesClipped)
  assert stats.linesCulled == expected.linesCulled,
    &(name, " linesCulled=", stats.linesCulled,
      " expected=", expected.linesCulled)
  assert stats.timedLinesActive == expected.timedLinesActive,
    &(name, " timedLinesActive=", stats.timedLinesActive,
      " expected=", expected.timedLinesActive)
  assert stats.labelsDrawn == expected.labelsDrawn,
    &(name, " labelsDrawn=", stats.labelsDrawn,
      " expected=", expected.labelsDrawn)
  assert hash == expected.hash,
    &(name, " pixel hash=", toHex(hash), " expected=", toHex(expected.hash))
  if stats.linesDrawn > 0 or stats.labelsDrawn > 0:
    var nonBlack = 0
    for b in pixels:
      if b != 0:
        inc nonBlack
    assert nonBlack > 0, &(name, " drew no pixels")

# -----------------------------------------------------------------------------
# Math bit checks

proc closeEnough(a, b: float32): bool =
  let diff = abs(a - b)
  let scale = if abs(a) > abs(b): abs(a) else: abs(b)
  result = diff <= 1e-5 * scale or diff <= 1e-6

proc checkMatBits(name: string; expected: array[16, uint32];
    actual: Mat4) =
  for col in 0 ..< 4:
    for row in 0 ..< 4:
      let index = col * 4 + row
      let e = cast[float32](expected[index])
      let a = actual.m[col][row]
      assert closeEnough(e, a),
        &(name, " m[", col, "][", row, "] expected bits=",
          toHex(expected[index]), " actual bits=", toHex(cast[uint32](a)))

proc checkVecBits(name: string; expected: array[4, uint32];
    actual: Vec4) =
  let e = Vec4(x: cast[float32](expected[0]),
    y: cast[float32](expected[1]),
    z: cast[float32](expected[2]),
    w: cast[float32](expected[3]))
  assert closeEnough(e.x, actual.x),
    &(name, " x expected bits=", toHex(expected[0]),
      " actual bits=", toHex(cast[uint32](actual.x)))
  assert closeEnough(e.y, actual.y),
    &(name, " y expected bits=", toHex(expected[1]),
      " actual bits=", toHex(cast[uint32](actual.y)))
  assert closeEnough(e.z, actual.z),
    &(name, " z expected bits=", toHex(expected[2]),
      " actual bits=", toHex(cast[uint32](actual.z)))
  assert closeEnough(e.w, actual.w),
    &(name, " w expected bits=", toHex(expected[3]),
      " actual bits=", toHex(cast[uint32](actual.w)))

proc checkMath() =
  # w19: normalize divides by length; safeNormalize handles near-zero input
  let nv = normalize(vec3(3, 4, 0))
  assert closeEnough(nv.x, 0.6) and closeEnough(nv.y, 0.8) and nv.z == 0
  let zero = safeNormalize(Vec3(), vec3(0, 1, 0), 1e-8)
  assert zero.x == 0 and zero.y == 1 and zero.z == 0
  let tiny = safeNormalize(vec3(1e-9, 0, 0), vec3(0, 0, 1), 1e-8)
  assert tiny.x == 0 and tiny.y == 0 and tiny.z == 1
  let sn = safeNormalize(vec3(0, 3, 4), vec3(0, 0, 1), 1e-8)
  assert closeEnough(sn.x, 0) and closeEnough(sn.y, 0.6) and
    closeEnough(sn.z, 0.8)

  checkMatBits("Mat4Identity", Mat4IdentityBits, Mat4Identity)

  let eyes = [
    vec3(5, 4, 5),
    vec3(8, 5, -4),
    vec3(0, 0, 5),
    vec3(-1.5, 2.25, 3.5)]
  let targets = [
    vec3(0, 0, 0),
    vec3(0, 0, 0),
    vec3(0, 0, 0),
    vec3(0.5, -1, 2)]
  let ups = [
    vec3(0, 1, 0),
    vec3(0, 1, 0),
    vec3(0, 1, 0),
    vec3(0.20000000298023224, 0.9797959, 0)]
  for i in 0 ..< eyes.len:
    checkMatBits(&("lookAt/", i), LookAtBits[i],
      lookAt(eyes[i], targets[i], ups[i]))

  let fovs = [60'f32, 45, 90, 30]
  let aspects = [1'f32, 1.7770001, 0.5, 1.3333334]
  let nears = [0.1'f32, 0.5, 1, 0.01]
  let fars = [1000'f32, 15, 100, 500]
  for i in 0 ..< fovs.len:
    checkMatBits(&("perspective/", i), PerspectiveBits[i],
      perspective(fovs[i], aspects[i], nears[i], fars[i]))

  let la = lookAt(eyes[1], targets[1], ups[1])
  let pa = perspective(60, 1.7770001, 0.1, 1000)
  let nMul = pa * la
  checkMatBits("Mat4 * Mat4", MulBits, nMul)

  let vecs = [
    Vec4(x: 0, y: 0, z: 0, w: 1),
    Vec4(x: 1, y: 2, z: -3, w: 1),
    Vec4(x: 0, y: 0, z: 5, w: 1),
    Vec4(x: -4, y: 1.5, z: 8, w: 1)]
  for i in 0 ..< vecs.len:
    let nv = nMul * vecs[i]
    checkVecBits(&("Mat4 * Vec4/", i), MulVecBits[i], nv)

proc checkProjection(now: float64) =
  pairBegin()
  setupCommon(Nim)
  beginFrame(now, W, H)
  let points = [
    vec3(0, 0, 0),
    vec3(1, 2, -3),
    vec3(-4, 1.5, 8),
    vec3(5, 4, 4.9),
    vec3(5, 4, 5.1)]
  for i in 0 ..< points.len:
    let nv = projectPoint(points[i])
    checkVecBits(&("project/", i), ProjectBits[i], nv)
  let ndc = [
    [0'f32, 0],
    [-1, -1],
    [1, 1],
    [0.25, -0.75]]
  for i in 0 ..< ndc.len:
    let nv = ndcToScreen(ndc[i][0], ndc[i][1])
    assert cast[uint32](nv.x) == NdcBits[i][0],
      &("ndcToScreen/", i, " x expected bits=", toHex(NdcBits[i][0]),
        " actual bits=", toHex(cast[uint32](nv.x)))
    assert cast[uint32](nv.y) == NdcBits[i][1],
      &("ndcToScreen/", i, " y expected bits=", toHex(NdcBits[i][1]),
        " actual bits=", toHex(cast[uint32](nv.y)))
  pairEnd()

proc checkViewport() =
  let vp = viewportSize()
  assert vp.w == W and vp.h == H

proc checkTimedLabelFade() =
  pairBegin()
  viewportSize(W, H)
  let cam = Camera(
    position: Vec3(x: 5, y: 4, z: 5),
    target: Vec3(x: 0, y: 0, z: 0),
    up: Vec3(x: 0, y: 1, z: 0),
    fovY: 60, nearZ: 0.1, farZ: 1000)
  cameraState(cam)
  depthFade(DepthFade(enabled: true, fadeNear: 0, fadeFar: 1, minAlpha: 0))
  enableDepthFade(true)
  beginFrame(0, W, H)
  labelTimed(vec3(0, 0, -5), 10, "far timed")
  endFrame()
  assert ctx.stats.labelsDrawn == 0
  depthFade(DepthFade(enabled: true, fadeNear: 100, fadeFar: 200,
    minAlpha: 255))
  beginFrame(1, W, H)
  labelTimed(vec3(0, 0, -5), 10, "near timed")
  endFrame()
  assert ctx.stats.labelsDrawn >= 1
  clearTimed()
  pairEnd()

proc checkLongLabel3d() =
  pairBegin()
  setupCommon(Nim)
  var longStr = ""
  for i in 0 ..< 140:
    longStr.add "ab"
  beginFrame(0, W, H)
  label3d(vec3(0, 3.5, 0), 0.01, longStr)
  endFrame()
  let fullLines = ctx.stats.linesSubmitted
  var prefix = ""
  var i = 0
  while i < 255:
    prefix.add longStr[i]
    inc i
  beginFrame(1, W, H)
  label3d(vec3(0, 3.5, 0), 0.01, prefix)
  endFrame()
  let shortLines = ctx.stats.linesSubmitted
  assert fullLines > shortLines
  beginFrame(2, W, H)
  label3d(vec3(0, 3.5, 0), 0.01, "a\0b")
  endFrame()
  let nulLines = ctx.stats.linesSubmitted
  beginFrame(3, W, H)
  label3d(vec3(0, 3.5, 0), 0.01, "ab")
  endFrame()
  assert nulLines == ctx.stats.linesSubmitted
  pairEnd()

proc checkBoidVertical() =
  pairBegin()
  setupCommon(Nim)
  beginFrame(0, W, H)
  boid(vec3(0, 0, 0), vec3(0, 1, 0))
  assert ctx.lineCount == 4
  # fixed right vector is (1, 0, 0): left2 = back - rt * 0.5
  assert ctx.lines[0].b.x == -0.5
  assert ctx.lines[0].b.y == -0.25
  endFrame()
  pairEnd()

proc checkPrismSegments() =
  pairBegin()
  setupCommon(Nim)
  beginFrame(0, W, H)
  prism(vec3(0, 0, 0), 1, 0, vec3(0, 1, 0), 255)
  endFrame()
  let segs255 = ctx.stats.linesSubmitted
  beginFrame(1, W, H)
  prism(vec3(0, 0, 0), 1, 0, vec3(0, 1, 0), 300)
  endFrame()
  let segs300 = ctx.stats.linesSubmitted
  assert segs255 == 255
  assert segs300 == 300
  pairEnd()

# -----------------------------------------------------------------------------
# Loop boundaries: empty and one-element rings, labels at and past the length
# cap, the colour stack at both ends, every Hershey glyph.

const LabelLens = [0, 1, DdLabelMaxLen - 1, DdLabelMaxLen, 200]

proc letters(n: int): string =
  result = ""
  for i in 0 ..< n:
    result.add char(ord('a') + i mod 26)

proc sameVec(a, b: Vec3): bool =
  result = a.x == b.x and a.y == b.y and a.z == b.z

proc sceneBoundaries(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bPopColors(b, 3)  # nothing pushed: stays on the base colour
  bColor(b, DdYellow)
  for segs in 0 .. 3:
    let x = float32(segs) * 2 - 3
    bPrism(b, vec3(x, 0, 0), 0.8, 0, vec3(0, 1, 0), segs)
    bPrism(b, vec3(x, 0, 2), 0.8, 1, vec3(0, 1, 0), segs)
    bPrism(b, vec3(x, 0, -2), 0.8, -1, vec3(0, 1, 0), segs)
  bColor(b, DdCyan)
  var y: float32 = 3
  for n in LabelLens:
    bLabel(b, vec3(-3, y, 0), letters(n))
    y -= 0.3
  bEndFrame(b)

proc checkPrismRings() =
  pairBegin()
  setupCommon(Nim)
  beginFrame(0, W, H)
  for segs in 0 .. 3:
    let base = ctx.lineCount
    prism(vec3(0, 0, 0), 1, -1, vec3(0, 1, 0), segs)
    # base ring, then a lifted edge and a vertical per point
    assert ctx.lineCount - base == 3 * segs
    if segs > 0:
      let first = ctx.lines[base].a
      assert sameVec(ctx.lines[base + segs - 1].b, first)
      assert sameVec(ctx.lines[base + 3 * segs - 2].b, ctx.lines[base + segs].a)
      assert sameVec(ctx.lines[base + segs + 1].a, first)
  endFrame()
  pairEnd()

proc checkLabelText() =
  pairBegin()
  setupCommon(Nim)
  beginFrame(0, W, H)
  for n in LabelLens:
    let s = letters(n)
    let k = ctx.labelCount
    label(vec3(0, 0, 0), s)
    let kept = min(n, DdLabelMaxLen - 1)
    for i in 0 ..< kept:
      assert ctx.labels[k].text[i] == s[i]
    assert ctx.labels[k].text[kept] == '\0'
  endFrame()
  pairEnd()

proc checkColorStackEnds() =
  # KIT walks past the last slot; the port keeps it (see pushColor).
  pairBegin()
  for i in 0 ..< DdColorCapacity + 2:
    pushColor(rgb(uint8(i), 0, 0))
  # At capacity the top slot is overwritten, so the last push is current;
  # one pop then shows the colour pushed into the slot below it.
  assert color() == rgb(uint8(DdColorCapacity + 1), 0, 0)
  popColors(1)
  assert color() == rgb(uint8(DdColorCapacity - 3), 0, 0)
  popColors(DdColorCapacity + 5)
  assert color() == DdWhite
  popColors(1)
  assert color() == DdWhite
  pairEnd()

proc checkGlyphStrokes() =
  # Every glyph must push the number of strokes recorded for it.
  pairBegin()
  for c in 32 .. 126:
    let s = $char(c)
    setupCommon(Nim)
    beginFrame(0, W, H)
    label3d(vec3(0, 0, 0), 0.01, s)
    endFrame()
    assert ctx.stats.linesSubmitted == GlyphStrokes[c - 32],
      &("glyph ", s, " lines=", ctx.stats.linesSubmitted,
        " expected=", GlyphStrokes[c - 32])
  pairEnd()

proc main() =
  assert sizeof(Color) == 4
  assert sizeof(Vec3) == 12
  assert sizeof(Mat4) == 64

  checkMath()

  assert SDL_Init(SDL_INIT_VIDEO)
  gRenderer = newDdRenderer(W, H)
  assert gRenderer.renderer != nil

  # Primitives through the core module, then the dd re-export.
  pairBegin()
  pairStep(scenePrimitives, "primitives", 1)
  checkViewport()
  pairEnd()

  pairBegin()
  pairStep(scenePrimitives, "dd", 1, Debug)
  pairEnd()

  # Timed primitives across expiry and clearTimed.
  pairBegin()
  pairStep(sceneTimedDraw, "timed/draw", 10)
  pairStep(sceneTimedMid, "timed/mid", 10.4)
  pairStep(sceneTimedExpire, "timed/expire", 10.5)
  pairStep(sceneTimedClear, "timed/clear", 11)
  pairEnd()

  # Groups on/off.
  pairBegin()
  pairStep(sceneGroupsA, "groups/a", 20)
  pairStep(sceneGroupsAllOff, "groups/all-off", 20.1)
  pairStep(sceneGroupsRestore, "groups/restore", 20.2)
  pairEnd()

  # Depth fade on, to zero, off.
  pairBegin()
  pairStep(sceneDepthFade, "depthFade/on", 30)
  pairStep(sceneDepthFadeZero, "depthFade/zero", 30.1)
  pairStep(sceneDepthFadeOff, "depthFade/off", 30.2)
  pairEnd()
  checkTimedLabelFade()

  # Thick and stippled styles, animated across frames.
  pairBegin()
  pairStep(sceneStyle, "style/0", 40)
  pairStep(sceneStyle, "style/1", 40.125)
  pairStep(sceneStyle, "style/2", 40.25)
  pairEnd()

  # 2D text and 3D labels, all glyphs.
  pairBegin()
  pairStep(sceneText, "text", 50)
  pairEnd()
  checkLongLabel3d()
  checkBoidVertical()
  checkPrismSegments()
  pairBegin()
  pairStep(sceneBoundaries, "boundaries", 55)
  pairEnd()
  checkPrismRings()
  checkLabelText()
  checkColorStackEnds()
  checkGlyphStrokes()

  # Clipping and culling counters.
  pairBegin()
  pairStep(sceneClipping, "clipping", 60)
  assert gLastStats.linesCulled > 0
  assert gLastStats.linesDrawn > 0
  pairEnd()

  # Capacities.
  pairBegin()
  pairStep(sceneCapLines, "capacity/lines", 65)
  assert gLastStats.linesSubmitted == DdLineCapacity
  assert gLastStats.linesCulled == DdLineCapacity
  pairEnd()

  pairBegin()
  pairStep(sceneCapTimed, "capacity/timed", 66)
  assert gLastStats.linesSubmitted == 0
  assert gLastStats.timedLinesActive == DdTimedCapacity
  assert gLastStats.linesCulled == DdTimedCapacity
  pairEnd()

  pairBegin()
  pairStep(sceneCapLabels, "capacity/labels", 67)
  assert gLastStats.labelsDrawn == DdLabelCapacity
  pairEnd()

  pairBegin()
  pairStep(sceneCapTimedLabels, "capacity/timed-labels", 68)
  assert gLastStats.labelsDrawn == DdTLabelCapacity
  pairEnd()

  # Point projection bit checks need an active context pair.
  checkProjection(70)

  freeDdRenderer(gRenderer)
  SDL_Quit()
  echo "ok"

main()
