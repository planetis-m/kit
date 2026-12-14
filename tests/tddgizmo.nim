## Differential test for ddgizmo against KIT's C implementation in dd3d.h.
##
## C and Nim are driven in lockstep with the same GizmoDesc and scripted
## GizmoInput sequences. After every frame we compare the returned GizmoDelta,
## the written-back hot axis and gizmoIsDragging() exactly; the gizmo draws are
## rendered into separate software renderers and their pixels are compared.

import std/[assertions, syncio, math]
import kit/ffi/[sdl_core, vendor]
import kit/[ddcore, ddgizmo]

{.feature: "assumeSync".}

const
  glueHeader = kitDir & "/../kit-nimony/tests/c/tddgizmo_glue.h"

{.passC: "-I" & kitDir & "/kits/kit.dd".}
{.compile: "c/tddgizmo_glue.c".}
{.passL: "-lm".}

const
  W = 320
  H = 240
  screenSize = 120.0'f32
  vpX = 12.0'f32
  vpY = 7.0'f32

type
  TddRenderer {.importc: "TddgizmoRenderer", header: glueHeader,
      incompleteStruct.} = object
  CCtx {.importc: "dd_context", header: glueHeader, incompleteStruct.} = object

  CVec3 {.bycopy, importc: "dd_vec3", header: glueHeader.} = object
    x*, y*, z*: float32

  CCamera {.bycopy, importc: "dd_camera_t", header: glueHeader.} = object
    position*, target*, up*: CVec3
    fov_y*, near_z*, far_z*: float32

  CGizmoDesc {.bycopy, importc: "dd_gizmoDesc", header: glueHeader.} = object
    origin*: CVec3
    axis_x*, axis_y*, axis_z*: CVec3
    screen_size*: float32
    scale*, scale_x*, scale_y*, scale_z*: float32
    hot_axis*: int32

  CGizmoInput {.bycopy, importc: "dd_gizmoInput", header: glueHeader.} = object
    mouse_x*, mouse_y*: float32
    mouse_down*, mouse_pressed*, mouse_released*: bool
    vp_x*, vp_y*: float32

  CGizmoDelta {.bycopy, importc: "dd_gizmoDelta", header: glueHeader.} = object
    active*: bool
    part*: int32
    translate*: CVec3
    rotate*: float32
    scale*: float32

  UpdateKind = enum
    ukTranslate
    ukTranslate2D
    ukRotate
    ukRotate2D
    ukScale

  ScreenPos = object
    x*, y*: float32

# Renderer helpers from the C glue (also compiles dd3d.h for the C reference).
proc rendererNew(width, height: cint): nil ptr TddRenderer
  {.importc: "tddgizmo_renderer_new", cdecl.}
proc rendererFree(r: nil ptr TddRenderer)
  {.importc: "tddgizmo_renderer_free", cdecl.}
proc rendererHandle(r: nil ptr TddRenderer): nil ptr SDL_Renderer
  {.importc: "tddgizmo_renderer_handle", cdecl.}
proc rendererClear(r: nil ptr TddRenderer; cr, cg, cb, ca: uint8)
  {.importc: "tddgizmo_renderer_clear", cdecl.}
proc rendererRead(r: nil ptr TddRenderer; pixels: ptr uint8; capacity: cint): cint
  {.importc: "tddgizmo_renderer_read", cdecl.}

# C reference API (dd3d.h).
proc cCreateContext(renderer: nil ptr SDL_Renderer): nil ptr CCtx
  {.importc: "dd_createContext", header: glueHeader, cdecl.}
proc cDestroyContext(ctx: nil ptr CCtx)
  {.importc: "dd_destroyContext", header: glueHeader, cdecl.}
proc cSetCamera(cam: ptr CCamera)
  {.importc: "dd_setCamera", header: glueHeader, cdecl.}
proc cSetViewport(w, h: cint)
  {.importc: "dd_setViewport", header: glueHeader, cdecl.}
proc cBeginFrame(now: cdouble; width, height: cint)
  {.importc: "dd_beginFrame", header: glueHeader, cdecl.}
proc cEndFrame()
  {.importc: "dd_endFrame", header: glueHeader, cdecl.}
proc cGizmoUpdateTranslate(g: ptr CGizmoDesc; inp: ptr CGizmoInput;
    delta: ptr CGizmoDelta)
  {.importc: "dd_gizmoUpdateTranslate", header: glueHeader, cdecl.}
proc cGizmoUpdateTranslate2D(g: ptr CGizmoDesc; inp: ptr CGizmoInput;
    delta: ptr CGizmoDelta)
  {.importc: "dd_gizmoUpdateTranslate2D", header: glueHeader, cdecl.}
proc cGizmoUpdateRotate(g: ptr CGizmoDesc; inp: ptr CGizmoInput;
    delta: ptr CGizmoDelta)
  {.importc: "dd_gizmoUpdateRotate", header: glueHeader, cdecl.}
proc cGizmoUpdateRotate2D(g: ptr CGizmoDesc; inp: ptr CGizmoInput;
    delta: ptr CGizmoDelta)
  {.importc: "dd_gizmoUpdateRotate2D", header: glueHeader, cdecl.}
proc cGizmoUpdateScale(g: ptr CGizmoDesc; inp: ptr CGizmoInput;
    delta: ptr CGizmoDelta)
  {.importc: "dd_gizmoUpdateScale", header: glueHeader, cdecl.}
proc cGizmoTranslate(g: ptr CGizmoDesc)
  {.importc: "dd_gizmoTranslate", header: glueHeader, cdecl.}
proc cGizmoRotate(g: ptr CGizmoDesc)
  {.importc: "dd_gizmoRotate", header: glueHeader, cdecl.}
proc cGizmoScale(g: ptr CGizmoDesc)
  {.importc: "dd_gizmoScale", header: glueHeader, cdecl.}
proc cGizmoIsDragging(): bool
  {.importc: "dd_gizmoIsDragging", header: glueHeader, cdecl.}

var rendererC: nil ptr TddRenderer = nil
var rendererN: nil ptr TddRenderer = nil
var ctxC: nil ptr CCtx = nil
var ctxN: nil ptr Context = nil

proc toC(v: Vec3): CVec3 =
  result = CVec3(x: v.x, y: v.y, z: v.z)

proc toC(cam: Camera): CCamera =
  result = CCamera(
    position: toC(cam.position),
    target: toC(cam.target),
    up: toC(cam.up),
    fov_y: cam.fovY,
    near_z: cam.nearZ,
    far_z: cam.farZ)

proc toC(g: GizmoDesc): CGizmoDesc =
  result = CGizmoDesc(
    origin: toC(g.origin),
    axis_x: toC(g.axisX),
    axis_y: toC(g.axisY),
    axis_z: toC(g.axisZ),
    screen_size: g.screenSize,
    scale: g.scale,
    scale_x: g.scaleX,
    scale_y: g.scaleY,
    scale_z: g.scaleZ,
    hot_axis: int32(ord(g.hotAxis)))

proc toC(inp: GizmoInput): CGizmoInput =
  result = CGizmoInput(
    mouse_x: inp.mouseX,
    mouse_y: inp.mouseY,
    mouse_down: inp.mouseDown,
    mouse_pressed: inp.mousePressed,
    mouse_released: inp.mouseReleased,
    vp_x: inp.vpX,
    vp_y: inp.vpY)

proc sameBits(a, b: float32): bool =
  result = cast[uint32](a) == cast[uint32](b)

proc makeInput(x, y: float32; down, pressed, released: bool): GizmoInput =
  result = GizmoInput(mouseX: x, mouseY: y, mouseDown: down,
    mousePressed: pressed, mouseReleased: released, vpX: vpX, vpY: vpY)

proc compareDelta(cdelta: CGizmoDelta; ndelta: GizmoDelta) =
  assert cdelta.active == ndelta.active
  assert cdelta.part == int32(ord(ndelta.part))
  assert sameBits(cdelta.translate.x, ndelta.translate.x)
  assert sameBits(cdelta.translate.y, ndelta.translate.y)
  assert sameBits(cdelta.translate.z, ndelta.translate.z)
  assert sameBits(cdelta.rotate, ndelta.rotate)
  assert sameBits(cdelta.scale, ndelta.scale)

proc comparePixels(label: string) =
  let total = W * H * 4
  var pixC = newSeq[uint8](total)
  var pixN = newSeq[uint8](total)
  let gotC = rendererRead(rendererC, addr pixC[0], cint(total))
  let gotN = rendererRead(rendererN, addr pixN[0], cint(total))
  assert gotC == cint(total)
  assert gotN == cint(total)
  var diffCount = 0
  var maxDiff = 0
  for i in 0 ..< total:
    let a = int(pixC[i])
    let b = int(pixN[i])
    if a != b:
      inc diffCount
      let d = abs(a - b)
      if d > maxDiff:
        maxDiff = d
  if diffCount != 0:
    echo &(label, ": differing bytes=", diffCount, " max difference=", maxDiff)
  assert diffCount == 0
  # Both renders must contain actual gizmo pixels, not just the clear color.
  var nonBg = 0
  for i in 0 ..< total:
    let channel = i mod 4
    let bg = if channel == 0 or channel == 1: 18'u8
      elif channel == 2: 22'u8
      else: 255'u8
    if pixC[i] != bg:
      inc nonBg
  assert nonBg > 0

proc drawCompare(kind: UpdateKind; cdesc: CGizmoDesc; ndesc: GizmoDesc;
    label: string) =
  rendererClear(rendererC, 18'u8, 18'u8, 22'u8, 255'u8)
  rendererClear(rendererN, 18'u8, 18'u8, 22'u8, 255'u8)
  cBeginFrame(0.0'f64, cint(W), cint(H))
  beginFrame(0.0'f64, W, H)
  case kind
  of ukTranslate, ukTranslate2D:
    cGizmoTranslate(addr cdesc)
    gizmoTranslate(ndesc)
  of ukRotate, ukRotate2D:
    cGizmoRotate(addr cdesc)
    gizmoRotate(ndesc)
  of ukScale:
    cGizmoScale(addr cdesc)
    gizmoScale(ndesc)
  cEndFrame()
  endFrame()
  comparePixels(label)

proc step(kind: UpdateKind; cdesc: var CGizmoDesc; ndesc: var GizmoDesc;
    inp: GizmoInput; doDraw: bool; label: string): GizmoDelta =
  var cinp = toC(inp)
  var cdelta = CGizmoDelta()
  var ndelta = GizmoDelta()
  case kind
  of ukTranslate:
    cGizmoUpdateTranslate(addr cdesc, addr cinp, addr cdelta)
    gizmoUpdateTranslate(ndesc, inp, ndelta)
  of ukTranslate2D:
    cGizmoUpdateTranslate2D(addr cdesc, addr cinp, addr cdelta)
    gizmoUpdateTranslate2D(ndesc, inp, ndelta)
  of ukRotate:
    cGizmoUpdateRotate(addr cdesc, addr cinp, addr cdelta)
    gizmoUpdateRotate(ndesc, inp, ndelta)
  of ukRotate2D:
    cGizmoUpdateRotate2D(addr cdesc, addr cinp, addr cdelta)
    gizmoUpdateRotate2D(ndesc, inp, ndelta)
  of ukScale:
    cGizmoUpdateScale(addr cdesc, addr cinp, addr cdelta)
    gizmoUpdateScale(ndesc, inp, ndelta)
  compareDelta(cdelta, ndelta)
  assert cdesc.hot_axis == int32(ord(ndesc.hotAxis))
  assert cGizmoIsDragging() == gizmoIsDragging()
  if doDraw:
    drawCompare(kind, cdesc, ndesc, label)
  result = ndelta

proc scriptPart(kind: UpdateKind; part: GizmoAxis; start, drag1, drag2,
    drag3: ScreenPos; cdesc: var CGizmoDesc; ndesc: var GizmoDesc;
    label: string) =
  let target = int32(ord(part))
  let hoverDelta = step(kind, cdesc, ndesc,
    makeInput(start.x, start.y, false, false, false), true,
    &(label, " hover"))
  assert not hoverDelta.active
  assert hoverDelta.part == ddGizmoAxisNone
  assert cdesc.hot_axis == target
  assert int32(ord(ndesc.hotAxis)) == target
  let pressDelta = step(kind, cdesc, ndesc,
    makeInput(start.x, start.y, true, true, false), false, &(label, " press"))
  assert not pressDelta.active
  assert pressDelta.part == ddGizmoAxisNone
  assert pressDelta.scale == 1.0'f32
  assert cGizmoIsDragging()
  assert gizmoIsDragging()
  let drag1Delta = step(kind, cdesc, ndesc,
    makeInput(drag1.x, drag1.y, true, false, false), true, &(label, " drag1"))
  assert drag1Delta.active
  assert drag1Delta.part == part
  assert cdesc.hot_axis == target
  case kind
  of ukTranslate, ukTranslate2D:
    assert drag1Delta.translate.x != 0.0'f32 or
      drag1Delta.translate.y != 0.0'f32 or drag1Delta.translate.z != 0.0'f32
  of ukRotate, ukRotate2D:
    assert drag1Delta.rotate != 0.0'f32
  of ukScale:
    assert drag1Delta.scale != 1.0'f32
  let drag2Delta = step(kind, cdesc, ndesc,
    makeInput(drag2.x, drag2.y, true, false, false), false, &(label, " drag2"))
  assert drag2Delta.active
  let drag3Delta = step(kind, cdesc, ndesc,
    makeInput(drag3.x, drag3.y, true, false, false), true, &(label, " drag3"))
  assert drag3Delta.active
  let releaseDelta = step(kind, cdesc, ndesc,
    makeInput(drag3.x, drag3.y, false, false, true), true, &(label, " release"))
  assert not releaseDelta.active
  assert releaseDelta.part == ddGizmoAxisNone
  assert releaseDelta.scale == 1.0'f32
  assert cdesc.hot_axis == 0
  assert not cGizmoIsDragging()

proc scriptEmpty(kind: UpdateKind; cdesc: var CGizmoDesc;
    ndesc: var GizmoDesc; label: string) =
  let p = ScreenPos(x: 5.0'f32, y: 5.0'f32)
  let hoverDelta = step(kind, cdesc, ndesc,
    makeInput(p.x, p.y, false, false, false), true, &(label, " empty hover"))
  assert not hoverDelta.active
  assert cdesc.hot_axis == 0
  assert int32(ord(ndesc.hotAxis)) == 0
  assert not cGizmoIsDragging()
  let pressDelta = step(kind, cdesc, ndesc,
    makeInput(p.x, p.y, true, true, false), false, &(label, " empty press"))
  assert not pressDelta.active
  assert cdesc.hot_axis == 0
  assert not cGizmoIsDragging()
  assert not gizmoIsDragging()

proc testWorldScale(origin: Vec3; size: float32): float32 =
  let cam = getCamera()
  var vpW = 0
  var vpH = 0
  getViewport(vpW, vpH)
  let to = sub3(origin, cam.position)
  var d = len3(to)
  if d < 0.001'f32:
    d = 0.001'f32
  let tanHalf = tan(cam.fovY * (ddPi / 180.0'f32) * 0.5'f32)
  let ppu = float32(vpH) / (2.0'f32 * d * tanHalf)
  result = size / ppu

proc projectPoint(p: Vec3): ScreenPos =
  let cam = getCamera()
  var vpW = 0
  var vpH = 0
  getViewport(vpW, vpH)
  let fwd = norm3(sub3(cam.target, cam.position))
  let right = norm3(cross3(fwd, cam.up))
  let up = cross3(right, fwd)
  let d = sub3(p, cam.position)
  let z = dot3(d, fwd)
  let tanHalf = tan(cam.fovY * (ddPi / 180.0'f32) * 0.5'f32)
  let aspect = float32(vpW) / float32(vpH)
  let px = dot3(d, right) / (z * aspect * tanHalf)
  let py = dot3(d, up) / (z * tanHalf)
  result = ScreenPos(
    x: (px * 0.5'f32 + 0.5'f32) * float32(vpW) + vpX,
    y: (-py * 0.5'f32 + 0.5'f32) * float32(vpH) + vpY)

proc axisOf(id: GizmoAxis): Vec3 =
  case id
  of ddGizmoAxisX: result = dd3(1.0'f32, 0.0'f32, 0.0'f32)
  of ddGizmoAxisY: result = dd3(0.0'f32, 1.0'f32, 0.0'f32)
  of ddGizmoAxisZ: result = dd3(0.0'f32, 0.0'f32, 1.0'f32)
  else: result = Vec3()

proc offset(p: ScreenPos; dx, dy: float32): ScreenPos =
  result = ScreenPos(x: p.x + dx, y: p.y + dy)

proc circlePoint(center: ScreenPos; radius, theta: float32): ScreenPos =
  result = ScreenPos(
    x: center.x + radius * cos(theta),
    y: center.y - radius * sin(theta))

proc main() =
  assert SDL_Init(SDL_INIT_VIDEO)
  rendererC = rendererNew(cint(W), cint(H))
  rendererN = rendererNew(cint(W), cint(H))
  assert rendererC != nil
  assert rendererN != nil

  let cam = Camera(
    position: Vec3(x: 4.0'f32, y: 3.0'f32, z: 5.0'f32),
    target: Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32),
    up: Vec3(x: 0.0'f32, y: 1.0'f32, z: 0.0'f32),
    fovY: 60.0'f32, nearZ: 0.1'f32, farZ: 1000.0'f32)
  var cCam = toC(cam)
  ctxC = cCreateContext(rendererHandle(rendererC))
  ctxN = createContext(rendererHandle(rendererN))
  assert ctxC != nil
  assert ctxN != nil
  cSetViewport(cint(W), cint(H))
  cSetCamera(addr cCam)
  setViewport(W, H)
  setCamera(cam)

  let origin = Vec3()
  let s = testWorldScale(origin, screenSize)
  let center = projectPoint(origin)

  let baseDesc = GizmoDesc(
    origin: origin,
    axisX: dd3(1.0'f32, 0.0'f32, 0.0'f32),
    axisY: dd3(0.0'f32, 1.0'f32, 0.0'f32),
    axisZ: dd3(0.0'f32, 0.0'f32, 1.0'f32),
    screenSize: screenSize,
    scale: 1.0'f32,
    scaleX: 1.0'f32,
    scaleY: 1.0'f32,
    scaleZ: 1.0'f32,
    hotAxis: ddGizmoAxisNone)

  # --- translate 3D: arrows, planes and centre pan ---
  block translate_3d:
    var cdesc = toC(baseDesc)
    var ndesc = baseDesc
    let axes = [ddGizmoAxisX, ddGizmoAxisY, ddGizmoAxisZ]
    for axis in axes:
      let p = projectPoint(add3(origin, scale3(axisOf(axis), s * 0.45'f32)))
      scriptPart(ukTranslate, axis, p, offset(p, 14.0'f32, -9.0'f32),
        offset(p, 28.0'f32, -17.0'f32), offset(p, 43.0'f32, -26.0'f32),
        cdesc, ndesc, &("translate ", axis))
    let planePts = [
      add3(origin, scale3(add3(axisOf(ddGizmoAxisX), axisOf(ddGizmoAxisY)),
        s * 0.32'f32)),
      add3(origin, scale3(add3(axisOf(ddGizmoAxisX), axisOf(ddGizmoAxisZ)),
        s * 0.32'f32)),
      add3(origin, scale3(add3(axisOf(ddGizmoAxisY), axisOf(ddGizmoAxisZ)),
        s * 0.32'f32))]
    let planeIds = [ddGizmoAxisXy, ddGizmoAxisXz, ddGizmoAxisYz]
    for i in 0..<3:
      let p = projectPoint(planePts[i])
      scriptPart(ukTranslate, planeIds[i], p,
        offset(p, -15.0'f32, 11.0'f32), offset(p, -31.0'f32, 22.0'f32),
        offset(p, -46.0'f32, 34.0'f32), cdesc, ndesc,
        &("translate plane ", planeIds[i]))
    scriptPart(ukTranslate, ddGizmoAxisAll, center,
      offset(center, 17.0'f32, -12.0'f32),
      offset(center, 35.0'f32, -25.0'f32),
      offset(center, 52.0'f32, -38.0'f32), cdesc, ndesc, "translate all")
    scriptEmpty(ukTranslate, cdesc, ndesc, "translate")

  # --- translate 2D: centre handle ---
  block translate_2d:
    var cdesc = toC(baseDesc)
    var ndesc = baseDesc
    scriptPart(ukTranslate2D, ddGizmoAxisXy, center,
      offset(center, 18.0'f32, -13.0'f32),
      offset(center, 37.0'f32, -27.0'f32),
      offset(center, 55.0'f32, -40.0'f32), cdesc, ndesc, "translate2d")
    scriptEmpty(ukTranslate2D, cdesc, ndesc, "translate2d")

  # --- rotate 3D: axis rings and outer view ring ---
  block rotate_3d:
    var cdesc = toC(baseDesc)
    var ndesc = baseDesc
    let camNow = getCamera()
    let camVec = sub3(camNow.position, origin)
    let axes = [ddGizmoAxisX, ddGizmoAxisY, ddGizmoAxisZ]
    for axis in axes:
      let normal = axisOf(axis)
      let tangent = sub3(camVec, scale3(normal, dot3(camVec, normal)))
      let ringPt = add3(origin, scale3(norm3(tangent), s * 0.5'f32))
      let p = projectPoint(ringPt)
      scriptPart(ukRotate, axis, p, offset(p, 13.0'f32, -10.0'f32),
        offset(p, 27.0'f32, -21.0'f32), offset(p, 41.0'f32, -32.0'f32),
        cdesc, ndesc, &("rotate ", axis))

    let viewN = norm3(sub3(origin, camNow.position))
    let ref2 = if abs(viewN.x) < 0.9'f32:
        dd3(1.0'f32, 0.0'f32, 0.0'f32)
      else: dd3(0.0'f32, 1.0'f32, 0.0'f32)
    let right2 = norm3(cross3(ref2, viewN))
    let ringPt = add3(origin, scale3(right2, s * 0.54'f32))
    let ringScr = projectPoint(ringPt)
    let radius = sqrt((ringScr.x - center.x) * (ringScr.x - center.x) +
      (ringScr.y - center.y) * (ringScr.y - center.y))
    scriptPart(ukRotate, ddGizmoAxisView,
      circlePoint(center, radius, 0.0'f32),
      circlePoint(center, radius, 0.35'f32),
      circlePoint(center, radius, 0.80'f32),
      circlePoint(center, radius, 1.25'f32),
      cdesc, ndesc, "rotate view")
    scriptEmpty(ukRotate, cdesc, ndesc, "rotate")

  # --- rotate 2D: outer view ring ---
  block rotate_2d:
    var cdesc = toC(baseDesc)
    var ndesc = baseDesc
    let radius = screenSize * 0.54'f32
    scriptPart(ukRotate2D, ddGizmoAxisView,
      circlePoint(center, radius, 0.0'f32),
      circlePoint(center, radius, 0.4'f32),
      circlePoint(center, radius, 0.9'f32),
      circlePoint(center, radius, 1.4'f32),
      cdesc, ndesc, "rotate2d")
    scriptEmpty(ukRotate2D, cdesc, ndesc, "rotate2d")

  # --- scale 3D: shafts and uniform centre ---
  block scale_3d:
    var cdesc = toC(baseDesc)
    var ndesc = baseDesc
    let axes = [ddGizmoAxisX, ddGizmoAxisY, ddGizmoAxisZ]
    for axis in axes:
      let p = projectPoint(add3(origin, scale3(axisOf(axis), s * 0.45'f32)))
      scriptPart(ukScale, axis, p, offset(p, 15.0'f32, -11.0'f32),
        offset(p, 31.0'f32, -23.0'f32), offset(p, 47.0'f32, -35.0'f32),
        cdesc, ndesc, &("scale ", axis))
    scriptPart(ukScale, ddGizmoAxisAll, center,
      offset(center, 0.0'f32, -14.0'f32),
      offset(center, 0.0'f32, -29.0'f32),
      offset(center, 0.0'f32, -44.0'f32), cdesc, ndesc, "scale all")
    scriptEmpty(ukScale, cdesc, ndesc, "scale")

  cDestroyContext(ctxC)
  ctxC = nil
  destroyContext(ctxN)
  ctxN = nil
  rendererFree(rendererC)
  rendererFree(rendererN)
  rendererC = nil
  rendererN = nil
  SDL_Quit()
  echo "ok"

main()
