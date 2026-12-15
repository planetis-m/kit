## Differential test for ddcore and the dd re-export against KIT's C
## implementation in kits/kit.dd/dd3d.h.
##
## Every scene is drawn with the C reference and with the Nim port on one
## software renderer. Stats are compared field by field and rendered pixels
## are compared byte for byte. Math helpers and point projection are compared
## bit for bit.

import std/[assertions, colors, math, syncio]
import kit/sdl
import kit/ffi/vendor
import kit/[dd, ddcore]

{.feature: "assumeSync".}

const
  GlueHeader = KitDir & "/../kit-nimony/tests/c/tddcore_glue.h"

{.passC: "-I" & KitDir & "/kits/kit.dd".}
{.compile: "c/tddcore_glue.c".}
{.passL: "-lm".}

const
  W = 256
  H = 256

type
  TddRenderer {.importc: "TddcoreRenderer", header: GlueHeader,
      incompleteStruct.} = object
  CCtx {.importc: "dd_context", header: GlueHeader, incompleteStruct.} = object

  CVec2 {.bycopy, importc: "dd_vec2", header: GlueHeader.} = object
    x*, y*: float32
  CVec3 {.bycopy, importc: "dd_vec3", header: GlueHeader.} = object
    x*, y*, z*: float32
  CVec4 {.bycopy, importc: "dd_vec4", header: GlueHeader.} = object
    x*, y*, z*, w*: float32
  CCamera {.bycopy, importc: "dd_camera_t", header: GlueHeader.} = object
    position*, target*, up*: CVec3
    fov_y*, near_z*, far_z*: float32
  CDepthFade {.bycopy, importc: "dd_depthFade", header: GlueHeader.} = object
    enabled*: bool
    fade_near*, fade_far*: float32
    min_alpha*: uint8
  CStyle {.bycopy, importc: "dd_style", header: GlueHeader.} = object
    thickness*: float32
    stipple*: uint8
    stipple_px*: uint8
    stipple_speed*: float32
  CRgba {.bycopy, importc: "dd_rgba", header: GlueHeader.} = object
    r*, g*, b*, a*: uint8
  CStats {.bycopy, importc: "dd_stats", header: GlueHeader.} = object
    lines_submitted*, lines_drawn*, lines_clipped*, lines_culled*: cint
    timed_lines_active*, labels_drawn*: cint

# Renderer helpers from the C glue (also compiles dd3d.h for the C reference).
proc rendererNew(width, height: cint): nil ptr TddRenderer
  {.importc: "tddcore_renderer_new", header: GlueHeader, cdecl.}
proc rendererFree(r: nil ptr TddRenderer)
  {.importc: "tddcore_renderer_free", header: GlueHeader, cdecl.}
proc rendererHandle(r: nil ptr TddRenderer): nil ptr SDL_Renderer
  {.importc: "tddcore_renderer_handle", header: GlueHeader, cdecl.}
proc rendererClear(r: nil ptr TddRenderer; cr, cg, cb, ca: uint8)
  {.importc: "tddcore_renderer_clear", header: GlueHeader, cdecl.}
proc rendererRead(r: nil ptr TddRenderer; pixels: ptr uint8; capacity: cint): cint
  {.importc: "tddcore_renderer_read", header: GlueHeader, cdecl.}

# C reference API (dd3d.h).
proc cCreateContext(renderer: nil ptr SDL_Renderer): nil ptr CCtx
  {.importc: "dd_createContext", header: GlueHeader, cdecl.}
proc cDestroyContext(ctx: nil ptr CCtx)
  {.importc: "dd_destroyContext", header: GlueHeader, cdecl.}
proc cSetCamera(cam: ptr CCamera)
  {.importc: "dd_setCamera", header: GlueHeader, cdecl.}
proc cGetCamera(): ptr CCamera
  {.importc: "dd_getCamera", header: GlueHeader, cdecl.}
proc cSetViewport(w, h: cint)
  {.importc: "dd_setViewport", header: GlueHeader, cdecl.}
proc cGetViewport(w, h: ptr cint)
  {.importc: "dd_getViewport", header: GlueHeader, cdecl.}
proc cSetGroup(id: cint)
  {.importc: "dd_setGroup", header: GlueHeader, cdecl.}
proc cSetGroupVisible(id: cint; visible: bool)
  {.importc: "dd_setGroupVisible", header: GlueHeader, cdecl.}
proc cSetAllGroupsVisible(visible: bool)
  {.importc: "dd_setAllGroupsVisible", header: GlueHeader, cdecl.}
proc cSetDepthFade(settings: CDepthFade)
  {.importc: "dd_setDepthFade", header: GlueHeader, cdecl.}
proc cEnableDepthFade(enable: bool)
  {.importc: "dd_enableDepthFade", header: GlueHeader, cdecl.}
proc cSetStyle(style: CStyle)
  {.importc: "dd_setStyle", header: GlueHeader, cdecl.}
proc cResetStyle()
  {.importc: "dd_resetStyle", header: GlueHeader, cdecl.}
proc cBeginFrame(now: float64; width, height: cint)
  {.importc: "dd_beginFrame", header: GlueHeader, cdecl.}
proc cEndFrame()
  {.importc: "dd_endFrame", header: GlueHeader, cdecl.}
proc cColor(c: CRgba)
  {.importc: "dd_color", header: GlueHeader, cdecl.}
proc cPushColor(c: CRgba)
  {.importc: "dd_pushColor", header: GlueHeader, cdecl.}
proc cPopColors(num: cint)
  {.importc: "dd_popColors", header: GlueHeader, cdecl.}
proc cLine(a, b: CVec3)
  {.importc: "dd_line", header: GlueHeader, cdecl.}
proc cLineDashed(a, b: CVec3)
  {.importc: "dd_lineDashed", header: GlueHeader, cdecl.}
proc cPoint(p: CVec3; size: float32)
  {.importc: "dd_point", header: GlueHeader, cdecl.}
proc cAabb(mn, mx: CVec3)
  {.importc: "dd_aabb", header: GlueHeader, cdecl.}
proc cBox(center, half: CVec3)
  {.importc: "dd_box", header: GlueHeader, cdecl.}
proc cObb(center, axisX, axisY, axisZ: CVec3)
  {.importc: "dd_obb", header: GlueHeader, cdecl.}
proc cSphere(center: CVec3; radius: float32)
  {.importc: "dd_sphere", header: GlueHeader, cdecl.}
proc cSphereEx(center: CVec3; radius: float32; segments: cint)
  {.importc: "dd_sphereEx", header: GlueHeader, cdecl.}
proc cCapsule(base, tip: CVec3; radius: float32)
  {.importc: "dd_capsule", header: GlueHeader, cdecl.}
proc cCone(apex, baseCenter: CVec3; radius: float32; segments: cint)
  {.importc: "dd_cone", header: GlueHeader, cdecl.}
proc cCircle(center, normal: CVec3; radius: float32; segments: cint)
  {.importc: "dd_circle", header: GlueHeader, cdecl.}
proc cRay(origin, direction: CVec3; length: float32)
  {.importc: "dd_ray", header: GlueHeader, cdecl.}
proc cTriangle(a, b, c: CVec3)
  {.importc: "dd_triangle", header: GlueHeader, cdecl.}
proc cNormal(pos, normal: CVec3)
  {.importc: "dd_normal", header: GlueHeader, cdecl.}
proc cAxes(origin, axisX, axisY, axisZ: CVec3; length: float32)
  {.importc: "dd_axes", header: GlueHeader, cdecl.}
proc cGrid(center: CVec3; cellSize: float32; cells: cint;
    majorColor, minorColor: CRgba; subdivisions: cint)
  {.importc: "dd_grid", header: GlueHeader, cdecl.}
proc cPrism(center: CVec3; radius, height: float32; normal: CVec3;
    segments: cint)
  {.importc: "dd_prism", header: GlueHeader, cdecl.}
proc cAabbCorners(mn, mx: CVec3)
  {.importc: "dd_aabbCorners", header: GlueHeader, cdecl.}
proc cCamera(position, forward, up: CVec3)
  {.importc: "dd_camera", header: GlueHeader, cdecl.}
proc cPosition(pos: CVec3; radius: float32)
  {.importc: "dd_position", header: GlueHeader, cdecl.}
proc cPositionDir(pos, dir: CVec3; radius: float32)
  {.importc: "dd_positionDir", header: GlueHeader, cdecl.}
proc cBoid(position, dir: CVec3)
  {.importc: "dd_boid", header: GlueHeader, cdecl.}
proc cDiamond(center, up: CVec3; size: float32)
  {.importc: "dd_diamond", header: GlueHeader, cdecl.}
proc cLineTimed(a, b: CVec3; lifetimeSeconds: float32)
  {.importc: "dd_lineTimed", header: GlueHeader, cdecl.}
proc cPointTimed(p: CVec3; size, lifetimeSeconds: float32)
  {.importc: "dd_pointTimed", header: GlueHeader, cdecl.}
proc cSphereTimed(center: CVec3; radius, lifetimeSeconds: float32)
  {.importc: "dd_sphereTimed", header: GlueHeader, cdecl.}
proc cBoxTimed(center, half: CVec3; lifetimeSeconds: float32)
  {.importc: "dd_boxTimed", header: GlueHeader, cdecl.}
proc cRayTimed(origin, dir: CVec3; length, lifetimeSeconds: float32)
  {.importc: "dd_rayTimed", header: GlueHeader, cdecl.}
proc cClearTimed()
  {.importc: "dd_clearTimed", header: GlueHeader, cdecl.}
proc cGetStats(): ptr CStats
  {.importc: "dd_getStats", header: GlueHeader, cdecl.}

# Variadic text wrappers and static inline math helpers.
proc cLabel(pos: CVec3; text: cstring)
  {.importc: "ddc_label", header: GlueHeader, cdecl.}
proc cLabelTimed(pos: CVec3; lifetimeSeconds: float32; text: cstring)
  {.importc: "ddc_labelTimed", header: GlueHeader, cdecl.}
proc cLabel3d(pos: CVec3; scale: float32; text: cstring)
  {.importc: "ddc_label3d", header: GlueHeader, cdecl.}
proc cLabel3dTimed(pos: CVec3; scale, lifetimeSeconds: float32; text: cstring)
  {.importc: "ddc_label3dTimed", header: GlueHeader, cdecl.}
proc cM4Identity(outMat: ptr float32)
  {.importc: "ddc_m4_identity", header: GlueHeader, cdecl.}
proc cM4MulVec4(m: ptr float32; v: CVec4; out4: ptr CVec4)
  {.importc: "ddc_m4_mul_vec4", header: GlueHeader, cdecl.}
proc cM4Mul(a, b: ptr float32; outMat: ptr float32)
  {.importc: "ddc_m4_mul", header: GlueHeader, cdecl.}
proc cM4Lookat(eye, target, up: CVec3; outMat: ptr float32)
  {.importc: "ddc_m4_lookat", header: GlueHeader, cdecl.}
proc cM4Perspective(fovYDeg, aspect, nearZ, farZ: float32; outMat: ptr float32)
  {.importc: "ddc_m4_perspective", header: GlueHeader, cdecl.}
proc cFrustum(inv: ptr float32)
  {.importc: "ddc_frustum", header: GlueHeader, cdecl.}
proc cProject(p: CVec3; out4: ptr CVec4)
  {.importc: "ddc_project", header: GlueHeader, cdecl.}
proc cNdcToScreen(nx, ny: float32; out2: ptr CVec2)
  {.importc: "ddc_ndc_to_screen", header: GlueHeader, cdecl.}

proc toC(v: Vec3): CVec3 =
  result = CVec3(x: v.x, y: v.y, z: v.z)

proc toC(c: Color): CRgba =
  result = CRgba(r: c.r, g: c.g, b: c.b, a: c.a)

proc matToFlat(m: Mat4): array[16, float32] =
  var r = default(array[16, float32])
  for c in 0 ..< 4:
    for row in 0 ..< 4:
      r[c * 4 + row] = m.m[c][row]
  result = r

proc flatToMat(a: array[16, float32]): Mat4 =
  var r = Mat4(m: default(array[4, array[4, float32]]))
  for c in 0 ..< 4:
    for row in 0 ..< 4:
      r.m[c][row] = a[c * 4 + row]
  result = r

proc toC(cam: Camera): CCamera =
  result = CCamera(position: toC(cam.position), target: toC(cam.target),
    up: toC(cam.up), fov_y: cam.fovY, near_z: cam.nearZ, far_z: cam.farZ)

proc toC(d: DepthFade): CDepthFade =
  result = CDepthFade(enabled: d.enabled, fade_near: d.fadeNear,
    fade_far: d.fadeFar, min_alpha: d.minAlpha)

proc toC(s: Style): CStyle =
  result = CStyle(thickness: s.thickness, stipple: s.stipple,
    stipple_px: s.stipplePx, stipple_speed: s.stippleSpeed)

type
  Backend {.pure.} = enum
    C
    Nim
    Debug
  SceneProc = proc(b: Backend; now: float64) {.nimcall.}

var
  gRenderer: nil ptr TddRenderer = nil
  gCCtx: nil ptr CCtx = nil
  gNCtx: nil ptr Context = nil
  gLastCStats = Stats()

proc cStatsNow(): Stats =
  let p = cGetStats()
  assert p != nil
  result = Stats(
    linesSubmitted: int(p.lines_submitted),
    linesDrawn: int(p.lines_drawn),
    linesClipped: int(p.lines_clipped),
    linesCulled: int(p.lines_culled),
    timedLinesActive: int(p.timed_lines_active),
    labelsDrawn: int(p.labels_drawn))

# -----------------------------------------------------------------------------
# Backend-dispatching helpers

proc bSetCamera(b: Backend; cam: Camera) =
  case b
  of C:
    var c = toC(cam)
    cSetCamera(addr c)
  else:
    cameraState(cam)

proc bSetViewport(b: Backend; w, h: int) =
  case b
  of C: cSetViewport(cint(w), cint(h))
  else: viewportSize(w, h)

proc bSetGroup(b: Backend; id: GroupId) =
  case b
  of C: cSetGroup(cint(id))
  else: selectGroup(id)

proc bSetGroupVisible(b: Backend; id: GroupId; visible: bool) =
  case b
  of C: cSetGroupVisible(cint(id), visible)
  else: groupVisible(id, visible)

proc bSetAllGroupsVisible(b: Backend; visible: bool) =
  case b
  of C: cSetAllGroupsVisible(visible)
  else: groupsVisible(visible)

proc bSetDepthFade(b: Backend; settings: DepthFade) =
  case b
  of C: cSetDepthFade(toC(settings))
  else: depthFade(settings)

proc bEnableDepthFade(b: Backend; enable: bool) =
  case b
  of C: cEnableDepthFade(enable)
  else: enableDepthFade(enable)

proc bSetStyle(b: Backend; style: Style) =
  case b
  of C: cSetStyle(toC(style))
  else: lineStyle(style)

proc bResetStyle(b: Backend) =
  case b
  of C: cResetStyle()
  else: resetStyle()

proc bBeginFrame(b: Backend; now: float64; width, height: int) =
  case b
  of C: cBeginFrame(now, cint(width), cint(height))
  else: beginFrame(now, width, height)

proc bEndFrame(b: Backend) =
  case b
  of C: cEndFrame()
  else: endFrame()

proc bColor(b: Backend; c: Color) =
  case b
  of C: cColor(toC(c))
  else: color(c)

proc bPushColor(b: Backend; c: Color) =
  case b
  of C: cPushColor(toC(c))
  else: pushColor(c)

proc bPopColors(b: Backend; num: int) =
  case b
  of C: cPopColors(cint(num))
  else: popColors(num)

proc bClearTimed(b: Backend) =
  case b
  of C: cClearTimed()
  else: clearTimed()

proc bLine(b: Backend; a, c: Vec3) =
  case b
  of C: cLine(toC(a), toC(c))
  of Nim: line(a, c)
  of Debug: line(a, c)

proc bLineDashed(b: Backend; a, c: Vec3) =
  case b
  of C: cLineDashed(toC(a), toC(c))
  of Nim: lineDashed(a, c)
  of Debug: lineDashed(a, c)

proc bPoint(b: Backend; p: Vec3; size: float32) =
  case b
  of C: cPoint(toC(p), size)
  of Nim: point(p, size)
  of Debug: point(p, size)

proc bAabb(b: Backend; mn, mx: Vec3) =
  case b
  of C: cAabb(toC(mn), toC(mx))
  of Nim: aabb(mn, mx)
  of Debug: aabb(mn, mx)

proc bAabbCorners(b: Backend; mn, mx: Vec3) =
  case b
  of C: cAabbCorners(toC(mn), toC(mx))
  of Nim: aabbCorners(mn, mx)
  of Debug: aabbCorners(mn, mx)

proc bBox(b: Backend; center, half: Vec3) =
  case b
  of C: cBox(toC(center), toC(half))
  of Nim: box(center, half)
  of Debug: box(center, half)

proc bObb(b: Backend; center, axisX, axisY, axisZ: Vec3) =
  case b
  of C: cObb(toC(center), toC(axisX), toC(axisY), toC(axisZ))
  of Nim: obb(center, axisX, axisY, axisZ)
  of Debug: obb(center, axisX, axisY, axisZ)

proc bSphere(b: Backend; center: Vec3; radius: float32) =
  case b
  of C: cSphere(toC(center), radius)
  of Nim: sphere(center, radius)
  of Debug: sphere(center, radius)

proc bSphereEx(b: Backend; center: Vec3; radius: float32; segments: int) =
  case b
  of C: cSphereEx(toC(center), radius, cint(segments))
  of Nim: sphereEx(center, radius, segments)
  of Debug: sphereEx(center, radius, segments)

proc bCapsule(b: Backend; base, tip: Vec3; radius: float32) =
  case b
  of C: cCapsule(toC(base), toC(tip), radius)
  of Nim: capsule(base, tip, radius)
  of Debug: capsule(base, tip, radius)

proc bCone(b: Backend; apex, baseCenter: Vec3; radius: float32;
    segments: int) =
  case b
  of C: cCone(toC(apex), toC(baseCenter), radius, cint(segments))
  of Nim: cone(apex, baseCenter, radius, segments)
  of Debug: cone(apex, baseCenter, radius, segments)

proc bCircle(b: Backend; center, normal: Vec3; radius: float32;
    segments: int) =
  case b
  of C: cCircle(toC(center), toC(normal), radius, cint(segments))
  of Nim: circle(center, normal, radius, segments)
  of Debug: circle(center, normal, radius, segments)

proc bRay(b: Backend; origin, direction: Vec3; length: float32) =
  case b
  of C: cRay(toC(origin), toC(direction), length)
  of Nim: ray(origin, direction, length)
  of Debug: ray(origin, direction, length)

proc bFrustum(b: Backend; invViewProj: Mat4) =
  case b
  of C:
    var flat = matToFlat(invViewProj)
    cFrustum(addr flat[0])
  of Nim: frustum(invViewProj)
  of Debug: frustum(invViewProj)

proc bTriangle(b: Backend; a, c, d: Vec3) =
  case b
  of C: cTriangle(toC(a), toC(c), toC(d))
  of Nim: triangle(a, c, d)
  of Debug: triangle(a, c, d)

proc bNormal(b: Backend; pos, dir: Vec3) =
  case b
  of C: cNormal(toC(pos), toC(dir))
  of Nim: normal(pos, dir)
  of Debug: normal(pos, dir)

proc bAxes(b: Backend; origin, axisX, axisY, axisZ: Vec3; length: float32) =
  case b
  of C: cAxes(toC(origin), toC(axisX), toC(axisY), toC(axisZ), length)
  of Nim: axes(origin, axisX, axisY, axisZ, length)
  of Debug: axes(origin, axisX, axisY, axisZ, length)

proc bGrid(b: Backend; center: Vec3; cellSize: float32; cells: int;
    majorColor, minorColor: Color; subdivisions: int) =
  case b
  of C: cGrid(toC(center), cellSize, cint(cells), toC(majorColor),
      toC(minorColor), cint(subdivisions))
  of Nim: grid(center, cellSize, cells, majorColor, minorColor,
      subdivisions)
  of Debug: grid(center, cellSize, cells, majorColor, minorColor,
      subdivisions)

proc bPrism(b: Backend; center: Vec3; radius, height: float32;
    normal: Vec3; segments: int) =
  case b
  of C: cPrism(toC(center), radius, height, toC(normal), cint(segments))
  of Nim: prism(center, radius, height, normal, segments)
  of Debug: prism(center, radius, height, normal, segments)

proc bCamera(b: Backend; position, forward, up: Vec3) =
  case b
  of C: cCamera(toC(position), toC(forward), toC(up))
  of Nim: camera(position, forward, up)
  of Debug: camera(position, forward, up)

proc bPosition(b: Backend; pos: Vec3; radius: float32) =
  case b
  of C: cPosition(toC(pos), radius)
  of Nim: position(pos, radius)
  of Debug: position(pos, radius)

proc bPositionDir(b: Backend; pos, dir: Vec3; radius: float32) =
  case b
  of C: cPositionDir(toC(pos), toC(dir), radius)
  of Nim: positionDir(pos, dir, radius)
  of Debug: positionDir(pos, dir, radius)

proc bBoid(b: Backend; pos, dir: Vec3) =
  case b
  of C: cBoid(toC(pos), toC(dir))
  of Nim: boid(pos, dir)
  of Debug: boid(pos, dir)

proc bDiamond(b: Backend; center, up: Vec3; size: float32) =
  case b
  of C: cDiamond(toC(center), toC(up), size)
  of Nim: diamond(center, up, size)
  of Debug: diamond(center, up, size)

proc bLineTimed(b: Backend; a, c: Vec3; lifetimeSeconds: float32) =
  case b
  of C: cLineTimed(toC(a), toC(c), lifetimeSeconds)
  else: lineTimed(a, c, lifetimeSeconds)

proc bPointTimed(b: Backend; p: Vec3; size, lifetimeSeconds: float32) =
  case b
  of C: cPointTimed(toC(p), size, lifetimeSeconds)
  else: pointTimed(p, size, lifetimeSeconds)

proc bSphereTimed(b: Backend; center: Vec3; radius,
    lifetimeSeconds: float32) =
  case b
  of C: cSphereTimed(toC(center), radius, lifetimeSeconds)
  else: sphereTimed(center, radius, lifetimeSeconds)

proc bBoxTimed(b: Backend; center, half: Vec3; lifetimeSeconds: float32) =
  case b
  of C: cBoxTimed(toC(center), toC(half), lifetimeSeconds)
  else: boxTimed(center, half, lifetimeSeconds)

proc bRayTimed(b: Backend; origin, dir: Vec3; length,
    lifetimeSeconds: float32) =
  case b
  of C: cRayTimed(toC(origin), toC(dir), length, lifetimeSeconds)
  else: rayTimed(origin, dir, length, lifetimeSeconds)

proc bLabel(b: Backend; pos: Vec3; s: string) =
  case b
  of C:
    var s = s
    cLabel(toC(pos), toCString(s))
  else:
    label(pos, s)

proc bLabelTimed(b: Backend; pos: Vec3; lifetimeSeconds: float32; s: string) =
  case b
  of C:
    var s = s
    cLabelTimed(toC(pos), lifetimeSeconds, toCString(s))
  else:
    labelTimed(pos, lifetimeSeconds, s)

proc bLabel3d(b: Backend; pos: Vec3; scale: float32; s: string) =
  case b
  of C:
    var s = s
    cLabel3d(toC(pos), scale, toCString(s))
  else:
    label3d(pos, scale, s)

proc bLabel3dTimed(b: Backend; pos: Vec3; scale, lifetimeSeconds: float32;
    s: string) =
  case b
  of C:
    var s = s
    cLabel3dTimed(toC(pos), scale, lifetimeSeconds, toCString(s))
  else:
    label3dTimed(pos, scale, lifetimeSeconds, s)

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
# Frame runner and comparison

proc pairBegin() =
  gCCtx = cCreateContext(rendererHandle(gRenderer))
  gNCtx = createContext(rendererHandle(gRenderer))
  assert gCCtx != nil
  assert gNCtx != nil
  cSetViewport(cint(W), cint(H))
  viewportSize(W, H)

proc pairEnd() =
  cDestroyContext(gCCtx)
  gCCtx = nil
  destroyContext(gNCtx)
  gNCtx = nil

proc pairStep(scene: SceneProc; name: string; now: float64;
    nimBackend = Nim) =
  let total = W * H * 4
  rendererClear(gRenderer, 0, 0, 0, 255)
  scene(C, now)
  let cStats = cStatsNow()
  gLastCStats = cStats
  var cpix = newSeq[uint8](total)
  var gotC = rendererRead(gRenderer, addr cpix[0], cint(total))
  assert gotC == cint(total)

  rendererClear(gRenderer, 0, 0, 0, 255)
  scene(nimBackend, now)
  let nStats = ctx.stats
  var npix = newSeq[uint8](total)
  let gotN = rendererRead(gRenderer, addr npix[0], cint(total))
  assert gotN == cint(total)

  assert cStats.linesSubmitted == nStats.linesSubmitted,
    &(name, " lines_submitted C=", cStats.linesSubmitted,
      " Nim=", nStats.linesSubmitted)
  assert cStats.linesDrawn == nStats.linesDrawn,
    &(name, " lines_drawn C=", cStats.linesDrawn,
      " Nim=", nStats.linesDrawn)
  assert cStats.linesClipped == nStats.linesClipped,
    &(name, " lines_clipped C=", cStats.linesClipped,
      " Nim=", nStats.linesClipped)
  assert cStats.linesCulled == nStats.linesCulled,
    &(name, " lines_culled C=", cStats.linesCulled,
      " Nim=", nStats.linesCulled)
  assert cStats.timedLinesActive == nStats.timedLinesActive,
    &(name, " timed_lines_active C=", cStats.timedLinesActive,
      " Nim=", nStats.timedLinesActive)
  assert cStats.labelsDrawn == nStats.labelsDrawn,
    &(name, " labels_drawn C=", cStats.labelsDrawn,
      " Nim=", nStats.labelsDrawn)

  var diffCount = 0
  var maxDiff = 0
  for i in 0 ..< total:
    let a = int(cpix[i])
    let b = int(npix[i])
    if a != b:
      inc diffCount
      let d = abs(a - b)
      if d > maxDiff:
        maxDiff = d
  if diffCount != 0:
    echo &(name, ": differing bytes=", diffCount,
      " max difference=", maxDiff)
  assert diffCount == 0, &(name, " pixel mismatch")
  if cStats.linesDrawn > 0 or cStats.labelsDrawn > 0:
    var nonBlack = 0
    for i in 0 ..< total:
      if cpix[i] != 0:
        inc nonBlack
    assert nonBlack > 0, &(name, " drew no pixels")

# -----------------------------------------------------------------------------
# Math bit checks

proc sameBits(a, b: float32): bool =
  result = cast[uint32](a) == cast[uint32](b)

proc closeEnough(a, b: float32): bool =
  let diff = abs(a - b)
  let scale = if abs(a) > abs(b): abs(a) else: abs(b)
  result = diff <= 1e-5 * scale or diff <= 1e-6

proc checkMat(name: string; c, n: Mat4) =
  for col in 0 ..< 4:
    for row in 0 ..< 4:
      assert closeEnough(c.m[col][row], n.m[col][row]),
        &(name, " m[", col, "][", row, "] C=", c.m[col][row],
          " Nim=", n.m[col][row])

proc checkVec4(name: string; c: Vec4; n: Vec4) =
  assert closeEnough(c.x, n.x), &(name, " x C=", c.x, " Nim=", n.x)
  assert closeEnough(c.y, n.y), &(name, " y C=", c.y, " Nim=", n.y)
  assert closeEnough(c.z, n.z), &(name, " z C=", c.z, " Nim=", n.z)
  assert closeEnough(c.w, n.w), &(name, " w C=", c.w, " Nim=", n.w)

proc checkMatFlat(name: string; c: array[16, float32]; n: Mat4) =
  checkMat(name, flatToMat(c), n)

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

  # identity
  var cF = default(array[16, float32])
  cM4Identity(addr cF[0])
  checkMatFlat("Mat4Identity", cF, Mat4Identity)

  # lookat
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
    var cLook = default(array[16, float32])
    cM4Lookat(toC(eyes[i]), toC(targets[i]), toC(ups[i]), addr cLook[0])
    checkMatFlat(&("lookAt/", i), cLook,
      lookAt(eyes[i], targets[i], ups[i]))

  # perspective
  let fovs = [60'f32, 45, 90, 30]
  let aspects = [1'f32, 1.7770001, 0.5, 1.3333334]
  let nears = [0.1'f32, 0.5, 1, 0.01]
  let fars = [1000'f32, 15, 100, 500]
  for i in 0 ..< fovs.len:
    var cP = default(array[16, float32])
    cM4Perspective(fovs[i], aspects[i], nears[i], fars[i], addr cP[0])
    checkMatFlat(&("perspective/", i), cP,
      perspective(fovs[i], aspects[i], nears[i], fars[i]))

  # multiply and transform
  let la = lookAt(eyes[1], targets[1], ups[1])
  let pa = perspective(60, 1.7770001, 0.1, 1000)
  let laF = matToFlat(la)
  let paF = matToFlat(pa)
  var cMul = default(array[16, float32])
  cM4Mul(addr paF[0], addr laF[0], addr cMul[0])
  let nMul = pa * la
  checkMatFlat("Mat4 * Mat4", cMul, nMul)

  let vecs = [
    Vec4(x: 0, y: 0, z: 0, w: 1),
    Vec4(x: 1, y: 2, z: -3, w: 1),
    Vec4(x: 0, y: 0, z: 5, w: 1),
    Vec4(x: -4, y: 1.5, z: 8, w: 1)]
  for i in 0 ..< vecs.len:
    let v = vecs[i]
    var cv = CVec4(x: v.x, y: v.y, z: v.z, w: v.w)
    var co = CVec4(x: 0, y: 0, z: 0, w: 0)
    cM4MulVec4(addr cMul[0], cv, addr co)
    let nv = flatToMat(cMul) * v
    checkVec4(&("Mat4 * Vec4/", i), Vec4(x: co.x, y: co.y, z: co.z, w: co.w),
      nv)

proc checkProjection(now: float64) =
  pairBegin()
  setupCommon(C)
  setupCommon(Nim)
  bBeginFrame(C, now, W, H)
  bBeginFrame(Nim, now, W, H)
  let points = [
    vec3(0, 0, 0),
    vec3(1, 2, -3),
    vec3(-4, 1.5, 8),
    vec3(5, 4, 4.9),
    vec3(5, 4, 5.1)]
  for i in 0 ..< points.len:
    var co = CVec4(x: 0, y: 0, z: 0, w: 0)
    cProject(toC(points[i]), addr co)
    let nv = projectPoint(points[i])
    checkVec4(&("project/", i), Vec4(x: co.x, y: co.y, z: co.z, w: co.w), nv)
  let ndc = [
    [0'f32, 0],
    [-1, -1],
    [1, 1],
    [0.25, -0.75]]
  for i in 0 ..< ndc.len:
    var co = CVec2(x: 0, y: 0)
    cNdcToScreen(ndc[i][0], ndc[i][1], addr co)
    let nv = ndcToScreen(ndc[i][0], ndc[i][1])
    assert sameBits(co.x, nv.x), &("ndcToScreen/", i, " x")
    assert sameBits(co.y, nv.y), &("ndcToScreen/", i, " y")
  pairEnd()

proc checkViewport() =
  var cw = 0'i32
  var ch = 0'i32
  cGetViewport(addr cw, addr ch)
  let vp = viewportSize()
  assert int(cw) == vp.w and int(ch) == vp.h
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
  # The port walks each glyph's (x, y) pairs to the string's end; KIT counts
  # them from the glyph's first char. Both must push the same strokes.
  pairBegin()
  for c in 32 .. 126:
    let s = $char(c)
    for b in [Backend.C, Backend.Nim]:
      setupCommon(b)
      bBeginFrame(b, 0, W, H)
      bLabel3d(b, vec3(0, 0, 0), 0.01, s)
      bEndFrame(b)
    assert cStatsNow().linesSubmitted == ctx.stats.linesSubmitted,
      &("glyph ", s, " C=", cStatsNow().linesSubmitted,
        " Nim=", ctx.stats.linesSubmitted)
  pairEnd()

proc main() =
  assert sizeof(Color) == 4
  assert sizeof(CVec3) == 12
  assert sizeof(Mat4) == 64

  checkMath()

  assert SDL_Init(SDL_INIT_VIDEO)
  gRenderer = rendererNew(cint(W), cint(H))
  assert gRenderer != nil

  # Primitives (C vs Nim core, then C vs the dd re-export; KIT's
  # debugdraw service was deleted in w11).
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
  rendererClear(gRenderer, 0, 0, 0, 255)
  sceneClipping(C, 60)
  let clipStats = cStatsNow()
  assert clipStats.linesCulled > 0
  assert clipStats.linesDrawn > 0
  pairEnd()
  pairBegin()
  pairStep(sceneClipping, "clipping", 60)
  pairEnd()

  # Capacities.
  pairBegin()
  pairStep(sceneCapLines, "capacity/lines", 65)
  assert gLastCStats.linesSubmitted == DdLineCapacity
  assert gLastCStats.linesCulled == DdLineCapacity
  pairEnd()

  pairBegin()
  pairStep(sceneCapTimed, "capacity/timed", 66)
  assert gLastCStats.linesSubmitted == 0
  assert gLastCStats.timedLinesActive == DdTimedCapacity
  assert gLastCStats.linesCulled == DdTimedCapacity
  pairEnd()

  pairBegin()
  pairStep(sceneCapLabels, "capacity/labels", 67)
  assert gLastCStats.labelsDrawn == DdLabelCapacity
  pairEnd()

  pairBegin()
  pairStep(sceneCapTimedLabels, "capacity/timed-labels", 68)
  assert gLastCStats.labelsDrawn == DdTLabelCapacity
  pairEnd()

  # Point projection bit checks need an active context pair.
  checkProjection(70)

  rendererFree(gRenderer)
  gRenderer = nil
  SDL_Quit()
  echo "ok"

main()
