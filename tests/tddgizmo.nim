## Golden test for ddgizmo.
##
## Expected GizmoDelta fields, hot axis, dragging state and pixel hashes for
## every scripted step were recorded from the reference C implementation on
## 2026-12-15. Pixel hashes depend on SDL's software renderer under the same
## driver settings as tests/run.sh: SDL_VIDEO_DRIVER=dummy and
## SDL_AUDIO_DRIVER=dummy.

import std/[assertions, math, parseutils, strutils, syncio]
import kit/sdl
import kit/[ddcore, ddgizmo]
import dd_render

{.feature: "assumeSync".}

const
  W = 320
  H = 240
  ScreenSize = 120'f32
  VpX = 12'f32
  VpY = 7'f32
  GoldenPath = "tests/data/tddgizmo_golden.txt"

type
  ScreenPos = object
    x*, y*: float32

var
  gRenderer: DdRenderer = DdRenderer()
  expectedLines: seq[string] = @[]
  expectedIndex = 0

proc loadGoldens() {.raises.} =
  expectedLines = @[]
  expectedIndex = 0
  let content = readFile(GoldenPath)
  for line in splitLines(content):
    if line.len == 0 or line[0] == '#':
      continue
    expectedLines.add line

proc parseHexU32(s: string): uint32 =
  var v: uint32 = 0
  discard parseutils.parseHex(s, v)
  result = v

proc parseHexU64(s: string): uint64 =
  var v: uint64 = 0
  discard parseutils.parseHex(s, v)
  result = v

proc parseU32Bits(s: string): float32 =
  result = cast[float32](parseHexU32(s))

proc parseIntField(s: string): int =
  var v = 0
  discard parseutils.parseInt(s, v)
  result = v

proc nextFields(kind, label: string): seq[string] =
  assert expectedIndex < expectedLines.len,
    &("missing golden entry for ", kind, " ", label)
  let fields = split(expectedLines[expectedIndex], '\t')
  inc expectedIndex
  assert fields.len >= 2,
    &("malformed golden entry for ", kind, " ", label)
  assert fields[0] == kind,
    &("golden entry kind ", fields[0], " expected ", kind)
  assert fields[1] == label,
    &("golden entry label ", fields[1], " expected ", label)
  result = fields

proc closeEnough(a, b: float32): bool =
  let diff = abs(a - b)
  let scale = if abs(a) > abs(b): abs(a) else: abs(b)
  result = diff <= 1e-5 * scale or diff <= 1e-6

proc makeInput(x, y: float32; down, pressed, released: bool): GizmoInput =
  result = GizmoInput(mouseX: x, mouseY: y, mouseDown: down,
    mousePressed: pressed, mouseReleased: released, vpX: VpX, vpY: VpY)

proc checkStepGolden(label: string; desc: GizmoDesc; delta: GizmoDelta) =
  let fields = nextFields("step", label)
  assert fields.len == 11
  let expectedActive = parseIntField(fields[2]) != 0
  let expectedPart = parseIntField(fields[3])
  let expectedTx = parseU32Bits(fields[4])
  let expectedTy = parseU32Bits(fields[5])
  let expectedTz = parseU32Bits(fields[6])
  let expectedRotate = parseU32Bits(fields[7])
  let expectedScale = parseU32Bits(fields[8])
  let expectedHot = parseIntField(fields[9])
  let expectedDragging = parseIntField(fields[10]) != 0
  assert delta.active == expectedActive,
    &(label, " active=", delta.active, " expected=", expectedActive)
  assert int32(ord(delta.part)) == int32(expectedPart),
    &(label, " part=", int32(ord(delta.part)), " expected=", expectedPart)
  assert closeEnough(expectedTx, delta.translate.x),
    &(label, " translate.x mismatch")
  assert closeEnough(expectedTy, delta.translate.y),
    &(label, " translate.y mismatch")
  assert closeEnough(expectedTz, delta.translate.z),
    &(label, " translate.z mismatch")
  assert closeEnough(expectedRotate, delta.rotate),
    &(label, " rotate mismatch")
  assert closeEnough(expectedScale, delta.scale),
    &(label, " scale mismatch")
  assert int32(ord(desc.hotAxis)) == int32(expectedHot),
    &(label, " hotAxis=", int32(ord(desc.hotAxis)),
      " expected=", expectedHot)
  assert gizmoDragging() == expectedDragging,
    &(label, " dragging=", gizmoDragging(),
      " expected=", expectedDragging)

proc drawCompare(kind: GizmoKind; ndesc: GizmoDesc; label: string) =
  clearDdRenderer(gRenderer, 18, 18, 22, 255)
  beginFrame(0, W, H)
  case kind
  of Translate, Translate2D:
    translate(ndesc)
  of Rotate, Rotate2D:
    rotate(ndesc)
  of Scale:
    scale(ndesc)
  endFrame()
  let pixels = readDdPixels(gRenderer)
  assert pixels.len == W * H * 4
  let fields = nextFields("draw", label)
  assert fields.len == 3
  let expectedHash = parseHexU64(fields[2])
  let hash = pixelHash(pixels)
  assert hash == expectedHash,
    &(label, " pixel hash=", toHex(hash), " expected=", toHex(expectedHash))
  var nonBg = 0
  for i in 0 ..< pixels.len:
    let channel = i mod 4
    let bg = if channel == 0 or channel == 1: 18'u8
      elif channel == 2: 22'u8
      else: 255'u8
    if pixels[i] != bg:
      inc nonBg
  assert nonBg > 0, &(label, " drew only background pixels")

proc step(kind: GizmoKind; ndesc: var GizmoDesc; inp: GizmoInput;
    doDraw: bool; label: string): GizmoDelta =
  var ndelta = GizmoDelta()
  case kind
  of Translate:
    ndelta = updateTranslate(ndesc, inp)
  of Translate2D:
    ndelta = updateTranslate2D(ndesc, inp)
  of Rotate:
    ndelta = updateRotate(ndesc, inp)
  of Rotate2D:
    ndelta = updateRotate2D(ndesc, inp)
  of Scale:
    ndelta = updateScale(ndesc, inp)
  checkStepGolden(label, ndesc, ndelta)
  if doDraw:
    drawCompare(kind, ndesc, label)
  result = ndelta

proc scriptPart(kind: GizmoKind; part: GizmoAxis; start, drag1, drag2,
    drag3: ScreenPos; ndesc: var GizmoDesc; label: string) =
  let target = int32(ord(part))
  let hoverDelta = step(kind, ndesc,
    makeInput(start.x, start.y, false, false, false), true,
    &(label, " hover"))
  assert not hoverDelta.active
  assert hoverDelta.part == None
  assert int32(ord(ndesc.hotAxis)) == target
  let pressDelta = step(kind, ndesc,
    makeInput(start.x, start.y, true, true, false), false, &(label, " press"))
  assert not pressDelta.active
  assert pressDelta.part == None
  assert pressDelta.scale == 1
  assert gizmoDragging()
  let drag1Delta = step(kind, ndesc,
    makeInput(drag1.x, drag1.y, true, false, false), true, &(label, " drag1"))
  assert drag1Delta.active
  assert drag1Delta.part == part
  assert int32(ord(ndesc.hotAxis)) == target
  case kind
  of Translate, Translate2D:
    assert drag1Delta.translate.x != 0 or
      drag1Delta.translate.y != 0 or drag1Delta.translate.z != 0
  of Rotate, Rotate2D:
    assert drag1Delta.rotate != 0
  of Scale:
    assert drag1Delta.scale != 1
  let drag2Delta = step(kind, ndesc,
    makeInput(drag2.x, drag2.y, true, false, false), false, &(label, " drag2"))
  assert drag2Delta.active
  let drag3Delta = step(kind, ndesc,
    makeInput(drag3.x, drag3.y, true, false, false), true, &(label, " drag3"))
  assert drag3Delta.active
  let releaseDelta = step(kind, ndesc,
    makeInput(drag3.x, drag3.y, false, false, true), true, &(label, " release"))
  assert not releaseDelta.active
  assert releaseDelta.part == None
  assert releaseDelta.scale == 1
  assert int32(ord(ndesc.hotAxis)) == 0
  assert not gizmoDragging()

proc scriptEmpty(kind: GizmoKind; ndesc: var GizmoDesc; label: string) =
  let p = ScreenPos(x: 5, y: 5)
  let hoverDelta = step(kind, ndesc,
    makeInput(p.x, p.y, false, false, false), true, &(label, " empty hover"))
  assert not hoverDelta.active
  assert int32(ord(ndesc.hotAxis)) == 0
  assert not gizmoDragging()
  let pressDelta = step(kind, ndesc,
    makeInput(p.x, p.y, true, true, false), false, &(label, " empty press"))
  assert not pressDelta.active
  assert int32(ord(ndesc.hotAxis)) == 0
  assert not gizmoDragging()

proc testWorldScale(origin: Vec3; size: float32): float32 =
  let cam = ctx.cam
  let vp = viewportSize()
  let to = origin - cam.position
  var d = length(to)
  if d < 0.001:
    d = 0.001
  let tanHalf = tan(cam.fovY * (DdPi / 180) * 0.5)
  let ppu = float32(vp.h) / (2 * d * tanHalf)
  result = size / ppu

proc projectPoint(p: Vec3): ScreenPos =
  let cam = ctx.cam
  let (vpW, vpH) = viewportSize()
  let fwd = normalize(cam.target - cam.position)
  let right = normalize(cross(fwd, cam.up))
  let up = cross(right, fwd)
  let d = p - cam.position
  let z = dot(d, fwd)
  let tanHalf = tan(cam.fovY * (DdPi / 180) * 0.5)
  let aspect = float32(vpW) / float32(vpH)
  let px = dot(d, right) / (z * aspect * tanHalf)
  let py = dot(d, up) / (z * tanHalf)
  result = ScreenPos(
    x: (px * 0.5 + 0.5) * float32(vpW) + VpX,
    y: (-py * 0.5 + 0.5) * float32(vpH) + VpY)

proc axisOf(id: GizmoAxis): Vec3 =
  case id
  of X: result = vec3(1, 0, 0)
  of Y: result = vec3(0, 1, 0)
  of Z: result = vec3(0, 0, 1)
  else: result = Vec3()

proc offset(p: ScreenPos; dx, dy: float32): ScreenPos =
  result = ScreenPos(x: p.x + dx, y: p.y + dy)

proc circlePoint(center: ScreenPos; radius, theta: float32): ScreenPos =
  result = ScreenPos(
    x: center.x + radius * cos(theta),
    y: center.y - radius * sin(theta))

proc main() {.raises.} =
  assert SDL_Init(SDL_INIT_VIDEO)
  gRenderer = newDdRenderer(W, H)
  assert gRenderer.renderer != nil
  loadGoldens()

  let cam = Camera(
    position: Vec3(x: 4, y: 3, z: 5),
    target: Vec3(x: 0, y: 0, z: 0),
    up: Vec3(x: 0, y: 1, z: 0),
    fovY: 60, nearZ: 0.1, farZ: 1000)
  let createdCtx = createContext(gRenderer.renderer)
  assert createdCtx != nil
  viewportSize(W, H)
  cameraState(cam)

  let origin = Vec3()
  let s = testWorldScale(origin, ScreenSize)
  let center = projectPoint(origin)

  let baseDesc = GizmoDesc(
    origin: origin,
    axisX: vec3(1, 0, 0),
    axisY: vec3(0, 1, 0),
    axisZ: vec3(0, 0, 1),
    screenSize: ScreenSize,
    scale: 1,
    scaleX: 1,
    scaleY: 1,
    scaleZ: 1,
    hotAxis: None)

  # --- translate 3D: arrows, planes and centre pan ---
  block translate_3d:
    var ndesc = baseDesc
    let axes = [GizmoAxis.X, Y, Z]
    for axis in axes:
      let p = projectPoint(origin + axisOf(axis) * (s * 0.45))
      scriptPart(Translate, axis, p, offset(p, 14, -9),
        offset(p, 28, -17), offset(p, 43, -26),
        ndesc, &("translate ", axis))
    let planePts = [
      origin + (axisOf(X) + axisOf(Y)) * (s * 0.32),
      origin + (axisOf(X) + axisOf(Z)) * (s * 0.32),
      origin + (axisOf(Y) + axisOf(Z)) * (s * 0.32)]
    let planeIds = [GizmoAxis.Xy, Xz, Yz]
    for i in 0..<3:
      let p = projectPoint(planePts[i])
      scriptPart(Translate, planeIds[i], p,
        offset(p, -15, 11), offset(p, -31, 22),
        offset(p, -46, 34), ndesc,
        &("translate plane ", planeIds[i]))
    scriptPart(Translate, All, center,
      offset(center, 17, -12),
      offset(center, 35, -25),
      offset(center, 52, -38), ndesc, "translate all")
    scriptEmpty(Translate, ndesc, "translate")

  # --- translate 2D: centre handle ---
  block translate_2d:
    var ndesc = baseDesc
    scriptPart(Translate2D, Xy, center,
      offset(center, 18, -13),
      offset(center, 37, -27),
      offset(center, 55, -40), ndesc, "translate2d")
    scriptEmpty(Translate2D, ndesc, "translate2d")

  # --- rotate 3D: axis rings and outer view ring ---
  block rotate_3d:
    var ndesc = baseDesc
    let camNow = ctx.cam
    let camVec = camNow.position - origin
    let axes = [GizmoAxis.X, Y, Z]
    for axis in axes:
      let normal = axisOf(axis)
      let tangent = camVec - normal * dot(camVec, normal)
      let ringPt = origin + normalize(tangent) * (s * 0.5)
      let p = projectPoint(ringPt)
      scriptPart(Rotate, axis, p, offset(p, 13, -10),
        offset(p, 27, -21), offset(p, 41, -32),
        ndesc, &("rotate ", axis))

    let viewN = normalize(origin - camNow.position)
    let ref2 = if abs(viewN.x) < 0.9:
        vec3(1, 0, 0)
      else: vec3(0, 1, 0)
    let right2 = normalize(cross(ref2, viewN))
    let ringPt = origin + right2 * (s * 0.54)
    let ringScr = projectPoint(ringPt)
    let radius = sqrt((ringScr.x - center.x) * (ringScr.x - center.x) +
      (ringScr.y - center.y) * (ringScr.y - center.y))
    scriptPart(Rotate, View,
      circlePoint(center, radius, 0),
      circlePoint(center, radius, 0.35),
      circlePoint(center, radius, 0.80),
      circlePoint(center, radius, 1.25),
      ndesc, "rotate view")
    scriptEmpty(Rotate, ndesc, "rotate")

  # --- rotate 2D: outer view ring ---
  block rotate_2d:
    var ndesc = baseDesc
    let radius = ScreenSize * 0.54
    scriptPart(Rotate2D, View,
      circlePoint(center, radius, 0),
      circlePoint(center, radius, 0.4),
      circlePoint(center, radius, 0.9),
      circlePoint(center, radius, 1.4),
      ndesc, "rotate2d")
    scriptEmpty(Rotate2D, ndesc, "rotate2d")

  # --- scale 3D: shafts and uniform centre ---
  block scale_3d:
    var ndesc = baseDesc
    let axes = [GizmoAxis.X, Y, Z]
    for axis in axes:
      let p = projectPoint(origin + axisOf(axis) * (s * 0.45))
      scriptPart(Scale, axis, p, offset(p, 15, -11),
        offset(p, 31, -23), offset(p, 47, -35),
        ndesc, &("scale ", axis))
    scriptPart(Scale, All, center,
      offset(center, 0, -14),
      offset(center, 0, -29),
      offset(center, 0, -44), ndesc, "scale all")
    scriptEmpty(Scale, ndesc, "scale")

  destroyContext(createdCtx)
  assert expectedIndex == expectedLines.len,
    &("unused golden entries: ", expectedLines.len - expectedIndex)
  freeDdRenderer(gRenderer)
  SDL_Quit()
  echo "ok"

try:
  main()
except:
  quit "FAILURE: tddgizmo"
