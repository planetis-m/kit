## Differential test for ddcore and the debugdraw service against KIT's C
## implementation in kits/kit.dd/dd3d.h.
##
## Every scene is drawn with the C reference and with the Nim port on one
## software renderer. Stats are compared field by field and rendered pixels
## are compared byte for byte. Math helpers and point projection are compared
## bit for bit.

import std/[assertions, syncio, math]
import kit/ffi/[sdl_core, sdl_video, vendor]
import kit/[ddcore, debugdraw]

{.feature: "assumeSync".}

const
  glueHeader = kitDir & "/../kit-nimony/tests/c/tddcore_glue.h"

{.passC: "-I" & kitDir & "/kits/kit.dd".}
{.compile: "c/tddcore_glue.c".}
{.passL: "-lm".}

const
  W = 256
  H = 256

type
  TddRenderer {.importc: "TddcoreRenderer", header: glueHeader,
      incompleteStruct.} = object
  CCtx {.importc: "dd_context", header: glueHeader, incompleteStruct.} = object

  CVec2 {.bycopy, importc: "dd_vec2", header: glueHeader.} = object
    x*, y*: float32
  CVec3 {.bycopy, importc: "dd_vec3", header: glueHeader.} = object
    x*, y*, z*: float32
  CVec4 {.bycopy, importc: "dd_vec4", header: glueHeader.} = object
    x*, y*, z*, w*: float32
  CCamera {.bycopy, importc: "dd_camera_t", header: glueHeader.} = object
    position*, target*, up*: CVec3
    fov_y*, near_z*, far_z*: float32
  CDepthFade {.bycopy, importc: "dd_depthFade", header: glueHeader.} = object
    enabled*: bool
    fade_near*, fade_far*: float32
    min_alpha*: uint8
  CStyle {.bycopy, importc: "dd_style", header: glueHeader.} = object
    thickness*: float32
    stipple*: uint8
    stipple_px*: uint8
    stipple_speed*: float32
  CRgba {.bycopy, importc: "dd_rgba", header: glueHeader.} = object
    r*, g*, b*, a*: uint8
  CStats {.bycopy, importc: "dd_stats", header: glueHeader.} = object
    lines_submitted*, lines_drawn*, lines_clipped*, lines_culled*: cint
    timed_lines_active*, labels_drawn*: cint

# Renderer helpers from the C glue (also compiles dd3d.h for the C reference).
proc rendererNew(width, height: cint): nil ptr TddRenderer
  {.importc: "tddcore_renderer_new", header: glueHeader, cdecl.}
proc rendererFree(r: nil ptr TddRenderer)
  {.importc: "tddcore_renderer_free", header: glueHeader, cdecl.}
proc rendererHandle(r: nil ptr TddRenderer): nil ptr SDL_Renderer
  {.importc: "tddcore_renderer_handle", header: glueHeader, cdecl.}
proc rendererClear(r: nil ptr TddRenderer; cr, cg, cb, ca: uint8)
  {.importc: "tddcore_renderer_clear", header: glueHeader, cdecl.}
proc rendererRead(r: nil ptr TddRenderer; pixels: ptr uint8; capacity: cint): cint
  {.importc: "tddcore_renderer_read", header: glueHeader, cdecl.}

# C reference API (dd3d.h).
proc cCreateContext(renderer: nil ptr SDL_Renderer): nil ptr CCtx
  {.importc: "dd_createContext", header: glueHeader, cdecl.}
proc cDestroyContext(ctx: nil ptr CCtx)
  {.importc: "dd_destroyContext", header: glueHeader, cdecl.}
proc cSetCamera(cam: ptr CCamera)
  {.importc: "dd_setCamera", header: glueHeader, cdecl.}
proc cGetCamera(): ptr CCamera
  {.importc: "dd_getCamera", header: glueHeader, cdecl.}
proc cSetViewport(w, h: cint)
  {.importc: "dd_setViewport", header: glueHeader, cdecl.}
proc cGetViewport(w, h: ptr cint)
  {.importc: "dd_getViewport", header: glueHeader, cdecl.}
proc cSetGroup(id: cint)
  {.importc: "dd_setGroup", header: glueHeader, cdecl.}
proc cSetGroupVisible(id: cint; visible: bool)
  {.importc: "dd_setGroupVisible", header: glueHeader, cdecl.}
proc cSetAllGroupsVisible(visible: bool)
  {.importc: "dd_setAllGroupsVisible", header: glueHeader, cdecl.}
proc cSetDepthFade(settings: CDepthFade)
  {.importc: "dd_setDepthFade", header: glueHeader, cdecl.}
proc cEnableDepthFade(enable: bool)
  {.importc: "dd_enableDepthFade", header: glueHeader, cdecl.}
proc cSetStyle(style: CStyle)
  {.importc: "dd_setStyle", header: glueHeader, cdecl.}
proc cResetStyle()
  {.importc: "dd_resetStyle", header: glueHeader, cdecl.}
proc cBeginFrame(now: float64; width, height: cint)
  {.importc: "dd_beginFrame", header: glueHeader, cdecl.}
proc cEndFrame()
  {.importc: "dd_endFrame", header: glueHeader, cdecl.}
proc cColor(c: CRgba)
  {.importc: "dd_color", header: glueHeader, cdecl.}
proc cPushColor(c: CRgba)
  {.importc: "dd_pushColor", header: glueHeader, cdecl.}
proc cPopColors(num: cint)
  {.importc: "dd_popColors", header: glueHeader, cdecl.}
proc cLine(a, b: CVec3)
  {.importc: "dd_line", header: glueHeader, cdecl.}
proc cLineDashed(a, b: CVec3)
  {.importc: "dd_lineDashed", header: glueHeader, cdecl.}
proc cPoint(p: CVec3; size: float32)
  {.importc: "dd_point", header: glueHeader, cdecl.}
proc cAabb(mn, mx: CVec3)
  {.importc: "dd_aabb", header: glueHeader, cdecl.}
proc cBox(center, half: CVec3)
  {.importc: "dd_box", header: glueHeader, cdecl.}
proc cObb(center, axisX, axisY, axisZ: CVec3)
  {.importc: "dd_obb", header: glueHeader, cdecl.}
proc cSphere(center: CVec3; radius: float32)
  {.importc: "dd_sphere", header: glueHeader, cdecl.}
proc cSphereEx(center: CVec3; radius: float32; segments: cint)
  {.importc: "dd_sphereEx", header: glueHeader, cdecl.}
proc cCapsule(base, tip: CVec3; radius: float32)
  {.importc: "dd_capsule", header: glueHeader, cdecl.}
proc cCone(apex, baseCenter: CVec3; radius: float32; segments: cint)
  {.importc: "dd_cone", header: glueHeader, cdecl.}
proc cCircle(center, normal: CVec3; radius: float32; segments: cint)
  {.importc: "dd_circle", header: glueHeader, cdecl.}
proc cRay(origin, direction: CVec3; length: float32)
  {.importc: "dd_ray", header: glueHeader, cdecl.}
proc cTriangle(a, b, c: CVec3)
  {.importc: "dd_triangle", header: glueHeader, cdecl.}
proc cNormal(pos, normal: CVec3)
  {.importc: "dd_normal", header: glueHeader, cdecl.}
proc cAxes(origin, axisX, axisY, axisZ: CVec3; length: float32)
  {.importc: "dd_axes", header: glueHeader, cdecl.}
proc cGrid(center: CVec3; cellSize: float32; cells: cint;
    majorColor, minorColor: CRgba; subdivisions: cint)
  {.importc: "dd_grid", header: glueHeader, cdecl.}
proc cPrism(center: CVec3; radius, height: float32; normal: CVec3;
    segments: cint)
  {.importc: "dd_prism", header: glueHeader, cdecl.}
proc cAabbCorners(mn, mx: CVec3)
  {.importc: "dd_aabbCorners", header: glueHeader, cdecl.}
proc cCamera(position, forward, up: CVec3)
  {.importc: "dd_camera", header: glueHeader, cdecl.}
proc cPosition(pos: CVec3; radius: float32)
  {.importc: "dd_position", header: glueHeader, cdecl.}
proc cPositionDir(pos, dir: CVec3; radius: float32)
  {.importc: "dd_positionDir", header: glueHeader, cdecl.}
proc cBoid(position, dir: CVec3)
  {.importc: "dd_boid", header: glueHeader, cdecl.}
proc cDiamond(center, up: CVec3; size: float32)
  {.importc: "dd_diamond", header: glueHeader, cdecl.}
proc cLineTimed(a, b: CVec3; lifetimeSeconds: float32)
  {.importc: "dd_lineTimed", header: glueHeader, cdecl.}
proc cPointTimed(p: CVec3; size, lifetimeSeconds: float32)
  {.importc: "dd_pointTimed", header: glueHeader, cdecl.}
proc cSphereTimed(center: CVec3; radius, lifetimeSeconds: float32)
  {.importc: "dd_sphereTimed", header: glueHeader, cdecl.}
proc cBoxTimed(center, half: CVec3; lifetimeSeconds: float32)
  {.importc: "dd_boxTimed", header: glueHeader, cdecl.}
proc cRayTimed(origin, dir: CVec3; length, lifetimeSeconds: float32)
  {.importc: "dd_rayTimed", header: glueHeader, cdecl.}
proc cClearTimed()
  {.importc: "dd_clearTimed", header: glueHeader, cdecl.}
proc cGetStats(): ptr CStats
  {.importc: "dd_getStats", header: glueHeader, cdecl.}

# Variadic text wrappers and static inline math helpers.
proc cLabel(pos: CVec3; text: cstring)
  {.importc: "ddc_label", header: glueHeader, cdecl.}
proc cLabelTimed(pos: CVec3; lifetimeSeconds: float32; text: cstring)
  {.importc: "ddc_labelTimed", header: glueHeader, cdecl.}
proc cLabel3d(pos: CVec3; scale: float32; text: cstring)
  {.importc: "ddc_label3d", header: glueHeader, cdecl.}
proc cLabel3dTimed(pos: CVec3; scale, lifetimeSeconds: float32; text: cstring)
  {.importc: "ddc_label3dTimed", header: glueHeader, cdecl.}
proc cM4Identity(outMat: ptr float32)
  {.importc: "ddc_m4_identity", header: glueHeader, cdecl.}
proc cM4MulVec4(m: ptr float32; v: CVec4; out4: ptr CVec4)
  {.importc: "ddc_m4_mul_vec4", header: glueHeader, cdecl.}
proc cM4Mul(a, b: ptr float32; outMat: ptr float32)
  {.importc: "ddc_m4_mul", header: glueHeader, cdecl.}
proc cM4Lookat(eye, target, up: CVec3; outMat: ptr float32)
  {.importc: "ddc_m4_lookat", header: glueHeader, cdecl.}
proc cM4Perspective(fovYDeg, aspect, nearZ, farZ: float32; outMat: ptr float32)
  {.importc: "ddc_m4_perspective", header: glueHeader, cdecl.}
proc cFrustum(inv: ptr float32)
  {.importc: "ddc_frustum", header: glueHeader, cdecl.}
proc cProject(p: CVec3; out4: ptr CVec4)
  {.importc: "ddc_project", header: glueHeader, cdecl.}
proc cNdcToScreen(nx, ny: float32; out2: ptr CVec2)
  {.importc: "ddc_ndc_to_screen", header: glueHeader, cdecl.}

proc toC(v: Vec3): CVec3 =
  result = CVec3(x: v.x, y: v.y, z: v.z)

proc toC(c: Rgba): CRgba =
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
  Backend = enum
    bkC
    bkNim
    bkDebug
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
  of bkC:
    var c = toC(cam)
    cSetCamera(addr c)
  else:
    ddcore.setCamera(cam)

proc bSetViewport(b: Backend; w, h: int) =
  case b
  of bkC: cSetViewport(cint(w), cint(h))
  else: ddcore.setViewport(w, h)

proc bSetGroup(b: Backend; id: int) =
  case b
  of bkC: cSetGroup(cint(id))
  else: ddcore.setGroup(id)

proc bSetGroupVisible(b: Backend; id: int; visible: bool) =
  case b
  of bkC: cSetGroupVisible(cint(id), visible)
  else: ddcore.setGroupVisible(id, visible)

proc bSetAllGroupsVisible(b: Backend; visible: bool) =
  case b
  of bkC: cSetAllGroupsVisible(visible)
  else: ddcore.setAllGroupsVisible(visible)

proc bSetDepthFade(b: Backend; settings: DepthFade) =
  case b
  of bkC: cSetDepthFade(toC(settings))
  else: ddcore.setDepthFade(settings)

proc bEnableDepthFade(b: Backend; enable: bool) =
  case b
  of bkC: cEnableDepthFade(enable)
  else: ddcore.enableDepthFade(enable)

proc bSetStyle(b: Backend; style: Style) =
  case b
  of bkC: cSetStyle(toC(style))
  else: ddcore.setStyle(style)

proc bResetStyle(b: Backend) =
  case b
  of bkC: cResetStyle()
  else: ddcore.resetStyle()

proc bBeginFrame(b: Backend; now: float64; width, height: int) =
  case b
  of bkC: cBeginFrame(now, cint(width), cint(height))
  else: ddcore.beginFrame(now, width, height)

proc bEndFrame(b: Backend) =
  case b
  of bkC: cEndFrame()
  else: ddcore.endFrame()

proc bColor(b: Backend; c: Rgba) =
  case b
  of bkC: cColor(toC(c))
  else: ddcore.color(c)

proc bPushColor(b: Backend; c: Rgba) =
  case b
  of bkC: cPushColor(toC(c))
  else: ddcore.pushColor(c)

proc bPopColors(b: Backend; num: int) =
  case b
  of bkC: cPopColors(cint(num))
  else: ddcore.popColors(num)

proc bClearTimed(b: Backend) =
  case b
  of bkC: cClearTimed()
  else: ddcore.clearTimed()

proc bLine(b: Backend; a, c: Vec3) =
  case b
  of bkC: cLine(toC(a), toC(c))
  of bkNim: ddcore.line(a, c)
  of bkDebug: debugdraw.line(a, c)

proc bLineDashed(b: Backend; a, c: Vec3) =
  case b
  of bkC: cLineDashed(toC(a), toC(c))
  of bkNim: ddcore.lineDashed(a, c)
  of bkDebug: debugdraw.lineDashed(a, c)

proc bPoint(b: Backend; p: Vec3; size: float32) =
  case b
  of bkC: cPoint(toC(p), size)
  of bkNim: ddcore.point(p, size)
  of bkDebug: debugdraw.point(p, size)

proc bAabb(b: Backend; mn, mx: Vec3) =
  case b
  of bkC: cAabb(toC(mn), toC(mx))
  of bkNim: ddcore.aabb(mn, mx)
  of bkDebug: debugdraw.aabb(mn, mx)

proc bAabbCorners(b: Backend; mn, mx: Vec3) =
  case b
  of bkC: cAabbCorners(toC(mn), toC(mx))
  of bkNim: ddcore.aabbCorners(mn, mx)
  of bkDebug: debugdraw.aabbCorners(mn, mx)

proc bBox(b: Backend; center, half: Vec3) =
  case b
  of bkC: cBox(toC(center), toC(half))
  of bkNim: ddcore.box(center, half)
  of bkDebug: debugdraw.box(center, half)

proc bObb(b: Backend; center, axisX, axisY, axisZ: Vec3) =
  case b
  of bkC: cObb(toC(center), toC(axisX), toC(axisY), toC(axisZ))
  of bkNim: ddcore.obb(center, axisX, axisY, axisZ)
  of bkDebug: debugdraw.obb(center, axisX, axisY, axisZ)

proc bSphere(b: Backend; center: Vec3; radius: float32) =
  case b
  of bkC: cSphere(toC(center), radius)
  of bkNim: ddcore.sphere(center, radius)
  of bkDebug: debugdraw.sphere(center, radius)

proc bSphereEx(b: Backend; center: Vec3; radius: float32; segments: int) =
  case b
  of bkC: cSphereEx(toC(center), radius, cint(segments))
  of bkNim: ddcore.sphereEx(center, radius, segments)
  of bkDebug: debugdraw.sphereEx(center, radius, segments)

proc bCapsule(b: Backend; base, tip: Vec3; radius: float32) =
  case b
  of bkC: cCapsule(toC(base), toC(tip), radius)
  of bkNim: ddcore.capsule(base, tip, radius)
  of bkDebug: debugdraw.capsule(base, tip, radius)

proc bCone(b: Backend; apex, baseCenter: Vec3; radius: float32;
    segments: int) =
  case b
  of bkC: cCone(toC(apex), toC(baseCenter), radius, cint(segments))
  of bkNim: ddcore.cone(apex, baseCenter, radius, segments)
  of bkDebug: debugdraw.cone(apex, baseCenter, radius, segments)

proc bCircle(b: Backend; center, normal: Vec3; radius: float32;
    segments: int) =
  case b
  of bkC: cCircle(toC(center), toC(normal), radius, cint(segments))
  of bkNim: ddcore.circle(center, normal, radius, segments)
  of bkDebug: debugdraw.circle(center, normal, radius, segments)

proc bRay(b: Backend; origin, direction: Vec3; length: float32) =
  case b
  of bkC: cRay(toC(origin), toC(direction), length)
  of bkNim: ddcore.ray(origin, direction, length)
  of bkDebug: debugdraw.ray(origin, direction, length)

proc bFrustum(b: Backend; invViewProj: Mat4) =
  case b
  of bkC:
    var flat = matToFlat(invViewProj)
    cFrustum(addr flat[0])
  of bkNim: ddcore.frustum(invViewProj)
  of bkDebug: debugdraw.frustum(invViewProj)

proc bTriangle(b: Backend; a, c, d: Vec3) =
  case b
  of bkC: cTriangle(toC(a), toC(c), toC(d))
  of bkNim: ddcore.triangle(a, c, d)
  of bkDebug: debugdraw.triangle(a, c, d)

proc bNormal(b: Backend; pos, dir: Vec3) =
  case b
  of bkC: cNormal(toC(pos), toC(dir))
  of bkNim: ddcore.normal(pos, dir)
  of bkDebug: debugdraw.normal(pos, dir)

proc bAxes(b: Backend; origin, axisX, axisY, axisZ: Vec3; length: float32) =
  case b
  of bkC: cAxes(toC(origin), toC(axisX), toC(axisY), toC(axisZ), length)
  of bkNim: ddcore.axes(origin, axisX, axisY, axisZ, length)
  of bkDebug: debugdraw.axes(origin, axisX, axisY, axisZ, length)

proc bGrid(b: Backend; center: Vec3; cellSize: float32; cells: int;
    majorColor, minorColor: Rgba; subdivisions: int) =
  case b
  of bkC: cGrid(toC(center), cellSize, cint(cells), toC(majorColor),
      toC(minorColor), cint(subdivisions))
  of bkNim: ddcore.grid(center, cellSize, cells, majorColor, minorColor,
      subdivisions)
  of bkDebug: debugdraw.grid(center, cellSize, cells, majorColor, minorColor,
      subdivisions)

proc bPrism(b: Backend; center: Vec3; radius, height: float32;
    normal: Vec3; segments: int) =
  case b
  of bkC: cPrism(toC(center), radius, height, toC(normal), cint(segments))
  of bkNim: ddcore.prism(center, radius, height, normal, segments)
  of bkDebug: debugdraw.prism(center, radius, height, normal, segments)

proc bCamera(b: Backend; position, forward, up: Vec3) =
  case b
  of bkC: cCamera(toC(position), toC(forward), toC(up))
  of bkNim: ddcore.camera(position, forward, up)
  of bkDebug: debugdraw.camera(position, forward, up)

proc bPosition(b: Backend; pos: Vec3; radius: float32) =
  case b
  of bkC: cPosition(toC(pos), radius)
  of bkNim: ddcore.position(pos, radius)
  of bkDebug: debugdraw.position(pos, radius)

proc bPositionDir(b: Backend; pos, dir: Vec3; radius: float32) =
  case b
  of bkC: cPositionDir(toC(pos), toC(dir), radius)
  of bkNim: ddcore.positionDir(pos, dir, radius)
  of bkDebug: debugdraw.positionDir(pos, dir, radius)

proc bBoid(b: Backend; pos, dir: Vec3) =
  case b
  of bkC: cBoid(toC(pos), toC(dir))
  of bkNim: ddcore.boid(pos, dir)
  of bkDebug: debugdraw.boid(pos, dir)

proc bDiamond(b: Backend; center, up: Vec3; size: float32) =
  case b
  of bkC: cDiamond(toC(center), toC(up), size)
  of bkNim: ddcore.diamond(center, up, size)
  of bkDebug: debugdraw.diamond(center, up, size)

proc bLineTimed(b: Backend; a, c: Vec3; lifetimeSeconds: float32) =
  case b
  of bkC: cLineTimed(toC(a), toC(c), lifetimeSeconds)
  else: ddcore.lineTimed(a, c, lifetimeSeconds)

proc bPointTimed(b: Backend; p: Vec3; size, lifetimeSeconds: float32) =
  case b
  of bkC: cPointTimed(toC(p), size, lifetimeSeconds)
  else: ddcore.pointTimed(p, size, lifetimeSeconds)

proc bSphereTimed(b: Backend; center: Vec3; radius,
    lifetimeSeconds: float32) =
  case b
  of bkC: cSphereTimed(toC(center), radius, lifetimeSeconds)
  else: ddcore.sphereTimed(center, radius, lifetimeSeconds)

proc bBoxTimed(b: Backend; center, half: Vec3; lifetimeSeconds: float32) =
  case b
  of bkC: cBoxTimed(toC(center), toC(half), lifetimeSeconds)
  else: ddcore.boxTimed(center, half, lifetimeSeconds)

proc bRayTimed(b: Backend; origin, dir: Vec3; length,
    lifetimeSeconds: float32) =
  case b
  of bkC: cRayTimed(toC(origin), toC(dir), length, lifetimeSeconds)
  else: ddcore.rayTimed(origin, dir, length, lifetimeSeconds)

proc bLabel(b: Backend; pos: Vec3; s: string) =
  case b
  of bkC:
    var text = s
    cLabel(toC(pos), toCString(text))
  else:
    ddcore.label(pos, s)

proc bLabelTimed(b: Backend; pos: Vec3; lifetimeSeconds: float32; s: string) =
  case b
  of bkC:
    var text = s
    cLabelTimed(toC(pos), lifetimeSeconds, toCString(text))
  else:
    ddcore.labelTimed(pos, lifetimeSeconds, s)

proc bLabel3d(b: Backend; pos: Vec3; scale: float32; s: string) =
  case b
  of bkC:
    var text = s
    cLabel3d(toC(pos), scale, toCString(text))
  else:
    ddcore.label3d(pos, scale, s)

proc bLabel3dTimed(b: Backend; pos: Vec3; scale, lifetimeSeconds: float32;
    s: string) =
  case b
  of bkC:
    var text = s
    cLabel3dTimed(toC(pos), scale, lifetimeSeconds, toCString(text))
  else:
    ddcore.label3dTimed(pos, scale, lifetimeSeconds, s)

# -----------------------------------------------------------------------------
# Scenes

proc setupCommon(b: Backend) =
  let cam = Camera(
    position: Vec3(x: 5.0'f32, y: 4.0'f32, z: 5.0'f32),
    target: Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32),
    up: Vec3(x: 0.0'f32, y: 1.0'f32, z: 0.0'f32),
    fovY: 60.0'f32, nearZ: 0.1'f32, farZ: 1000.0'f32)
  bSetCamera(b, cam)

proc defaultDepthFade(): DepthFade =
  result = DepthFade(enabled: false, fadeNear: 5.0'f32, fadeFar: 200.0'f32,
    minAlpha: 30'u8)

proc scenePrimitives(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bSetStyle(b, ddStyleDefault)
  bSetDepthFade(b, defaultDepthFade())
  bEnableDepthFade(b, false)
  bSetAllGroupsVisible(b, true)
  bSetGroup(b, 0)

  bColor(b, ddWhite)
  bLine(b, dd3(-4.0'f32, 0.0'f32, 0.0'f32), dd3(4.0'f32, 0.0'f32, 0.0'f32))
  bLineDashed(b, dd3(-4.0'f32, 0.0'f32, 1.0'f32),
    dd3(4.0'f32, 0.5'f32, 1.0'f32))
  bColor(b, ddCyan)
  bPoint(b, dd3(0.0'f32, 1.0'f32, 0.0'f32), 0.3'f32)
  bColor(b, ddRed)
  bAabb(b, dd3(-3.0'f32, 0.0'f32, -2.0'f32),
    dd3(-1.0'f32, 2.0'f32, 0.0'f32))
  bColor(b, ddOrange)
  bAabbCorners(b, dd3(1.0'f32, 0.0'f32, -2.0'f32),
    dd3(3.0'f32, 2.0'f32, 0.0'f32))
  bColor(b, ddGreen)
  bBox(b, dd3(0.0'f32, 1.5'f32, 2.0'f32),
    dd3(0.5'f32, 0.5'f32, 0.5'f32))
  bObb(b, dd3(-2.0'f32, 1.0'f32, 2.0'f32),
    dd3(1.0'f32, 0.0'f32, 0.0'f32),
    dd3(0.0'f32, 0.5'f32, 0.0'f32),
    dd3(0.0'f32, 0.0'f32, 0.7'f32))
  bColor(b, ddYellow)
  bSphere(b, dd3(2.0'f32, 1.0'f32, 1.0'f32), 0.6'f32)
  bSphereEx(b, dd3(-1.0'f32, 1.0'f32, 4.0'f32), 0.5'f32, 12)
  bColor(b, ddLime)
  bCapsule(b, dd3(3.0'f32, -0.5'f32, 3.0'f32),
    dd3(3.0'f32, 1.5'f32, 3.0'f32), 0.4'f32)
  bColor(b, ddBlue)
  bCone(b, dd3(0.0'f32, 3.0'f32, 0.0'f32),
    dd3(0.0'f32, 0.0'f32, 0.0'f32), 1.0'f32, 12)
  bCircle(b, dd3(5.0'f32, 0.01'f32, -2.0'f32),
    dd3(0.0'f32, 1.0'f32, 0.0'f32), 1.0'f32, 24)
  bColor(b, ddMagenta)
  bRay(b, dd3(0.0'f32, 0.1'f32, 0.0'f32),
    dd3(1.0'f32, 0.4'f32, 1.0'f32), 3.0'f32)
  let fr = m4Mul(m4Perspective(45.0'f32, 1.0'f32, 0.5'f32, 20.0'f32),
    m4Lookat(dd3(8.0'f32, 5.0'f32, -4.0'f32),
      dd3(0.0'f32, 0.0'f32, 0.0'f32),
      dd3(0.0'f32, 1.0'f32, 0.0'f32)))
  bColor(b, ddPurple)
  bFrustum(b, fr)
  bColor(b, ddTurquoise)
  bTriangle(b, dd3(-3.0'f32, 0.2'f32, -3.0'f32),
    dd3(-1.0'f32, 0.2'f32, -3.0'f32),
    dd3(-2.0'f32, 2.0'f32, -3.0'f32))
  bColor(b, ddWhite)
  bNormal(b, dd3(1.0'f32, 0.0'f32, 0.0'f32),
    dd3(0.0'f32, 1.0'f32, 0.0'f32))
  bAxes(b, dd3(0.0'f32, 0.0'f32, -4.0'f32),
    dd3(1.0'f32, 0.0'f32, 0.0'f32),
    dd3(0.0'f32, 1.0'f32, 0.0'f32),
    dd3(0.0'f32, 0.0'f32, 1.0'f32), 1.5'f32)
  bGrid(b, dd3(0.0'f32, 0.0'f32, 0.0'f32), 1.0'f32, 4,
    rgb(100, 100, 100), rgb(50, 50, 50), 2)
  bColor(b, ddPurple)
  bPrism(b, dd3(4.0'f32, 0.0'f32, -4.0'f32), 0.8'f32, 0.0'f32,
    dd3(0.0'f32, 1.0'f32, 0.0'f32), 5)
  bColor(b, ddCyan)
  bPrism(b, dd3(6.0'f32, 0.0'f32, -4.0'f32), 0.8'f32, 0.0'f32,
    dd3(0.0'f32, 1.0'f32, 0.0'f32), 6)
  bColor(b, ddGreen)
  bPrism(b, dd3(5.0'f32, 0.0'f32, -6.0'f32), 0.6'f32, -1.5'f32,
    dd3(0.0'f32, 1.0'f32, 0.0'f32), 6)
  bColor(b, ddYellow2)
  bPrism(b, dd3(1.0'f32, 0.0'f32, -6.0'f32), 0.6'f32, 1.0'f32,
    dd3(0.0'f32, 1.0'f32, 0.0'f32), 6)
  bColor(b, ddOrange)
  bCamera(b, dd3(8.0'f32, 5.0'f32, -4.0'f32),
    dd3(-8.0'f32, -5.0'f32, 4.0'f32),
    dd3(0.0'f32, 1.0'f32, 0.0'f32))
  bColor(b, rgba(255, 160, 80, 200))
  bPosition(b, dd3(-6.0'f32, 3.0'f32, 2.0'f32), 0.6'f32)
  bPositionDir(b, dd3(-8.0'f32, -3.0'f32, 2.0'f32),
    dd3(1.0'f32, 0.0'f32, 0.0'f32), 0.5'f32)
  bColor(b, ddMagenta)
  bBoid(b, dd3(6.0'f32, 0.1'f32, 0.0'f32),
    dd3(-1.0'f32, 0.0'f32, -0.5'f32))
  bColor(b, ddCyan)
  bDiamond(b, dd3(-4.0'f32, 1.0'f32, -4.0'f32),
    dd3(0.0'f32, 1.0'f32, 0.0'f32), 0.4'f32)

  bPushColor(b, ddRed)
  bLine(b, dd3(-4.0'f32, 2.0'f32, 0.0'f32),
    dd3(-3.0'f32, 2.0'f32, 0.0'f32))
  bColor(b, ddGreen)
  bLine(b, dd3(-4.0'f32, 2.2'f32, 0.0'f32),
    dd3(-3.0'f32, 2.2'f32, 0.0'f32))
  bPopColors(b, 1)
  bLine(b, dd3(-4.0'f32, 2.4'f32, 0.0'f32),
    dd3(-3.0'f32, 2.4'f32, 0.0'f32))
  bEndFrame(b)

proc sceneTimedDraw(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, ddYellow)
  bLineTimed(b, dd3(-3.0'f32, 1.0'f32, 0.0'f32),
    dd3(3.0'f32, 1.0'f32, 0.0'f32), 0.5'f32)
  bLineTimed(b, dd3(-3.0'f32, 1.5'f32, 0.0'f32),
    dd3(3.0'f32, 1.5'f32, 0.0'f32), 0.2'f32)
  bColor(b, ddCyan)
  bPointTimed(b, dd3(0.0'f32, 2.0'f32, 0.0'f32), 0.4'f32, 0.5'f32)
  bColor(b, ddRed)
  bSphereTimed(b, dd3(1.0'f32, 1.0'f32, 0.0'f32), 0.5'f32, 0.5'f32)
  bColor(b, ddGreen)
  bBoxTimed(b, dd3(-1.0'f32, 1.0'f32, 1.0'f32),
    dd3(0.3'f32, 0.3'f32, 0.3'f32), 0.5'f32)
  bColor(b, ddBlue)
  bRayTimed(b, dd3(0.0'f32, 0.0'f32, 0.0'f32),
    dd3(1.0'f32, 0.0'f32, 0.0'f32), 2.0'f32, 0.5'f32)
  bColor(b, ddWhite)
  bLabelTimed(b, dd3(0.0'f32, 2.5'f32, 0.0'f32), 0.5'f32, "timed label")
  bLabelTimed(b, dd3(0.0'f32, 2.8'f32, 0.0'f32), 0.2'f32, "short timed")
  bColor(b, ddMagenta)
  bLabel3dTimed(b, dd3(1.0'f32, 3.0'f32, 0.0'f32), 0.02'f32, 0.5'f32, "T3D")
  bColor(b, ddWhite)
  bLine(b, dd3(-2.0'f32, 0.0'f32, 0.0'f32),
    dd3(2.0'f32, 0.0'f32, 0.0'f32))
  bEndFrame(b)

proc sceneTimedMid(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, ddCyan)
  bLine(b, dd3(-2.0'f32, -1.0'f32, 0.0'f32),
    dd3(2.0'f32, -1.0'f32, 0.0'f32))
  bEndFrame(b)

proc sceneTimedExpire(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bEndFrame(b)

proc sceneTimedClear(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, ddWhite)
  bLineTimed(b, dd3(-2.0'f32, 0.0'f32, 0.0'f32),
    dd3(2.0'f32, 0.0'f32, 0.0'f32), 5.0'f32)
  bLabelTimed(b, dd3(0.0'f32, 1.0'f32, 0.0'f32), 5.0'f32, "will clear")
  bClearTimed(b)
  bEndFrame(b)

proc sceneGroupsA(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bSetGroup(b, 0)
  bColor(b, ddWhite)
  bLine(b, dd3(-2.0'f32, 0.0'f32, 0.0'f32),
    dd3(2.0'f32, 0.0'f32, 0.0'f32))
  bSetGroup(b, 1)
  bColor(b, ddRed)
  bLine(b, dd3(-2.0'f32, 1.0'f32, 0.0'f32),
    dd3(2.0'f32, 1.0'f32, 0.0'f32))
  bLabel(b, dd3(0.0'f32, 1.5'f32, 0.0'f32), "g1 label")
  bSetGroup(b, 2)
  bColor(b, ddGreen)
  bLine(b, dd3(-2.0'f32, 2.0'f32, 0.0'f32),
    dd3(2.0'f32, 2.0'f32, 0.0'f32))
  bSetGroup(b, 0)
  bSetGroupVisible(b, 1, false)
  bSetGroup(b, 1)
  bLine(b, dd3(-2.0'f32, 1.2'f32, 0.0'f32),
    dd3(2.0'f32, 1.2'f32, 0.0'f32))
  bSetGroup(b, 3)
  bColor(b, ddCyan)
  bLine(b, dd3(-2.0'f32, 3.0'f32, 0.0'f32),
    dd3(2.0'f32, 3.0'f32, 0.0'f32))
  bSetGroupVisible(b, 3, false)
  bSetGroup(b, 0)
  bEndFrame(b)

proc sceneGroupsAllOff(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bSetAllGroupsVisible(b, false)
  bSetGroup(b, 0)
  bColor(b, ddYellow)
  bLine(b, dd3(-2.0'f32, 0.5'f32, 0.0'f32),
    dd3(2.0'f32, 0.5'f32, 0.0'f32))
  bLabel(b, dd3(0.0'f32, 0.8'f32, 0.0'f32), "hidden")
  bSetGroup(b, 2)
  bLine(b, dd3(-2.0'f32, 2.5'f32, 0.0'f32),
    dd3(2.0'f32, 2.5'f32, 0.0'f32))
  bSetGroup(b, 0)
  bEndFrame(b)

proc sceneGroupsRestore(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bSetAllGroupsVisible(b, true)
  bSetGroupVisible(b, 1, false)
  bSetGroup(b, 0)
  bColor(b, ddMagenta)
  bLine(b, dd3(-2.0'f32, -0.5'f32, 0.0'f32),
    dd3(2.0'f32, -0.5'f32, 0.0'f32))
  bSetGroup(b, 1)
  bLine(b, dd3(-2.0'f32, 1.0'f32, 0.0'f32),
    dd3(2.0'f32, 1.0'f32, 0.0'f32))
  bSetGroup(b, 4)
  bColor(b, ddWhite)
  bLine(b, dd3(-1.0'f32, 1.0'f32, 0.0'f32),
    dd3(1.0'f32, 1.0'f32, 0.0'f32))
  bSetGroup(b, 0)
  bEndFrame(b)

proc sceneDepthFade(b: Backend; now: float64) =
  setupCommon(b)
  bSetDepthFade(b, DepthFade(enabled: true, fadeNear: 2.0'f32,
    fadeFar: 8.0'f32, minAlpha: 30'u8))
  bEnableDepthFade(b, true)
  bBeginFrame(b, now, W, H)
  bColor(b, ddWhite)
  bLine(b, dd3(-3.0'f32, 0.0'f32, 3.0'f32),
    dd3(3.0'f32, 0.0'f32, 3.0'f32))
  bLine(b, dd3(-4.0'f32, 2.0'f32, -8.0'f32),
    dd3(4.0'f32, 2.0'f32, -8.0'f32))
  bSphere(b, dd3(0.0'f32, 1.0'f32, 0.0'f32), 0.5'f32)
  bLabel(b, dd3(0.0'f32, 1.5'f32, 0.0'f32), "fade label")
  bLabel(b, dd3(0.0'f32, 3.0'f32, -8.0'f32), "far label")
  bColor(b, rgba(255, 255, 255, 255))
  bLabelTimed(b, dd3(0.0'f32, 2.0'f32, 0.0'f32), 10.0'f32,
    "timed no fade")
  bEndFrame(b)

proc sceneDepthFadeZero(b: Backend; now: float64) =
  setupCommon(b)
  bSetDepthFade(b, DepthFade(enabled: true, fadeNear: 0.0'f32,
    fadeFar: 1.0'f32, minAlpha: 0'u8))
  bEnableDepthFade(b, true)
  bBeginFrame(b, now, W, H)
  bColor(b, ddWhite)
  # Faded all the way to alpha 0: render_line returns before projecting.
  bLine(b, dd3(-4.0'f32, 2.0'f32, -8.0'f32),
    dd3(4.0'f32, 2.0'f32, -8.0'f32))
  bLabel(b, dd3(0.0'f32, 3.0'f32, -8.0'f32), "gone")
  bEndFrame(b)

proc sceneDepthFadeOff(b: Backend; now: float64) =
  setupCommon(b)
  bEnableDepthFade(b, false)
  bBeginFrame(b, now, W, H)
  bColor(b, ddWhite)
  bLine(b, dd3(-4.0'f32, 2.0'f32, -8.0'f32),
    dd3(4.0'f32, 2.0'f32, -8.0'f32))
  bEndFrame(b)

proc sceneStyle(b: Backend; now: float64) =
  setupCommon(b)
  bEnableDepthFade(b, false)
  bBeginFrame(b, now, W, H)
  bSetStyle(b, Style(thickness: 3.0'f32, stipple: ddStippleSolid,
    stipplePx: 16'u8, stippleSpeed: 0.0'f32))
  bColor(b, ddRed)
  bLine(b, dd3(-4.0'f32, 0.0'f32, 0.0'f32),
    dd3(4.0'f32, 0.0'f32, 0.0'f32))
  bBox(b, dd3(0.0'f32, 1.0'f32, 0.0'f32),
    dd3(0.5'f32, 0.5'f32, 0.5'f32))
  bSetStyle(b, Style(thickness: 1.0'f32, stipple: ddStippleDash,
    stipplePx: 16'u8, stippleSpeed: 0.0'f32))
  bColor(b, ddCyan)
  bLine(b, dd3(-4.0'f32, 1.0'f32, 0.0'f32),
    dd3(4.0'f32, 1.0'f32, 0.0'f32))
  bBox(b, dd3(2.0'f32, 2.0'f32, 0.0'f32),
    dd3(0.4'f32, 0.4'f32, 0.4'f32))
  bSetStyle(b, Style(thickness: 2.0'f32, stipple: ddStippleDot,
    stipplePx: 12'u8, stippleSpeed: 8.0'f32))
  bColor(b, ddYellow)
  bLine(b, dd3(-4.0'f32, 2.0'f32, 0.0'f32),
    dd3(4.0'f32, 2.0'f32, 0.0'f32))
  bSetStyle(b, Style(thickness: 4.0'f32, stipple: ddStippleDashDot,
    stipplePx: 20'u8, stippleSpeed: -6.0'f32))
  bColor(b, ddMagenta)
  bCircle(b, dd3(0.0'f32, 1.0'f32, 1.0'f32),
    dd3(0.0'f32, 1.0'f32, 0.0'f32), 1.0'f32, 16)
  bSetStyle(b, Style(thickness: 0.0'f32, stipple: 0'u8,
    stipplePx: 0'u8, stippleSpeed: 0.0'f32))
  bColor(b, ddWhite)
  bLine(b, dd3(-4.0'f32, -1.0'f32, 0.0'f32),
    dd3(4.0'f32, -1.0'f32, 0.0'f32))
  bLine(b, dd3(0.0'f32, 0.0'f32, 0.0'f32),
    dd3(0.001'f32, 0.0'f32, 0.0'f32))
  bResetStyle(b)
  bColor(b, ddGreen)
  bLine(b, dd3(-4.0'f32, -2.0'f32, 0.0'f32),
    dd3(4.0'f32, -2.0'f32, 0.0'f32))
  bEndFrame(b)

proc sceneText(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, ddYellow)
  bLabel(b, dd3(0.0'f32, 1.0'f32, 0.0'f32), "hello dd label")
  bColor(b, ddCyan)
  bLabelTimed(b, dd3(0.0'f32, 0.0'f32, 0.0'f32), 10.0'f32,
    "timed hello")
  bColor(b, ddWhite)
  bLabel(b, dd3(0.0'f32, 2.0'f32, 0.0'f32),
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!@$%^&*()_+-=[]{}|;:',.<>/?`~ more text to exceed one hundred twenty eight chars total and be truncated")
  bColor(b, ddLime)
  bLabel3d(b, dd3(-3.0'f32, 3.0'f32, 0.0'f32), 0.02'f32, "hello\ndd3d v5")
  bColor(b, ddWhite)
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
    bLabel3d(b, dd3(-4.0'f32, 2.0'f32 - float32(row) * 0.35'f32, 0.0'f32),
      0.015'f32, chunk)
    start = endp
    inc row
  var longStr = ""
  for i in 0 ..< 140:
    longStr.add "ab"
  bLabel3d(b, dd3(0.0'f32, 3.5'f32, 0.0'f32), 0.01'f32, longStr)
  bLabel3dTimed(b, dd3(1.0'f32, 3.0'f32, 0.0'f32), 0.01'f32, 10.0'f32,
    "timed 3d")
  bEndFrame(b)

proc sceneClipping(b: Backend; now: float64) =
  let cam = Camera(
    position: Vec3(x: 0.0'f32, y: 0.0'f32, z: 5.0'f32),
    target: Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32),
    up: Vec3(x: 0.0'f32, y: 1.0'f32, z: 0.0'f32),
    fovY: 60.0'f32, nearZ: 0.5'f32, farZ: 10.0'f32)
  bSetCamera(b, cam)
  bBeginFrame(b, now, W, H)
  bColor(b, ddWhite)
  # Inside to inside.
  bLine(b, dd3(-1.0'f32, -1.0'f32, 0.0'f32),
    dd3(1.0'f32, 1.0'f32, 0.0'f32))
  # Crosses the near plane (one endpoint behind the camera).
  bLine(b, dd3(0.0'f32, 0.0'f32, 6.0'f32),
    dd3(0.0'f32, 0.0'f32, 0.0'f32))
  # Entirely behind the camera.
  bLine(b, dd3(-1.0'f32, 0.0'f32, 6.0'f32),
    dd3(1.0'f32, 0.0'f32, 7.0'f32))
  # Crosses the far plane.
  bLine(b, dd3(0.0'f32, 0.5'f32, 0.0'f32),
    dd3(0.0'f32, 0.5'f32, -10.0'f32))
  # Entirely beyond the far plane.
  bLine(b, dd3(-1.0'f32, -0.5'f32, -12.0'f32),
    dd3(1.0'f32, -0.5'f32, -15.0'f32))
  # Outside the right plane, both endpoints.
  bLine(b, dd3(100.0'f32, 0.0'f32, 0.0'f32),
    dd3(120.0'f32, 0.0'f32, 0.0'f32))
  # Crosses the right plane.
  bLine(b, dd3(100.0'f32, 0.0'f32, 0.0'f32),
    dd3(0.0'f32, 0.0'f32, 0.0'f32))
  # Outside the left/top planes.
  bLine(b, dd3(-100.0'f32, 100.0'f32, 0.0'f32),
    dd3(-120.0'f32, 120.0'f32, 0.0'f32))
  # Crosses near and right planes together.
  bLine(b, dd3(10.0'f32, 0.0'f32, 6.0'f32),
    dd3(0.0'f32, 0.0'f32, 0.0'f32))
  # Exactly on the near plane threshold.
  bLine(b, dd3(-1.0'f32, 0.0'f32, 4.5'f32),
    dd3(1.0'f32, 0.0'f32, 4.5'f32))
  bEndFrame(b)

proc sceneCapLines(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, ddRed)
  var i = 0
  while i < ddLineCapacity + 4:
    bLine(b, dd3(1000.0'f32, 0.0'f32, 0.0'f32),
      dd3(1001.0'f32, 0.0'f32, 0.0'f32))
    inc i
  bEndFrame(b)

proc sceneCapTimed(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, ddCyan)
  var i = 0
  while i < ddTimedCapacity + 4:
    bLineTimed(b, dd3(1000.0'f32, 0.0'f32, 0.0'f32),
      dd3(1001.0'f32, 0.0'f32, 0.0'f32), 10.0'f32)
    inc i
  bEndFrame(b)

proc sceneCapLabels(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, ddWhite)
  var i = 0
  while i < ddLabelCapacity + 4:
    bLabel(b, dd3(0.0'f32, 0.0'f32, 0.0'f32), "x")
    inc i
  bEndFrame(b)

proc sceneCapTimedLabels(b: Backend; now: float64) =
  setupCommon(b)
  bBeginFrame(b, now, W, H)
  bColor(b, ddWhite)
  var i = 0
  while i < ddTLabelCapacity + 4:
    bLabelTimed(b, dd3(0.0'f32, 0.0'f32, 0.0'f32), 10.0'f32, "y")
    inc i
  bEndFrame(b)

# -----------------------------------------------------------------------------
# Frame runner and comparison

proc pairBegin() =
  gCCtx = cCreateContext(rendererHandle(gRenderer))
  gNCtx = ddcore.createContext(rendererHandle(gRenderer))
  assert gCCtx != nil
  assert gNCtx != nil
  cSetViewport(cint(W), cint(H))
  ddcore.setViewport(W, H)

proc pairEnd() =
  cDestroyContext(gCCtx)
  gCCtx = nil
  ddcore.destroyContext(gNCtx)
  gNCtx = nil

proc pairStep(scene: SceneProc; name: string; now: float64;
    nimBackend = bkNim) =
  let total = W * H * 4
  rendererClear(gRenderer, 0'u8, 0'u8, 0'u8, 255'u8)
  scene(bkC, now)
  let cStats = cStatsNow()
  gLastCStats = cStats
  var cpix = newSeq[uint8](total)
  var gotC = rendererRead(gRenderer, addr cpix[0], cint(total))
  assert gotC == cint(total)

  rendererClear(gRenderer, 0'u8, 0'u8, 0'u8, 255'u8)
  scene(nimBackend, now)
  let nStats = ddcore.getStats()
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
      if cpix[i] != 0'u8:
        inc nonBlack
    assert nonBlack > 0, &(name, " drew no pixels")

# -----------------------------------------------------------------------------
# Math bit checks

proc sameBits(a, b: float32): bool =
  result = cast[uint32](a) == cast[uint32](b)

proc checkMat(name: string; c, n: Mat4) =
  for col in 0 ..< 4:
    for row in 0 ..< 4:
      assert sameBits(c.m[col][row], n.m[col][row]),
        &(name, " m[", col, "][", row, "] C=", c.m[col][row],
          " Nim=", n.m[col][row])

proc checkVec4(name: string; c: Vec4; n: Vec4) =
  assert sameBits(c.x, n.x), &(name, " x")
  assert sameBits(c.y, n.y), &(name, " y")
  assert sameBits(c.z, n.z), &(name, " z")
  assert sameBits(c.w, n.w), &(name, " w")

proc checkMatFlat(name: string; c: array[16, float32]; n: Mat4) =
  checkMat(name, flatToMat(c), n)

proc checkMath() =
  # identity
  var cF = default(array[16, float32])
  cM4Identity(addr cF[0])
  checkMatFlat("m4Identity", cF, m4Identity())

  # lookat
  let eyes = [
    dd3(5.0'f32, 4.0'f32, 5.0'f32),
    dd3(8.0'f32, 5.0'f32, -4.0'f32),
    dd3(0.0'f32, 0.0'f32, 5.0'f32),
    dd3(-1.5'f32, 2.25'f32, 3.5'f32)]
  let targets = [
    dd3(0.0'f32, 0.0'f32, 0.0'f32),
    dd3(0.0'f32, 0.0'f32, 0.0'f32),
    dd3(0.0'f32, 0.0'f32, 0.0'f32),
    dd3(0.5'f32, -1.0'f32, 2.0'f32)]
  let ups = [
    dd3(0.0'f32, 1.0'f32, 0.0'f32),
    dd3(0.0'f32, 1.0'f32, 0.0'f32),
    dd3(0.0'f32, 1.0'f32, 0.0'f32),
    dd3(0.20000000298023224'f32, 0.9797959'f32, 0.0'f32)]
  for i in 0 ..< eyes.len:
    var cLook = default(array[16, float32])
    cM4Lookat(toC(eyes[i]), toC(targets[i]), toC(ups[i]), addr cLook[0])
    checkMatFlat(&("m4Lookat/", i), cLook,
      m4Lookat(eyes[i], targets[i], ups[i]))

  # perspective
  let fovs = [60.0'f32, 45.0'f32, 90.0'f32, 30.0'f32]
  let aspects = [1.0'f32, 1.7770001'f32, 0.5'f32, 1.3333334'f32]
  let nears = [0.1'f32, 0.5'f32, 1.0'f32, 0.01'f32]
  let fars = [1000.0'f32, 15.0'f32, 100.0'f32, 500.0'f32]
  for i in 0 ..< fovs.len:
    var cP = default(array[16, float32])
    cM4Perspective(fovs[i], aspects[i], nears[i], fars[i], addr cP[0])
    checkMatFlat(&("m4Perspective/", i), cP,
      m4Perspective(fovs[i], aspects[i], nears[i], fars[i]))

  # multiply and transform
  let la = m4Lookat(eyes[1], targets[1], ups[1])
  let pa = m4Perspective(60.0'f32, 1.7770001'f32, 0.1'f32, 1000.0'f32)
  let laF = matToFlat(la)
  let paF = matToFlat(pa)
  var cMul = default(array[16, float32])
  cM4Mul(addr paF[0], addr laF[0], addr cMul[0])
  let nMul = m4Mul(pa, la)
  checkMatFlat("m4Mul", cMul, nMul)

  let vecs = [
    Vec4(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32, w: 1.0'f32),
    Vec4(x: 1.0'f32, y: 2.0'f32, z: -3.0'f32, w: 1.0'f32),
    Vec4(x: 0.0'f32, y: 0.0'f32, z: 5.0'f32, w: 1.0'f32),
    Vec4(x: -4.0'f32, y: 1.5'f32, z: 8.0'f32, w: 1.0'f32)]
  for i in 0 ..< vecs.len:
    let v = vecs[i]
    var cv = CVec4(x: v.x, y: v.y, z: v.z, w: v.w)
    var co = CVec4(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32, w: 0.0'f32)
    cM4MulVec4(addr cMul[0], cv, addr co)
    let nv = m4MulVec4(flatToMat(cMul), v)
    checkVec4(&("m4MulVec4/", i), Vec4(x: co.x, y: co.y, z: co.z, w: co.w),
      nv)

proc checkProjection(now: float64) =
  pairBegin()
  setupCommon(bkC)
  setupCommon(bkNim)
  bBeginFrame(bkC, now, W, H)
  bBeginFrame(bkNim, now, W, H)
  let points = [
    dd3(0.0'f32, 0.0'f32, 0.0'f32),
    dd3(1.0'f32, 2.0'f32, -3.0'f32),
    dd3(-4.0'f32, 1.5'f32, 8.0'f32),
    dd3(5.0'f32, 4.0'f32, 4.9'f32),
    dd3(5.0'f32, 4.0'f32, 5.1'f32)]
  for i in 0 ..< points.len:
    var co = CVec4(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32, w: 0.0'f32)
    cProject(toC(points[i]), addr co)
    let nv = ddcore.project(points[i])
    checkVec4(&("project/", i), Vec4(x: co.x, y: co.y, z: co.z, w: co.w), nv)
  let ndc = [
    [0.0'f32, 0.0'f32],
    [-1.0'f32, -1.0'f32],
    [1.0'f32, 1.0'f32],
    [0.25'f32, -0.75'f32]]
  for i in 0 ..< ndc.len:
    var co = CVec2(x: 0.0'f32, y: 0.0'f32)
    cNdcToScreen(ndc[i][0], ndc[i][1], addr co)
    let nv = ddcore.ndcToScreen(ndc[i][0], ndc[i][1])
    assert sameBits(co.x, nv.x), &("ndcToScreen/", i, " x")
    assert sameBits(co.y, nv.y), &("ndcToScreen/", i, " y")
  pairEnd()

proc checkViewportOverloads() =
  var cw = 0'i32
  var ch = 0'i32
  cGetViewport(addr cw, addr ch)
  var nw = 0
  var nh = 0
  ddcore.getViewport(nw, nh)
  assert int(cw) == nw and int(ch) == nh
  assert nw == W and nh == H
  var ptrW = 0
  var ptrH = 0
  ddcore.getViewport(addr ptrW, addr ptrH)
  assert ptrW == W and ptrH == H

proc main() =
  assert sizeof(Rgba) == 4
  assert sizeof(CVec3) == 12
  assert sizeof(Mat4) == 64

  checkMath()

  assert SDL_Init(SDL_INIT_VIDEO)
  gRenderer = rendererNew(cint(W), cint(H))
  assert gRenderer != nil

  # Primitives (C vs Nim, then C vs debugdraw service).
  pairBegin()
  pairStep(scenePrimitives, "primitives", 1.0'f64)
  checkViewportOverloads()
  pairEnd()

  pairBegin()
  pairStep(scenePrimitives, "debugdraw", 1.0'f64, bkDebug)
  pairEnd()

  # Timed primitives across expiry and clearTimed.
  pairBegin()
  pairStep(sceneTimedDraw, "timed/draw", 10.0'f64)
  pairStep(sceneTimedMid, "timed/mid", 10.4'f64)
  pairStep(sceneTimedExpire, "timed/expire", 10.5'f64)
  pairStep(sceneTimedClear, "timed/clear", 11.0'f64)
  pairEnd()

  # Groups on/off.
  pairBegin()
  pairStep(sceneGroupsA, "groups/a", 20.0'f64)
  pairStep(sceneGroupsAllOff, "groups/all-off", 20.1'f64)
  pairStep(sceneGroupsRestore, "groups/restore", 20.2'f64)
  pairEnd()

  # Depth fade on, to zero, off.
  pairBegin()
  pairStep(sceneDepthFade, "depthFade/on", 30.0'f64)
  pairStep(sceneDepthFadeZero, "depthFade/zero", 30.1'f64)
  pairStep(sceneDepthFadeOff, "depthFade/off", 30.2'f64)
  pairEnd()

  # Thick and stippled styles, animated across frames.
  pairBegin()
  pairStep(sceneStyle, "style/0", 40.0'f64)
  pairStep(sceneStyle, "style/1", 40.125'f64)
  pairStep(sceneStyle, "style/2", 40.25'f64)
  pairEnd()

  # 2D text and 3D labels, all glyphs, truncation.
  pairBegin()
  pairStep(sceneText, "text", 50.0'f64)
  pairEnd()

  # Clipping and culling counters.
  pairBegin()
  rendererClear(gRenderer, 0'u8, 0'u8, 0'u8, 255'u8)
  sceneClipping(bkC, 60.0'f64)
  let clipStats = cStatsNow()
  assert clipStats.linesCulled > 0
  assert clipStats.linesDrawn > 0
  pairEnd()
  pairBegin()
  pairStep(sceneClipping, "clipping", 60.0'f64)
  pairEnd()

  # Capacities.
  pairBegin()
  pairStep(sceneCapLines, "capacity/lines", 65.0'f64)
  assert gLastCStats.linesSubmitted == ddLineCapacity
  assert gLastCStats.linesCulled == ddLineCapacity
  pairEnd()

  pairBegin()
  pairStep(sceneCapTimed, "capacity/timed", 66.0'f64)
  assert gLastCStats.linesSubmitted == 0
  assert gLastCStats.timedLinesActive == ddTimedCapacity
  assert gLastCStats.linesCulled == ddTimedCapacity
  pairEnd()

  pairBegin()
  pairStep(sceneCapLabels, "capacity/labels", 67.0'f64)
  assert gLastCStats.labelsDrawn == ddLabelCapacity
  pairEnd()

  pairBegin()
  pairStep(sceneCapTimedLabels, "capacity/timed-labels", 68.0'f64)
  assert gLastCStats.labelsDrawn == ddTLabelCapacity
  pairEnd()

  # Point projection bit checks need an active context pair.
  checkProjection(70.0'f64)

  rendererFree(gRenderer)
  gRenderer = nil
  SDL_Quit()
  echo "ok"

main()
