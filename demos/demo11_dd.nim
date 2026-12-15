# Interactive demo for dd3d (port of KIT's demos/11_dd.c).
#
# Controls:
#   Mouse drag (LMB)  - orbit camera
#   Scroll wheel      - zoom
#   R                 - reset camera
#   ESC / Q           - quit

import std/[math, syncio, strutils, monotimes]
import kit
import kit/sdl

{.feature: "assumeSync".}

# ----------------------------------------------------------------------------
# Orbit camera state

type
  OrbitalCamera = object
    yaw, pitch, distance: float32
    target: Vec3

proc orbitalToDd(oc: OrbitalCamera; cam: var Camera) =
  let y = oc.yaw * (DdPi / 180)
  let p = oc.pitch * (DdPi / 180)
  let d = oc.distance
  cam.position.x = oc.target.x + d * cos(p) * sin(y)
  cam.position.y = oc.target.y + d * sin(p)
  cam.position.z = oc.target.z + d * cos(p) * cos(y)
  cam.target = oc.target
  cam.up = dd3(0, 1, 0)
  cam.fovY = 60
  cam.nearZ = 0.1
  cam.farZ = 500

func fmt1(v: float32): string =
  result = formatFloat(float64(v), ffDecimal, 1)

proc rod(v, k: Vec3; c, s: float32): Vec3 =
  result = add3(
    add3(scale3(v, c), scale3(cross3(k, v), s)),
    scale3(k, dot3(k, v) * (1 - c)))

# -------------------------------------------------------------------------
# Scene drawing

proc drawScene(t: float32; gizmoMode: GizmoKind; gw: var GizmoDesc;
    inp: GizmoInput; delta: var GizmoDelta) =
  # ---- Ground grid ----
  # Two-pass grid: major lines every 1 unit, 4 minor subdivisions.
  # Axes are drawn automatically at grid extent, on top of the grid.
  grid(dd3(0, 0, 0), cellSize = 1, cells = 20,
    majorColor = rgba(100'u8, 100'u8, 100'u8, 255'u8),
    minorColor = rgba(50'u8, 50'u8, 50'u8, 255'u8), subdivisions = 4)

  # ---- Static AABB ----
  color(DdCyan)
  aabb(dd3(-5, 0, -2), dd3(-3, 2, 0))

  # ---- v5: Group 1 = "physics" - toggle with P key ----
  setGroup(1)
  label(dd3(-5, 2.5, -2), "[physics group]")
  setGroup(0)

  # ---- Animated sphere ----
  let spherePos = dd3(
    2 * cos(t * 0.8),
    1 + 0.5 * sin(t * 1.3),
    2 * sin(t * 0.8))
  color(DdYellow)
  sphere(spherePos, 0.6)
  color(DdWhite)
  point(spherePos, 0.15)

  # v5: label on the sphere
  color(DdYellow)
  label(add3(spherePos, dd3(0, 0.8, 0)),
    &("sphere (", fmt1(spherePos.x), ", ", fmt1(spherePos.y), ", ",
      fmt1(spherePos.z), ")"))

  # ---- Capsule ----
  color(DdLime)
  capsule(dd3(3, -0.5, 3), dd3(3, 1.5, 3), 0.4)
  label(dd3(3, 2.1, 3), "capsule")

  # ---- OBB (rotates) ----
  color(DdOrange)
  let a = t * 0.5
  let obbAx = dd3(cos(a), 0, -sin(a))
  let obbAy = dd3(0, 1, 0)
  let obbAz = dd3(sin(a), 0, cos(a))
  obb(dd3(-2, 1, 3),
    scale3(obbAx, 1),
    scale3(obbAy, 0.5),
    scale3(obbAz, 0.7))

  # ---- Cone / ray ----
  color(rgba(180'u8, 255'u8, 80'u8, 255'u8))
  cone(dd3(0, 3, 0), dd3(0, 0, 0), 1.5, 16)
  # v5: timed label at cone apex — stays 2 seconds, re-triggered each frame
  color(rgba(180'u8, 255'u8, 80'u8, 255'u8))
  label(dd3(0, 3.3, 0), "cone apex")

  let rayDir = dd3(cos(t * 0.4), 0.4, sin(t * 0.4))
  color(DdRed)
  ray(dd3(0, 0.05, 0), rayDir, 4)

  # ---- Triangle ----
  color(rgba(255'u8, 180'u8, 80'u8, 255'u8))
  triangle(
    dd3(-1, 0, -3),
    dd3(1, 0, -3),
    dd3(0, 2, -3))

  # ---- Circle in XZ plane ----
  color(DdCyan)
  circle(dd3(5, 0.01, -2), dd3(0, 1, 0), 1.2, 32)

  # ---- Bouncing box for fun ----
  color(DdGreen)
  let bh = 0.5 + 0.5 * abs(sin(t * 1.8))
  box(dd3(-3, bh, 4), dd3(0.4, bh, 0.4))

  # ---- Frustum of a secondary camera ----
  let secCam = Camera(
    position: dd3(8, 5, -4),
    target: dd3(0, 0, 0),
    up: dd3(0, 1, 0),
    fovY: 45,
    nearZ: 0.5,
    farZ: 15)
  let sv = m4Lookat(secCam.position, secCam.target, secCam.up)
  let sp = m4Perspective(secCam.fovY, 1.777, secCam.nearZ,
    secCam.farZ)
  let svp = m4Mul(sp, sv)

  # Gauss-Jordan 4x4 inversion
  var src = default(array[4, array[8, float32]])
  for r in 0..<4:
    for c in 0..<4:
      src[r][c] = svp.m[c][r] # transpose col->row
    for c in 4..<8:
      src[r][c] = if c - 4 == r: 1'f32 else: 0'f32
  for col in 0..<4:
    # pivot
    var pivot = col
    for r in col + 1 ..< 4:
      if abs(src[r][col]) > abs(src[pivot][col]):
        pivot = r
    var tmp = default(array[8, float32])
    tmp = src[col]
    src[col] = src[pivot]
    src[pivot] = tmp
    let inv = 1 / src[col][col]
    for c in 0..<8:
      src[col][c] *= inv
    for r in 0..<4:
      if r != col:
        let f = src[r][col]
        for c in 0..<8:
          src[r][c] -= f * src[col][c]
  var invSvp = Mat4(m: default(array[4, array[4, float32]]))
  for r in 0..<4:
    for c in 0..<4:
      invSvp.m[c][r] = src[r][c + 4] # put back into col-major

  color(rgba(200'u8, 200'u8, 50'u8, 255'u8))
  frustum(invSvp)

  # ---- v5.1 new primitives ----
  # Camera body
  color(rgba(200'u8, 200'u8, 50'u8, 255'u8))
  camera(dd3(8, 5, -4), dd3(-8, -5, 4), dd3(0, 1, 0))

  # AABB corner ticks
  color(DdOrange)
  aabbCorners(dd3(5, 0, 3), dd3(7, 2, 5))
  label(dd3(6, 2.3, 4), "corners")

  # Diamond marker
  color(DdCyan)
  diamond(dd3(-4, 1, -4), dd3(0, 1, 0), 0.4)
  label(dd3(-4, 1.8, -4), "diamond")

  # Boid
  color(DdMagenta)
  boid(dd3(6, 0.1, 0), dd3(-1, 0, -0.5))

  # Position marker
  color(rgba(255'u8, 160'u8, 80'u8, 200'u8))
  position(dd3(-6, 3, 2), 0.6)
  position(dd3(-8, -3, 2), 0.6)

  # Prism variants
  color(DdPurple)
  prism(dd3(4, 0, -4), 0.8, 0, dd3(0, 1, 0), 5) # pentagon
  color(DdCyan)
  prism(dd3(6, 0, -4), 0.8, 0, dd3(0, 1, 0), 6) # hexagon
  color(DdGreen)
  prism(dd3(5, 0, -6), 0.6, -1.5, dd3(0, 1, 0), 6) # hex prism

  # 3-D world text
  color(rgba(180'u8, 255'u8, 80'u8, 255'u8))
  label3d(dd3(-1, 4.2, 0), 0.012, "hello\ndd3d v5")
  label3d(dd3(-4, 0.1, -6), 0.010, "text3d = world space")

  # ---- v6: thickness + stipple showcase ----
  setStyle(Style(thickness: 3, stipple: DdStippleSolid,
    stipplePx: 16, stippleSpeed: 0))
  color(rgba(255'u8, 100'u8, 100'u8, 255'u8))
  box(dd3(6, 1, -8), dd3(1, 1, 1))
  color(DdWhite)
  label(dd3(6, 2.5, -8), "thick")

  setStyle(Style(thickness: 1, stipple: DdStippleDash,
    stipplePx: 16, stippleSpeed: 0))
  color(rgba(100'u8, 200'u8, 255'u8, 255'u8))
  box(dd3(9, 1, -8), dd3(1, 1, 1))
  color(DdWhite)
  label(dd3(9, 2.5, -8), "dash")

  setStyle(Style(thickness: 1, stipple: DdStippleDot,
    stipplePx: 12, stippleSpeed: 0))
  color(rgba(100'u8, 255'u8, 150'u8, 255'u8))
  sphere(dd3(12, 1, -8), 1)
  color(DdWhite)
  label(dd3(12, 2.5, -8), "dot")

  # Animated: marching ants — speed=8 means one full rotation/sec
  setStyle(Style(thickness: 2, stipple: DdStippleDash,
    stipplePx: 16, stippleSpeed: 8))
  color(DdYellow)
  box(dd3(15, 1, -8), dd3(1, 1, 1))
  color(DdWhite)
  label(dd3(15, 2.5, -8), "marching")

  # Animated thick dash-dot
  setStyle(Style(thickness: 4, stipple: DdStippleDashDot,
    stipplePx: 20, stippleSpeed: 4))
  color(DdMagenta)
  circle(dd3(18, 1, -8), dd3(0, 1, 0), 1, 32)
  color(DdWhite)
  label(dd3(18, 2.5, -8), "anim+thick")

  # Reverse direction
  setStyle(Style(thickness: 1, stipple: DdStippleDash,
    stipplePx: 16, stippleSpeed: -6))
  color(DdCyan)
  circle(dd3(21, 1, -8), dd3(0, 1, 0), 1, 32)
  color(DdWhite)
  label(dd3(21, 2.5, -8), "reverse")

  resetStyle()
  # Run update BEFORE draw so hot_axis is set for the draw call
  if gizmoMode == Translate:
    updateTranslate(gw, inp, delta)
    translate(gw)
  elif gizmoMode == Rotate:
    updateRotate(gw, inp, delta)
    rotate(gw)
  else:
    updateScale(gw, inp, delta)
    scale(gw)

  # ---- Static visual-only gizmo on the rotating OBB ----
  let a2 = t * 0.5
  let go = GizmoDesc(
    origin: dd3(-2, 1, 3),
    axisX: dd3(cos(a2), 0, sin(a2)),
    axisY: dd3(0, 1, 0),
    axisZ: dd3(-sin(a2), 0, cos(a2)),
    screenSize: 80,
    scale: 0,
    scaleX: 0,
    scaleY: 0,
    scaleZ: 0,
    hotAxis: None)
  if gizmoMode == Translate:
    translate(go)
  elif gizmoMode == Rotate:
    rotate(go)
  else:
    scale(go)

# -------------------------------------------------------------------------
# Main

var ctx: nil ptr Context = nil
var W = 1280
var H = 720
var orbit = OrbitalCamera(yaw: 35, pitch: 25,
  distance: 18, target: dd3(0, 0, 0))
var running = true
var mouseDown = false
var mousePressed = false
var mouseReleased = false
var mouseX: float32 = 0
var mouseY: float32 = 0
var mousePrevX: float32 = 0
var mousePrevY: float32 = 0
var orbitDxAccum: float32 = 0 # accumulated between ticks
var orbitDyAccum: float32 = 0
var t0: int64 = 0
var gizmoMode = GizmoKind.Translate
# Interactive gizmo state — caller owns the transform
var gw = GizmoDesc(
  origin: dd3(-6, 0, -5),
  axisX: dd3(1, 0, 0),
  axisY: dd3(0, 1, 0),
  axisZ: dd3(0, 0, 1),
  screenSize: 110,
  scale: 1,
  scaleX: 1,
  scaleY: 1,
  scaleZ: 1,
  hotAxis: None)
var gwAngle: float32 = 0 # accumulated rotation angle (radians)
var gwScale: float32 = 1 # accumulated scale factor
var physVisible = true
const ModeNames: array[GizmoKind, string] = [
  "TRANSLATE", "TRANSLATE2D", "ROTATE", "ROTATE2D", "SCALE"]

proc demo(ev: Event) =
  # KIT declares W and H as non-static locals, so a window resize is lost
  # before the next call; the port keeps them across frames.
  if ev.init:
    discard render.open(W, H, area = 0.85)

    discard SDL_SetRenderDrawBlendMode(render.handle(), SDL_BLENDMODE_BLEND)

    ctx = createContext(render.handle())

    # v5: enable depth fade
    let fade = DepthFade(enabled: true, fadeNear: 4,
      fadeFar: 60, minAlpha: 25)
    setDepthFade(fade)

    t0 = getMonoTime().ticks

  let emitPtr = ev.emit
  if emitPtr != nil:
    let event = emitPtr
    case event.`type`
    of SDL_EVENT_QUIT:
      app.quit(0)
    of SDL_EVENT_KEY_DOWN:
      if event.key.key == SDLK_ESCAPE or event.key.key == SDLK_Q:
        app.quit(0)
      if event.key.key == SDLK_R:
        orbit.yaw = 35
        orbit.pitch = 25
        orbit.distance = 18
      # G cycles gizmo mode
      if event.key.key == SDLK_SPACE:
        case gizmoMode
        of Translate: gizmoMode = Rotate
        of Rotate: gizmoMode = Scale
        else: gizmoMode = Translate
      # P toggles physics group (group 1)
      if event.key.key == SDLK_P:
        physVisible = not physVisible
        setGroupVisible(1, physVisible)
    of SDL_EVENT_MOUSE_BUTTON_DOWN:
      if uint32(event.button.button) == SDL_BUTTON_LEFT:
        # Only start orbit if gizmo didn't consume the press.
        mousePressed = true
        mouseDown = true
        mouseX = event.button.x
        mouseY = event.button.y
        mousePrevX = mouseX
        mousePrevY = mouseY
    of SDL_EVENT_MOUSE_BUTTON_UP:
      if uint32(event.button.button) == SDL_BUTTON_LEFT:
        mouseReleased = true
        mouseDown = false
    of SDL_EVENT_MOUSE_MOTION:
      mouseX = event.motion.x
      mouseY = event.motion.y
      if mouseDown:
        # Accumulate — do NOT apply here. Orbit is applied after
        # dd_gizmoUpdate* so we can check dd_gizmoIsDragging().
        orbitDxAccum += mouseX - mousePrevX
        orbitDyAccum += mouseY - mousePrevY
        mousePrevX = mouseX
        mousePrevY = mouseY
    of SDL_EVENT_MOUSE_WHEEL:
      orbit.distance -= event.wheel.y * 0.8
      if orbit.distance < 1:
        orbit.distance = 1
    of SDL_EVENT_WINDOW_RESIZED:
      W = int(event.window.data1)
      H = int(event.window.data2)
      setViewport(W, H)
    else:
      discard

  if ev.tick > 0:
    let t = float32(getMonoTime().ticks - t0) / 1_000_000_000

    # Update camera
    var cam = Camera()
    orbitalToDd(orbit, cam)
    setCamera(cam)

    # Build input snapshot BEFORE clearing edge flags
    let inp = GizmoInput(
      mouseX: mouseX,
      mouseY: mouseY,
      mouseDown: mouseDown,
      mousePressed: mousePressed,
      mouseReleased: mouseReleased,
      vpX: 0,
      vpY: 0)

    # Clear edge-triggered flags for next tick
    mousePressed = false
    mouseReleased = false

    # Render
    discard SDL_SetRenderDrawColor(render.handle(), 18, 18, 22,
      255)
    discard SDL_RenderClear(render.handle())

    var delta = GizmoDelta(active: false, part: None,
      translate: dd3(0, 0, 0), rotate: 0, scale: 1)
    delta.scale = 1

    beginFrame(float64(t), W, H)
    drawScene(t, gizmoMode, gw, inp, delta)
    endFrame()

    # Apply orbit only if gizmo didn't claim the drag this tick
    if not isDragging():
      orbit.yaw -= orbitDxAccum * 0.4
      orbit.pitch -= orbitDyAccum * 0.4
      if orbit.pitch > 89:
        orbit.pitch = 89
      if orbit.pitch < -89:
        orbit.pitch = -89
    orbitDxAccum = 0
    orbitDyAccum = 0

    # Apply delta to the gizmo's own transform
    if delta.active:
      # Translation
      gw.origin = add3(gw.origin, delta.translate)

      # Rotation: Rodrigues around the dragged axis
      if delta.rotate != 0:
        # For View part, rotate around camera-forward
        let k =
          if delta.part == X: gw.axisX
          elif delta.part == Y: gw.axisY
          elif delta.part == Z: gw.axisZ
          else: norm3(sub3(gw.origin, cam.position)) # View
        let c = cos(delta.rotate)
        let ss = sin(delta.rotate)
        gw.axisX = rod(gw.axisX, k, c, ss)
        gw.axisY = rod(gw.axisY, k, c, ss)
        gw.axisZ = rod(gw.axisZ, k, c, ss)
        gwAngle += delta.rotate

      # Scale: apply to the dragged axis only, or all if All
      if delta.scale != 1:
        if delta.part == All:
          gwScale *= delta.scale
          if gwScale < 0.05:
            gwScale = 0.05
          if gwScale > 20:
            gwScale = 20
          gw.scale = gwScale
        elif delta.part == X:
          gw.scaleX *= delta.scale
          if gw.scaleX < 0.05:
            gw.scaleX = 0.05
          if gw.scaleX > 20:
            gw.scaleX = 20
        elif delta.part == Y:
          gw.scaleY *= delta.scale
          if gw.scaleY < 0.05:
            gw.scaleY = 0.05
          if gw.scaleY > 20:
            gw.scaleY = 20
        elif delta.part == Z:
          gw.scaleZ *= delta.scale
          if gw.scaleZ < 0.05:
            gw.scaleZ = 0.05
          if gw.scaleZ > 20:
            gw.scaleZ = 20

    # HUD
    let st = getStats()
    var hud = &("dd3d v5 - lines:", st.linesDrawn, "/", st.linesSubmitted,
      " timed:", st.timedLinesActive, " labels:", st.labelsDrawn,
      " - SPC=[", ModeNames[gizmoMode],
      "]  P=physics-group  LMB=drag/orbit  Scroll=zoom  R=reset")
    discard SDL_SetWindowTitle(window.handle(), toCString(hud))

    discard SDL_RenderPresent(render.handle())
    SDL_Delay(8) # ~120 fps cap

  if ev.quit:
    destroyContext(ctx)

app.main(demo, "11_dd.c")
syncio.quit app.run()
