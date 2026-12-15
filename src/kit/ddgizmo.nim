## Debug-draw gizmos: translation, rotation and scale handles.
##
## Port of the gizmo section of KIT's kits/kit.dd/dd3d.h (interaction model,
## pick state, hover tests, updates and drawing). The gizmo is stateless from
## the caller's perspective: the caller owns the transform and passes it in
## each frame; the module keeps only the active-drag pick state.

{.feature: "assumeSync".}

import std/math
import kit/ddcore
import kit/ffi/sdl_runtime

# -----------------------------------------------------------------------------
# GEOMETRY CONSTANTS (all as fractions of world-scale `s`)

const
  ShaftF = 0.82'f32      # shaft end as fraction of s
  ConeRF = 0.07'f32      # cone base radius fraction
  ConeHF = 0.18'f32      # cone height fraction
  PlaneOffF = 0.22'f32   # plane handle offset
  PlaneSzF = 0.20'f32    # plane handle side length
  CubeHF = 0.060'f32     # scale cube half-extent
  RingRF = 0.50'f32      # rotation ring radius
  OuterRF = 0.54'f32     # outer (view-plane) ring
  CenterRF = 0.12'f32    # centre sphere pick radius

# -----------------------------------------------------------------------------
# PUBLIC API

type
  GizmoAxis* = enum
    ddGizmoAxisNone = 0
    ddGizmoAxisX = 1
    ddGizmoAxisY = 2
    ddGizmoAxisZ = 3
    ddGizmoAxisXy = 4    # plane handle; also 2D screen translate
    ddGizmoAxisXz = 5
    ddGizmoAxisYz = 6
    ddGizmoAxisAll = 7   # uniform scale centre
    ddGizmoAxisView = 8  # view-plane rotate (outer ring)

  GizmoDesc* = object
    origin*: Vec3
    axisX*, axisY*, axisZ*: Vec3  # unit local axes
    screenSize*: float32   # desired diameter pixels (80-140)
    scale*: float32        # uniform scale (ALL handle): also read by gizmoScale
    scaleX*: float32       # per-axis scale factors: read by gizmoScale
    scaleY*: float32
    scaleZ*: float32
    hotAxis*: GizmoAxis    # WRITTEN by update*, READ by draw*

  GizmoInput* = object
    mouseX*, mouseY*: float32
    mouseDown*: bool
    mousePressed*: bool    # went down THIS frame only: clear each tick
    mouseReleased*: bool   # went up THIS frame only: clear each tick
    vpX*, vpY*: float32    # viewport offset within OS window (usually 0,0)

  GizmoDelta* = object
    active*: bool          # true while a drag is in progress
    part*: GizmoAxis       # which part is being dragged
    translate*: Vec3       # add to position (translate gizmos)
    rotate*: float32       # add to angle in radians (rotate gizmos)
    scale*: float32        # multiply by scale (scale gizmo; 1.0=none)

# -----------------------------------------------------------------------------
# INTERNAL PICK STATE (static: one active gizmo drag at a time)

type
  GizmoPickState = object
    dragging: bool
    claimed: bool
    gizmoType: int         # 0=translate, 1=translate2d, 2=rotate, 3=rotate2d, 4=scale
    part: GizmoAxis

    # Axis/plane drag: store the constraint
    dragAxis: Vec3         # unit constraint axis (axis drag)
    dragNormal: Vec3       # plane normal (plane drag)
    dragHit: Vec3          # world-space ray hit at drag start

    # Rotate drag
    rotAxis: Vec3          # rotation axis (world)
    rotStartAngle: float32 # atan2 of first hit on ring plane

    # Scale drag
    scaleStartMouse: float32 # 1D mouse position at drag start

    # 2D modes: screen-space anchor
    anchorMx, anchorMy: float32

    # View-plane rotate: projected gizmo center in screen pixels
    projCx, projCy: float32
    rot2dStartAngle: float32

var pick = GizmoPickState()

# -----------------------------------------------------------------------------
# MATH HELPERS

proc gizmoWorldScale(origin: Vec3; screenSize: float32): float32 =
  let cam = getCamera()
  var vpW = 0
  var vpH = 0
  getViewport(vpW, vpH)
  let to = sub3(origin, cam.position)
  var d = len3(to)
  if d < 0.001'f32:
    d = 0.001'f32
  let tanHalf = tan(cam.fovY * (DdPi / 180.0'f32) * 0.5'f32)
  let ppu = float32(vpH) / (2.0'f32 * d * tanHalf)
  result = screenSize / ppu

# Build a world-space ray from a pixel coordinate. Subtracts the viewport
# offset (inp.vpX, inp.vpY) before converting to NDC so picking works even
# when the renderer viewport is offset inside the OS window.
proc gizmoMouseRay(inp: GizmoInput; rayO, rayD: var Vec3) =
  let cam = getCamera()
  var vpW = 0
  var vpH = 0
  getViewport(vpW, vpH)
  let lx = inp.mouseX - inp.vpX
  let ly = inp.mouseY - inp.vpY
  let ndcx = (lx / float32(vpW)) * 2.0'f32 - 1.0'f32
  let ndcy = 1.0'f32 - (ly / float32(vpH)) * 2.0'f32
  let tanHalf = tan(cam.fovY * (DdPi / 180.0'f32) * 0.5'f32)
  let aspect = float32(vpW) / float32(vpH)
  let fwd = norm3(sub3(cam.target, cam.position))
  let right = norm3(cross3(fwd, cam.up))
  let up = cross3(right, fwd)
  rayO = cam.position
  rayD = norm3(add3(fwd,
    add3(scale3(right, ndcx * aspect * tanHalf),
      scale3(up, ndcy * tanHalf))))

# Ray vs infinite plane: returns t (distance along ray), or -1 if parallel.
proc rayPlane(ro, rd, planePt, planeN: Vec3): float32 =
  let denom = dot3(rd, planeN)
  if abs(denom) < 1e-6'f32:
    result = -1.0'f32
  else:
    result = dot3(sub3(planePt, ro), planeN) / denom

# Ray vs infinite cylinder (axis through origin along dir, radius r).
# Returns smallest positive t, or -1.
proc rayCylinder(ro, rd, axisOrigin, axisDir: Vec3; r: float32): float32 =
  let oc = sub3(ro, axisOrigin)
  let dd = dot3(rd, axisDir)
  let oo = dot3(oc, axisDir)
  let perpD = sub3(rd, scale3(axisDir, dd))
  let perpO = sub3(oc, scale3(axisDir, oo))
  let a = dot3(perpD, perpD)
  if a < 1e-8'f32:
    result = -1.0'f32
  else:
    let b = 2.0'f32 * dot3(perpO, perpD)
    let c = dot3(perpO, perpO) - r * r
    let disc = b * b - 4.0'f32 * a * c
    if disc < 0.0'f32:
      result = -1.0'f32
    else:
      let sq = sqrt(disc)
      let t0 = (-b - sq) / (2.0'f32 * a)
      let t1 = (-b + sq) / (2.0'f32 * a)
      if t0 > 0.001'f32:
        result = t0
      elif t1 > 0.001'f32:
        result = t1
      else:
        result = -1.0'f32

# Project a world point to screen pixels (including vp offset). Returns false
# if behind camera.
proc worldToScreen(p: Vec3; inp: GizmoInput; sx, sy: var float32): bool =
  let cam = getCamera()
  var vpW = 0
  var vpH = 0
  getViewport(vpW, vpH)
  let fwd = norm3(sub3(cam.target, cam.position))
  let right = norm3(cross3(fwd, cam.up))
  let up = cross3(right, fwd)
  let d = sub3(p, cam.position)
  let z = dot3(d, fwd)
  if z < 0.001'f32:
    result = false
  else:
    let tanHalf = tan(cam.fovY * (DdPi / 180.0'f32) * 0.5'f32)
    let aspect = float32(vpW) / float32(vpH)
    let px = dot3(d, right) / (z * aspect * tanHalf)
    let py = dot3(d, up) / (z * tanHalf)
    sx = (px * 0.5'f32 + 0.5'f32) * float32(vpW) + inp.vpX
    sy = (-py * 0.5'f32 + 0.5'f32) * float32(vpH) + inp.vpY
    result = true

# Parameter along constraint axis of closest point on axis to a ray.
proc rayAxisParam(ro, rd, axisO, axisD: Vec3): float32 =
  let r = sub3(ro, axisO)
  let a = dot3(rd, rd)
  let b = dot3(rd, axisD)
  let c = dot3(axisD, axisD)
  let d = dot3(rd, r)
  let e = dot3(axisD, r)
  let denom = a * c - b * b
  if abs(denom) < 1e-8'f32:
    result = 0.0'f32
  else:
    result = (a * e - b * d) / denom

# Signed angle on a plane defined by (right, up) of a point relative to center.
proc angleOnPlane(p, center, right, up: Vec3): float32 =
  let d = sub3(p, center)
  result = arctan2(dot3(d, up), dot3(d, right))

# -----------------------------------------------------------------------------
# COLOR

proc gizmoCol(which, hot: GizmoAxis; dim: bool): Rgba =
  var base =
    case which
    of ddGizmoAxisX: DdRed
    of ddGizmoAxisY: DdGreen
    of ddGizmoAxisZ: DdBlue
    of ddGizmoAxisXy: DdYellow
    of ddGizmoAxisXz: DdMagenta
    of ddGizmoAxisYz: DdCyan
    of ddGizmoAxisAll: DdWhite2
    of ddGizmoAxisView: DdOrange
    else: DdOrange
  let isHot = hot != ddGizmoAxisNone and which == hot
  if isHot:
    base.r = uint8(float32(base.r) +
      (255.0'f32 - float32(base.r)) * 0.55'f32)
    base.g = uint8(float32(base.g) +
      (255.0'f32 - float32(base.g)) * 0.55'f32)
    base.b = uint8(float32(base.b) +
      (255.0'f32 - float32(base.b)) * 0.55'f32)
  if dim:
    base.a = 90'u8
  result = base

# -----------------------------------------------------------------------------
# DRAW HELPERS

proc gizmoArrow(origin, dir: Vec3; s, shaftT, tipR, tipH: float32) =
  let shaftEnd = add3(origin, scale3(dir, s * shaftT))
  let tipEnd = add3(origin, scale3(dir, s * (shaftT + tipH)))
  line(origin, shaftEnd)
  cone(tipEnd, shaftEnd, s * tipR, 8)

proc gizmoPlaneHandle(origin, a, b: Vec3; offset, side: float32) =
  let o = add3(origin, add3(scale3(a, offset), scale3(b, offset)))
  let p0 = o
  let p1 = add3(o, scale3(a, side))
  let p2 = add3(o, add3(scale3(a, side), scale3(b, side)))
  let p3 = add3(o, scale3(b, side))
  line(p0, p1)
  line(p1, p2)
  line(p2, p3)
  line(p3, p0)

proc gizmoCube(center, ax, ay, az: Vec3; h: float32) =
  obb(center, scale3(ax, h), scale3(ay, h), scale3(az, h))

proc gizmoThickLine(fromPos, toPos, dir: Vec3; s: float32) =
  let perpRef = if abs(dir.x) < 0.9'f32: dd3(1.0'f32, 0.0'f32, 0.0'f32)
    else: dd3(0.0'f32, 1.0'f32, 0.0'f32)
  let perp = norm3(cross3(dir, perpRef))
  let thk = s * 0.008'f32
  line(add3(fromPos, scale3(perp, thk)), add3(toPos, scale3(perp, thk)))
  line(add3(fromPos, scale3(perp, -thk)), add3(toPos, scale3(perp, -thk)))

proc gizmoRotRing(origin, normal: Vec3; radius: float32; segs: int;
    which, hot: GizmoAxis) =
  let refVec = if abs(normal.x) < 0.9'f32: dd3(1.0'f32, 0.0'f32, 0.0'f32)
    else: dd3(0.0'f32, 1.0'f32, 0.0'f32)
  let right = norm3(cross3(refVec, normal))
  let up = cross3(normal, right)
  let cam = getCamera()
  let camFwd = norm3(sub3(origin, cam.position))
  let colFront = gizmoCol(which, hot, false)
  let colBack = gizmoCol(which, hot, true)
  let isHot = hot != ddGizmoAxisNone and which == hot
  var prev = add3(origin, scale3(right, radius))
  let bak = ctx.ddColorInuse[]
  for i in 1..segs:
    let t = float32(i) / float32(segs) * DdTau
    let cur = add3(origin, add3(scale3(right, SDL_cosf(t) * radius),
      scale3(up, SDL_sinf(t) * radius)))
    let mid = dd3(0.5'f32 * (prev.x + cur.x), 0.5'f32 * (prev.y + cur.y),
      0.5'f32 * (prev.z + cur.z))
    let midDir = norm3(sub3(mid, origin))
    let front = dot3(midDir, camFwd) < 0.0'f32
    color(if front: colFront else: colBack)
    line(prev, cur)
    if isHot and front:
      let ri = radius * 0.91'f32
      let tp = t - DdTau / float32(segs)
      let pi = add3(origin, add3(scale3(right, SDL_cosf(tp) * ri),
        scale3(up, SDL_sinf(tp) * ri)))
      let ci = add3(origin, add3(scale3(right, SDL_cosf(t) * ri),
        scale3(up, SDL_sinf(t) * ri)))
      line(pi, ci)
    prev = cur
  ctx.ddColorInuse[] = bak

# -----------------------------------------------------------------------------
# HOVER TESTS (no drag yet: just "is the cursor near this part?")

# Hit-test a gizmo arrow shaft + cone tip. Returns the ray-t of the hit, or -1.
# We test the shaft as a thick cylinder (radius = pick_r) and the cone tip as a
# sphere of the same radius.
proc pickArrow(ro, rd, origin, dir: Vec3; s: float32): float32 =
  let shaftEnd = s * (ShaftF + ConeHF)
  let pickR = s * 0.055'f32  # generous pick cylinder
  let t = rayCylinder(ro, rd, origin, dir, pickR)
  if t > 0.001'f32:
    let hit = add3(ro, scale3(rd, t))
    let along = dot3(sub3(hit, origin), dir)
    if along >= 0.0'f32 and along <= shaftEnd:
      result = t
    else:
      result = -1.0'f32
  else:
    result = -1.0'f32

# Hit-test a plane quad handle. Returns the ray-t of the hit inside the quad,
# or -1.
proc pickPlaneQuad(ro, rd, origin, a, b: Vec3; offset, side: float32): float32 =
  let normal = norm3(cross3(a, b))
  let corner = add3(origin, add3(scale3(a, offset), scale3(b, offset)))
  let t = rayPlane(ro, rd, corner, normal)
  if t < 0.001'f32:
    result = -1.0'f32
  else:
    let hit = add3(ro, scale3(rd, t))
    let diff = sub3(hit, corner)
    let ua = dot3(diff, a)
    let ub = dot3(diff, b)
    if ua >= 0.0'f32 and ua <= side and ub >= 0.0'f32 and ub <= side:
      result = t
    else:
      result = -1.0'f32

# Hit-test a rotation ring (torus approximated as a flat annulus).
# Returns the ray-t, or -1.
proc pickRing(ro, rd, origin, normal: Vec3; radius, s: float32): float32 =
  let t = rayPlane(ro, rd, origin, normal)
  if t < 0.001'f32:
    result = -1.0'f32
  else:
    let hit = add3(ro, scale3(rd, t))
    let dist = len3(sub3(hit, origin))
    let band = s * 0.06'f32  # pick band around ring
    if dist >= radius - band and dist <= radius + band:
      result = t
    else:
      result = -1.0'f32

# Hit-test the gizmo centre (small sphere).
proc pickCenter(ro, rd, origin: Vec3; s: float32): float32 =
  let oc = sub3(ro, origin)
  let r = s * CenterRF
  let b = dot3(oc, rd)
  let c = dot3(oc, oc) - r * r
  let disc = b * b - c
  if disc < 0.0'f32:
    result = -1.0'f32
  else:
    let t = -b - sqrt(disc)
    result = if t > 0.001'f32: t else: -1.0'f32

proc resetDelta(delta: var GizmoDelta) =
  delta = GizmoDelta(active: false, part: ddGizmoAxisNone, translate: Vec3(),
    rotate: 0.0'f32, scale: 1.0'f32)

# -----------------------------------------------------------------------------
# UPDATE: TRANSLATE 3D

proc gizmoUpdateTranslate*(g: var GizmoDesc; inp: GizmoInput;
    delta: var GizmoDelta) =
  resetDelta(delta)
  var ro = Vec3()
  var rd = Vec3()
  gizmoMouseRay(inp, ro, rd)
  let s = gizmoWorldScale(g.origin, g.screenSize)

  if pick.dragging and pick.gizmoType == 0:
    if inp.mouseReleased:
      pick.dragging = false
      pick.claimed = false
      g.hotAxis = ddGizmoAxisNone
    else:
      delta.active = true
      delta.part = pick.part
      g.hotAxis = pick.part

      if pick.part == ddGizmoAxisAll:
        # 2D screen-plane drag: pixel delta -> world via camera right/up
        let cam = getCamera()
        let fwd = norm3(sub3(cam.target, cam.position))
        let right = norm3(cross3(fwd, cam.up))
        let up = cross3(right, fwd)
        let wpp = s / g.screenSize
        let dmx = inp.mouseX - pick.anchorMx
        let dmy = inp.mouseY - pick.anchorMy
        pick.anchorMx = inp.mouseX
        pick.anchorMy = inp.mouseY
        delta.translate = add3(scale3(right, dmx * wpp),
          scale3(up, -dmy * wpp))
      elif pick.part == ddGizmoAxisX or pick.part == ddGizmoAxisY or
          pick.part == ddGizmoAxisZ:
        let curT = rayAxisParam(ro, rd, g.origin, pick.dragAxis)
        let curHit = add3(g.origin, scale3(pick.dragAxis, curT))
        delta.translate = sub3(curHit, pick.dragHit)
        pick.dragHit = curHit
      else:
        # Plane drag
        let t = rayPlane(ro, rd, g.origin, pick.dragNormal)
        if t > 0.001'f32:
          let curHit = add3(ro, scale3(rd, t))
          delta.translate = sub3(curHit, pick.dragHit)
          pick.dragHit = curHit
  else:
    # Hover
    if not inp.mouseDown:
      var bestT = 1e30'f32
      var best = ddGizmoAxisNone

      # Centre sphere -> 2D screen pan
      let tCtr = pickCenter(ro, rd, g.origin, s)
      if tCtr > 0.001'f32:
        bestT = tCtr
        best = ddGizmoAxisAll

      # Arrows
      let axisDirs = [g.axisX, g.axisY, g.axisZ]
      let axisIds = [ddGizmoAxisX, ddGizmoAxisY, ddGizmoAxisZ]
      for i in 0..<3:
        let t = pickArrow(ro, rd, g.origin, axisDirs[i], s)
        if t > 0.001'f32 and t < bestT:
          bestT = t
          best = axisIds[i]

      # Plane quads
      let planeAs = [g.axisX, g.axisX, g.axisY]
      let planeBs = [g.axisY, g.axisZ, g.axisZ]
      let planeIds = [ddGizmoAxisXy, ddGizmoAxisXz, ddGizmoAxisYz]
      let po = s * PlaneOffF
      let ps = s * PlaneSzF
      for i in 0..<3:
        let t = pickPlaneQuad(ro, rd, g.origin, planeAs[i], planeBs[i], po, ps)
        if t > 0.001'f32 and t < bestT:
          bestT = t
          best = planeIds[i]

      g.hotAxis = best

    # Press: begin drag
    if inp.mousePressed and g.hotAxis != ddGizmoAxisNone:
      pick.dragging = true
      pick.claimed = true
      pick.gizmoType = 0
      pick.part = g.hotAxis

      if g.hotAxis == ddGizmoAxisAll:
        # 2D pan: anchor mouse position
        pick.anchorMx = inp.mouseX
        pick.anchorMy = inp.mouseY
      elif g.hotAxis == ddGizmoAxisX or g.hotAxis == ddGizmoAxisY or
          g.hotAxis == ddGizmoAxisZ:
        pick.dragAxis =
          if g.hotAxis == ddGizmoAxisX: g.axisX
          elif g.hotAxis == ddGizmoAxisY: g.axisY
          else: g.axisZ
        let t0 = rayAxisParam(ro, rd, g.origin, pick.dragAxis)
        pick.dragHit = add3(g.origin, scale3(pick.dragAxis, t0))
      else:
        let cam = getCamera()
        var planeN =
          if g.hotAxis == ddGizmoAxisXy: g.axisZ
          elif g.hotAxis == ddGizmoAxisXz: g.axisY
          else: g.axisX
        if dot3(planeN, sub3(cam.position, g.origin)) < 0.0'f32:
          planeN = scale3(planeN, -1.0'f32)
        pick.dragNormal = planeN
        let t0 = rayPlane(ro, rd, g.origin, planeN)
        pick.dragHit =
          if t0 > 0.001'f32: add3(ro, scale3(rd, t0))
          else: g.origin

# -----------------------------------------------------------------------------
# UPDATE: TRANSLATE 2D (screen-plane drag via centre square)

proc gizmoUpdateTranslate2D*(g: var GizmoDesc; inp: GizmoInput;
    delta: var GizmoDelta) =
  resetDelta(delta)
  let s = gizmoWorldScale(g.origin, g.screenSize)
  # KIT reads sx/sy even when world_to_screen returns false (uninitialized
  # there); start at 0 so the behaviour is defined.
  var sx = 0.0'f32
  var sy = 0.0'f32
  let visible = worldToScreen(g.origin, inp, sx, sy)
  let pickPx = g.screenSize * PlaneOffF * 1.4'f32

  if pick.dragging and pick.gizmoType == 1 and pick.part == ddGizmoAxisXy:
    if inp.mouseReleased:
      pick.dragging = false
      pick.claimed = false
      g.hotAxis = ddGizmoAxisNone
    else:
      delta.active = true
      delta.part = ddGizmoAxisXy
      g.hotAxis = ddGizmoAxisXy

      # Convert pixel delta to world-space displacement on camera plane
      let cam = getCamera()
      let fwd = norm3(sub3(cam.target, cam.position))
      let right = norm3(cross3(fwd, cam.up))
      let up = cross3(right, fwd)
      let wpp = s / g.screenSize
      let dmx = inp.mouseX - pick.anchorMx
      let dmy = inp.mouseY - pick.anchorMy
      pick.anchorMx = inp.mouseX
      pick.anchorMy = inp.mouseY
      delta.translate = add3(scale3(right, dmx * wpp),
        scale3(up, -dmy * wpp))
  else:
    # Hover
    if not inp.mouseDown:
      if visible and
          sqrt((inp.mouseX - sx) * (inp.mouseX - sx) +
            (inp.mouseY - sy) * (inp.mouseY - sy)) < pickPx:
        g.hotAxis = ddGizmoAxisXy
      else:
        g.hotAxis = ddGizmoAxisNone

    # Press
    if inp.mousePressed and g.hotAxis == ddGizmoAxisXy:
      pick.dragging = true
      pick.claimed = true
      pick.gizmoType = 1
      pick.part = ddGizmoAxisXy
      pick.anchorMx = inp.mouseX
      pick.anchorMy = inp.mouseY

# -----------------------------------------------------------------------------
# UPDATE: ROTATE 3D

proc gizmoUpdateRotate*(g: var GizmoDesc; inp: GizmoInput;
    delta: var GizmoDelta) =
  resetDelta(delta)
  var ro = Vec3()
  var rd = Vec3()
  gizmoMouseRay(inp, ro, rd)
  let s = gizmoWorldScale(g.origin, g.screenSize)
  let ringR = s * RingRF

  if pick.dragging and pick.gizmoType == 2:
    if inp.mouseReleased:
      pick.dragging = false
      pick.claimed = false
      g.hotAxis = ddGizmoAxisNone
    else:
      delta.active = true
      delta.part = pick.part
      g.hotAxis = pick.part

      if pick.part == ddGizmoAxisView:
        # View-plane rotate: angle from projected gizmo centre
        let curAngle = arctan2(-(inp.mouseY - pick.projCy),
          inp.mouseX - pick.projCx)
        delta.rotate = curAngle - pick.rotStartAngle
        while delta.rotate > DdPi:
          delta.rotate -= DdTau
        while delta.rotate < -DdPi:
          delta.rotate += DdTau
        pick.rotStartAngle = curAngle
      else:
        # 3D axis rotate
        let t = rayPlane(ro, rd, g.origin, pick.rotAxis)
        if t > 0.001'f32:
          let hit = add3(ro, scale3(rd, t))
          let refVec = if abs(pick.rotAxis.x) < 0.9'f32:
              dd3(1.0'f32, 0.0'f32, 0.0'f32)
            else: dd3(0.0'f32, 1.0'f32, 0.0'f32)
          let right = norm3(cross3(refVec, pick.rotAxis))
          let up = cross3(pick.rotAxis, right)
          let curAngle = angleOnPlane(hit, g.origin, right, up)
          delta.rotate = curAngle - pick.rotStartAngle
          while delta.rotate > DdPi:
            delta.rotate -= DdTau
          while delta.rotate < -DdPi:
            delta.rotate += DdTau
          pick.rotStartAngle = curAngle
  else:
    # Hover
    if not inp.mouseDown:
      var bestT = 1e30'f32
      var best = ddGizmoAxisNone

      # Outer view-plane ring: project a point on the ring to get true pixel
      # radius
      var cx = 0.0'f32
      var cy = 0.0'f32
      if worldToScreen(g.origin, inp, cx, cy):
        # Project one point on the ring edge
        let cam2 = getCamera()
        let viewN2 = norm3(sub3(g.origin, cam2.position))
        let ref2 = if abs(viewN2.x) < 0.9'f32:
            dd3(1.0'f32, 0.0'f32, 0.0'f32)
          else: dd3(0.0'f32, 1.0'f32, 0.0'f32)
        let right2 = norm3(cross3(ref2, viewN2))
        let ringPt = add3(g.origin, scale3(right2, s * OuterRF))
        var rx = 0.0'f32
        var ry = 0.0'f32
        if worldToScreen(ringPt, inp, rx, ry):
          let ringPx = sqrt((rx - cx) * (rx - cx) + (ry - cy) * (ry - cy))
          let bandPx = ringPx * 0.12'f32  # 12% band
          let dx = inp.mouseX - cx
          let dy = inp.mouseY - cy
          let distPx = sqrt(dx * dx + dy * dy)
          if abs(distPx - ringPx) < bandPx:
            bestT = 0.0'f32
            best = ddGizmoAxisView

      # 3D axis rings
      let ringAxes = [g.axisX, g.axisY, g.axisZ]
      let ringIds = [ddGizmoAxisX, ddGizmoAxisY, ddGizmoAxisZ]
      for i in 0..<3:
        let t = pickRing(ro, rd, g.origin, ringAxes[i], ringR, s)
        if t > 0.001'f32 and t < bestT:
          bestT = t
          best = ringIds[i]
      g.hotAxis = best

    # Press
    if inp.mousePressed and g.hotAxis != ddGizmoAxisNone:
      pick.dragging = true
      pick.claimed = true
      pick.gizmoType = 2
      pick.part = g.hotAxis

      if g.hotAxis == ddGizmoAxisView:
        # Store projected centre for angle computation. KIT uses the
        # projected coordinates without checking world_to_screen here; start
        # them at 0 so a forced press behind the camera is defined.
        var cx = 0.0'f32
        var cy = 0.0'f32
        discard worldToScreen(g.origin, inp, cx, cy)
        pick.projCx = cx
        pick.projCy = cy
        pick.rotStartAngle = arctan2(-(inp.mouseY - cy),
          inp.mouseX - cx)
      else:
        pick.rotAxis =
          if g.hotAxis == ddGizmoAxisX: g.axisX
          elif g.hotAxis == ddGizmoAxisY: g.axisY
          else: g.axisZ
        let t0 = rayPlane(ro, rd, g.origin, pick.rotAxis)
        let refVec = if abs(pick.rotAxis.x) < 0.9'f32:
            dd3(1.0'f32, 0.0'f32, 0.0'f32)
          else: dd3(0.0'f32, 1.0'f32, 0.0'f32)
        let right = norm3(cross3(refVec, pick.rotAxis))
        let up = cross3(pick.rotAxis, right)
        if t0 > 0.001'f32:
          let hit = add3(ro, scale3(rd, t0))
          pick.rotStartAngle = angleOnPlane(hit, g.origin, right, up)

# -----------------------------------------------------------------------------
# UPDATE: ROTATE 2D (view-plane, outer ring)

proc gizmoUpdateRotate2D*(g: var GizmoDesc; inp: GizmoInput;
    delta: var GizmoDelta) =
  resetDelta(delta)
  let s = gizmoWorldScale(g.origin, g.screenSize)
  discard s

  var cx = 0.0'f32
  var cy = 0.0'f32
  let visible = worldToScreen(g.origin, inp, cx, cy)
  if not visible:
    g.hotAxis = ddGizmoAxisNone
  else:
    # Pick band in pixels matching outer ring size
    let ringPx = g.screenSize * OuterRF
    let bandPx = g.screenSize * 0.06'f32
    let dx = inp.mouseX - cx
    let dy = inp.mouseY - cy
    let distPx = sqrt(dx * dx + dy * dy)

    if pick.dragging and pick.gizmoType == 3 and
        pick.part == ddGizmoAxisView:
      if inp.mouseReleased:
        pick.dragging = false
        pick.claimed = false
        g.hotAxis = ddGizmoAxisNone
      else:
        delta.active = true
        delta.part = ddGizmoAxisView
        g.hotAxis = ddGizmoAxisView

        # Compute signed angle delta in screen space. atan2(dy,dx) gives the
        # angle of the mouse from the projected center. We negate dy because
        # screen Y is flipped.
        let curAngle = arctan2(-(inp.mouseY - pick.projCy),
          inp.mouseX - pick.projCx)
        delta.rotate = curAngle - pick.rot2dStartAngle
        while delta.rotate > DdPi:
          delta.rotate -= DdTau
        while delta.rotate < -DdPi:
          delta.rotate += DdTau
        pick.rot2dStartAngle = curAngle
    else:
      # Hover
      if not inp.mouseDown:
        let onRing = abs(distPx - ringPx) < bandPx
        g.hotAxis = if onRing: ddGizmoAxisView else: ddGizmoAxisNone

      # Press
      if inp.mousePressed and g.hotAxis == ddGizmoAxisView:
        pick.dragging = true
        pick.claimed = true
        pick.gizmoType = 3
        pick.part = ddGizmoAxisView
        pick.projCx = cx
        pick.projCy = cy
        pick.rot2dStartAngle = arctan2(-(inp.mouseY - cy),
          inp.mouseX - cx)

# -----------------------------------------------------------------------------
# UPDATE: SCALE 3D

proc gizmoUpdateScale*(g: var GizmoDesc; inp: GizmoInput;
    delta: var GizmoDelta) =
  resetDelta(delta)
  var ro = Vec3()
  var rd = Vec3()
  gizmoMouseRay(inp, ro, rd)
  let s = gizmoWorldScale(g.origin, g.screenSize)

  if pick.dragging and pick.gizmoType == 4:
    if inp.mouseReleased:
      pick.dragging = false
      pick.claimed = false
      g.hotAxis = ddGizmoAxisNone
    else:
      delta.active = true
      delta.part = pick.part
      g.hotAxis = pick.part

      if pick.part == ddGizmoAxisAll:
        # Uniform scale: use vertical mouse movement. Moving up (decreasing Y)
        # = scale up.
        let dy = pick.scaleStartMouse - inp.mouseY
        pick.scaleStartMouse = inp.mouseY
        delta.scale = 1.0'f32 + dy * 0.005'f32
      else:
        # Axis scale: project mouse onto shaft axis, measure how far the
        # cursor has moved along it. Convert to a scale factor.
        let curT = rayAxisParam(ro, rd, g.origin, pick.dragAxis)
        let shaftLen = s * ShaftF
        let prevT = pick.scaleStartMouse  # reused for axis t
        pick.scaleStartMouse = curT
        let dt = curT - prevT
        delta.scale = 1.0'f32 + dt / shaftLen
  else:
    # Hover
    if not inp.mouseDown:
      let sc = if g.scale > 0.0'f32: g.scale else: 1.0'f32
      let sca = [
        if g.scaleX > 0.0'f32: g.scaleX else: 1.0'f32,
        if g.scaleY > 0.0'f32: g.scaleY else: 1.0'f32,
        if g.scaleZ > 0.0'f32: g.scaleZ else: 1.0'f32]
      var bestT = 1e30'f32
      var best = ddGizmoAxisNone
      let axisDirs = [g.axisX, g.axisY, g.axisZ]
      let axisIds = [ddGizmoAxisX, ddGizmoAxisY, ddGizmoAxisZ]
      for i in 0..<3:
        let shaftLen = s * (ShaftF + ConeHF) * sc * sca[i]
        let pickR = s * 0.055'f32
        let t = rayCylinder(ro, rd, g.origin, axisDirs[i], pickR)
        if t > 0.001'f32:
          let hit = add3(ro, scale3(rd, t))
          let along = dot3(sub3(hit, g.origin), axisDirs[i])
          if along >= 0.0'f32 and along <= shaftLen and t < bestT:
            bestT = t
            best = axisIds[i]
      let tCtr = pickCenter(ro, rd, g.origin, s)
      if tCtr > 0.001'f32 and tCtr < bestT:
        best = ddGizmoAxisAll
      g.hotAxis = best

    # Press
    if inp.mousePressed and g.hotAxis != ddGizmoAxisNone:
      pick.dragging = true
      pick.claimed = true
      pick.gizmoType = 4
      pick.part = g.hotAxis

      if g.hotAxis == ddGizmoAxisAll:
        pick.scaleStartMouse = inp.mouseY
      else:
        pick.dragAxis =
          if g.hotAxis == ddGizmoAxisX: g.axisX
          elif g.hotAxis == ddGizmoAxisY: g.axisY
          else: g.axisZ
        pick.scaleStartMouse = rayAxisParam(ro, rd, g.origin, pick.dragAxis)

# -----------------------------------------------------------------------------
# DRAW

proc gizmoTranslate*(g: GizmoDesc) =
  let s = gizmoWorldScale(g.origin, g.screenSize)
  let bak = ctx.ddColorInuse[]
  let cx = gizmoCol(ddGizmoAxisX, g.hotAxis, false)
  let cy = gizmoCol(ddGizmoAxisY, g.hotAxis, false)
  let cz = gizmoCol(ddGizmoAxisZ, g.hotAxis, false)
  let cxy = gizmoCol(ddGizmoAxisXy, g.hotAxis, false)
  let cxz = gizmoCol(ddGizmoAxisXz, g.hotAxis, false)
  let cyz = gizmoCol(ddGizmoAxisYz, g.hotAxis, false)

  color(cx)
  gizmoArrow(g.origin, g.axisX, s, ShaftF, ConeRF, ConeHF)
  color(cy)
  gizmoArrow(g.origin, g.axisY, s, ShaftF, ConeRF, ConeHF)
  color(cz)
  gizmoArrow(g.origin, g.axisZ, s, ShaftF, ConeRF, ConeHF)

  let po = s * PlaneOffF
  let ps = s * PlaneSzF
  color(cxy)
  gizmoPlaneHandle(g.origin, g.axisX, g.axisY, po, ps)
  color(cxz)
  gizmoPlaneHandle(g.origin, g.axisX, g.axisZ, po, ps)
  color(cyz)
  gizmoPlaneHandle(g.origin, g.axisY, g.axisZ, po, ps)

  # Centre sphere: 2D screen-pan handle: small yellow sphere
  let call =
    if g.hotAxis == ddGizmoAxisAll:
      Rgba(r: 255'u8, g: 255'u8, b: 80'u8, a: 255'u8)
    else:
      Rgba(r: 220'u8, g: 200'u8, b: 40'u8, a: 200'u8)
  color(call)
  sphereEx(g.origin, s * 0.045'f32, 10)

  # Hot axis thickness
  let h = g.hotAxis
  if h == ddGizmoAxisX or h == ddGizmoAxisY or h == ddGizmoAxisZ:
    let dir =
      if h == ddGizmoAxisX: g.axisX
      elif h == ddGizmoAxisY: g.axisY
      else: g.axisZ
    let ch = gizmoCol(h, h, false)
    let endPos = add3(g.origin, scale3(dir, s * ShaftF))
    color(ch)
    gizmoThickLine(g.origin, endPos, dir, s)

  ctx.ddColorInuse[] = bak

proc gizmoRotate*(g: GizmoDesc) =
  let s = gizmoWorldScale(g.origin, g.screenSize)
  let segs = 48
  let ringR = s * RingRF

  gizmoRotRing(g.origin, g.axisX, ringR, segs, ddGizmoAxisX, g.hotAxis)
  gizmoRotRing(g.origin, g.axisY, ringR, segs, ddGizmoAxisY, g.hotAxis)
  gizmoRotRing(g.origin, g.axisZ, ringR, segs, ddGizmoAxisZ, g.hotAxis)

  # Outer view-plane ring: yellow, brighter when hot
  let cam = getCamera()
  let viewN = norm3(sub3(g.origin, cam.position))
  let cview =
    if g.hotAxis == ddGizmoAxisView:
      Rgba(r: 255'u8, g: 230'u8, b: 50'u8, a: 255'u8)
    else:
      Rgba(r: 200'u8, g: 180'u8, b: 40'u8, a: 160'u8)

  pushColor(cview)
  circle(g.origin, viewN, s * OuterRF, segs)
  popColors(1)
  # Hot ring extra thickness is handled inside gizmoRotRing.

proc gizmoScale*(g: GizmoDesc) =
  let s = gizmoWorldScale(g.origin, g.screenSize)
  let sc = if g.scale > 0.0'f32: g.scale else: 1.0'f32
  let scx = if g.scaleX > 0.0'f32: g.scaleX else: 1.0'f32
  let scy = if g.scaleY > 0.0'f32: g.scaleY else: 1.0'f32
  let scz = if g.scaleZ > 0.0'f32: g.scaleZ else: 1.0'f32

  let cx = gizmoCol(ddGizmoAxisX, g.hotAxis, false)
  let cy = gizmoCol(ddGizmoAxisY, g.hotAxis, false)
  let cz = gizmoCol(ddGizmoAxisZ, g.hotAxis, false)
  let call =
    if g.hotAxis == ddGizmoAxisAll:
      gizmoCol(ddGizmoAxisAll, g.hotAxis, false)
    else:
      Rgba(r: 255'u8, g: 220'u8, b: 50'u8, a: 255'u8)

  let shaft = ShaftF
  let ch = CubeHF

  # Each axis end cube moves by its own per-axis scale x uniform scale
  let ex = add3(g.origin, scale3(g.axisX, s * shaft * sc * scx))
  let ey = add3(g.origin, scale3(g.axisY, s * shaft * sc * scy))
  let ez = add3(g.origin, scale3(g.axisZ, s * shaft * sc * scz))

  pushColor(cx)
  gizmoCube(ex, g.axisX, g.axisY, g.axisZ, s * ch * sc * scx)
  line(g.origin, ex)
  color(cy)
  gizmoCube(ey, g.axisX, g.axisY, g.axisZ, s * ch * sc * scy)
  line(g.origin, ey)
  color(cz)
  gizmoCube(ez, g.axisX, g.axisY, g.axisZ, s * ch * sc * scz)
  line(g.origin, ez)
  color(call)
  gizmoCube(g.origin, g.axisX, g.axisY, g.axisZ, s * ch * 0.9'f32)

  let h = g.hotAxis
  if h == ddGizmoAxisX or h == ddGizmoAxisY or h == ddGizmoAxisZ:
    let dir =
      if h == ddGizmoAxisX: g.axisX
      elif h == ddGizmoAxisY: g.axisY
      else: g.axisZ
    let hsc =
      if h == ddGizmoAxisX: scx
      elif h == ddGizmoAxisY: scy
      else: scz
    let endPos = add3(g.origin, scale3(dir, s * shaft * sc * hsc))
    color(gizmoCol(h, h, false))
    gizmoThickLine(g.origin, endPos, dir, s)

  popColors(1)

proc gizmoIsDragging*(): bool =
  result = pick.claimed
