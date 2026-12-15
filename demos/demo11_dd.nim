# Interactive demo for dd3d (port of KIT's demos/11_dd.c).
#
# Controls:
#   Mouse drag (LMB)  - orbit camera
#   Scroll wheel      - zoom
#   R                 - reset camera
#   ESC / Q           - quit

import std/[syncio, strutils]
import kit
import kit/dd  # GAP: see docs/bugs/qualified-access-through-reexported-module.md

{.feature: "assumeSync".}

# ----------------------------------------------------------------------------
# Orbit camera state

type
  OrbitalCamera = object
    yaw, pitch, distance: float32
    target: Vec3

proc orbitalToDd(oc: OrbitalCamera; cam: var Camera) =
  let y = oc.yaw * (DdPi / 180.0'f32)
  let p = oc.pitch * (DdPi / 180.0'f32)
  let d = oc.distance
  cam.position.x = oc.target.x + d * SDL_cosf(p) * SDL_sinf(y)
  cam.position.y = oc.target.y + d * SDL_sinf(p)
  cam.position.z = oc.target.z + d * SDL_cosf(p) * SDL_cosf(y)
  cam.target = oc.target
  cam.up = dd3(0, 1, 0)
  cam.fovY = 60.0'f32
  cam.nearZ = 0.1'f32
  cam.farZ = 500.0'f32

func fmt1(v: float32): string =
  result = formatFloat(float64(v), ffDecimal, 1)

proc rod(v, k: Vec3; c, s: float32): Vec3 =
  result = add3(
    add3(scale3(v, c), scale3(cross3(k, v), s)),
    scale3(k, dot3(k, v) * (1.0'f32 - c)))

# -------------------------------------------------------------------------
# Scene drawing

proc drawScene(t: float32; gizmoMode: int; gw: var GizmoDesc;
    inp: GizmoInput; delta: var GizmoDelta) =
  # ---- Ground grid ----
  # Two-pass grid: major lines every 1 unit, 4 minor subdivisions.
  # Axes are drawn automatically at grid extent, on top of the grid.
  dd.grid(dd3(0, 0, 0), 1.0'f32, 20,
    rgba(100'u8, 100'u8, 100'u8, 255'u8),
    rgba(50'u8, 50'u8, 50'u8, 255'u8), 4)

  # ---- Static AABB ----
  color(DdCyan)
  dd.aabb(dd3(-5, 0, -2), dd3(-3, 2, 0))

  # ---- v5: Group 1 = "physics" - toggle with P key ----
  setGroup(1)
  label(dd3(-5, 2.5'f32, -2), "[physics group]")
  setGroup(0)

  # ---- Animated sphere ----
  let spherePos = dd3(
    2.0'f32 * SDL_cosf(t * 0.8'f32),
    1.0'f32 + 0.5'f32 * SDL_sinf(t * 1.3'f32),
    2.0'f32 * SDL_sinf(t * 0.8'f32))
  color(DdYellow)
  dd.sphere(spherePos, 0.6'f32)
  color(DdWhite)
  dd.point(spherePos, 0.15'f32)

  # v5: label on the sphere
  color(DdYellow)
  label(add3(spherePos, dd3(0, 0.8'f32, 0)),
    &("sphere (", fmt1(spherePos.x), ", ", fmt1(spherePos.y), ", ",
      fmt1(spherePos.z), ")"))

  # ---- Capsule ----
  color(DdLime)
  dd.capsule(dd3(3, -0.5'f32, 3), dd3(3, 1.5'f32, 3), 0.4'f32)
  label(dd3(3, 2.1'f32, 3), "capsule")

  # ---- OBB (rotates) ----
  color(DdOrange)
  let a = t * 0.5'f32
  let obbAx = dd3(SDL_cosf(a), 0, -SDL_sinf(a))
  let obbAy = dd3(0, 1, 0)
  let obbAz = dd3(SDL_sinf(a), 0, SDL_cosf(a))
  dd.obb(dd3(-2, 1, 3),
    scale3(obbAx, 1.0'f32),
    scale3(obbAy, 0.5'f32),
    scale3(obbAz, 0.7'f32))

  # ---- Cone / ray ----
  color(rgba(180'u8, 255'u8, 80'u8, 255'u8))
  dd.cone(dd3(0, 3, 0), dd3(0, 0, 0), 1.5'f32, 16)
  # v5: timed label at cone apex — stays 2 seconds, re-triggered each frame
  color(rgba(180'u8, 255'u8, 80'u8, 255'u8))
  label(dd3(0, 3.3'f32, 0), "cone apex")

  let rayDir = dd3(SDL_cosf(t * 0.4'f32), 0.4'f32, SDL_sinf(t * 0.4'f32))
  color(DdRed)
  dd.ray(dd3(0, 0.05'f32, 0), rayDir, 4.0'f32)

  # ---- Triangle ----
  color(rgba(255'u8, 180'u8, 80'u8, 255'u8))
  dd.triangle(
    dd3(-1, 0, -3),
    dd3(1, 0, -3),
    dd3(0, 2, -3))

  # ---- Circle in XZ plane ----
  color(DdCyan)
  dd.circle(dd3(5, 0.01'f32, -2), dd3(0, 1, 0), 1.2'f32, 32)

  # ---- Bouncing box for fun ----
  color(DdGreen)
  let bh = 0.5'f32 + 0.5'f32 * abs(SDL_sinf(t * 1.8'f32))
  dd.box(dd3(-3, bh, 4), dd3(0.4'f32, bh, 0.4'f32))

  # ---- Frustum of a secondary camera ----
  let secCam = Camera(
    position: dd3(8, 5, -4),
    target: dd3(0, 0, 0),
    up: dd3(0, 1, 0),
    fovY: 45.0'f32,
    nearZ: 0.5'f32,
    farZ: 15.0'f32)
  let sv = m4Lookat(secCam.position, secCam.target, secCam.up)
  let sp = m4Perspective(secCam.fovY, 1.777'f32, secCam.nearZ,
    secCam.farZ)
  let svp = m4Mul(sp, sv)

  # Gauss-Jordan 4x4 inversion
  var src = default(array[4, array[8, float32]])
  for r in 0..<4:
    for c in 0..<4:
      src[r][c] = svp.m[c][r] # transpose col->row
    for c in 4..<8:
      src[r][c] = if c - 4 == r: 1.0'f32 else: 0.0'f32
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
    let inv = 1.0'f32 / src[col][col]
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
  dd.frustum(invSvp)

  # ---- v5.1 new primitives ----
  # Camera body
  color(rgba(200'u8, 200'u8, 50'u8, 255'u8))
  dd.camera(dd3(8, 5, -4), dd3(-8, -5, 4), dd3(0, 1, 0))

  # AABB corner ticks
  color(DdOrange)
  dd.aabbCorners(dd3(5, 0, 3), dd3(7, 2, 5))
  label(dd3(6, 2.3'f32, 4), "corners")

  # Diamond marker
  color(DdCyan)
  dd.diamond(dd3(-4, 1, -4), dd3(0, 1, 0), 0.4'f32)
  label(dd3(-4, 1.8'f32, -4), "diamond")

  # Boid
  color(DdMagenta)
  dd.boid(dd3(6, 0.1'f32, 0), dd3(-1, 0, -0.5'f32))

  # Position marker
  color(rgba(255'u8, 160'u8, 80'u8, 200'u8))
  dd.position(dd3(-6, 3, 2), 0.6'f32)
  dd.position(dd3(-8, -3, 2), 0.6'f32)

  # Prism variants
  color(DdPurple)
  dd.prism(dd3(4, 0, -4), 0.8'f32, 0.0'f32, dd3(0, 1, 0), 5) # pentagon
  color(DdCyan)
  dd.prism(dd3(6, 0, -4), 0.8'f32, 0.0'f32, dd3(0, 1, 0), 6) # hexagon
  color(DdGreen)
  dd.prism(dd3(5, 0, -6), 0.6'f32, -1.5'f32, dd3(0, 1, 0), 6) # hex prism

  # 3-D world text
  color(rgba(180'u8, 255'u8, 80'u8, 255'u8))
  label3d(dd3(-1, 4.2'f32, 0), 0.012'f32, "hello\ndd3d v5")
  label3d(dd3(-4, 0.1'f32, -6), 0.010'f32, "text3d = world space")

  # ---- v6: thickness + stipple showcase ----
  setStyle(Style(thickness: 3.0'f32, stipple: DdStippleSolid,
    stipplePx: 16'u8, stippleSpeed: 0.0'f32))
  color(rgba(255'u8, 100'u8, 100'u8, 255'u8))
  dd.box(dd3(6, 1, -8), dd3(1, 1, 1))
  color(DdWhite)
  label(dd3(6, 2.5'f32, -8), "thick")

  setStyle(Style(thickness: 1.0'f32, stipple: DdStippleDash,
    stipplePx: 16'u8, stippleSpeed: 0.0'f32))
  color(rgba(100'u8, 200'u8, 255'u8, 255'u8))
  dd.box(dd3(9, 1, -8), dd3(1, 1, 1))
  color(DdWhite)
  label(dd3(9, 2.5'f32, -8), "dash")

  setStyle(Style(thickness: 1.0'f32, stipple: DdStippleDot,
    stipplePx: 12'u8, stippleSpeed: 0.0'f32))
  color(rgba(100'u8, 255'u8, 150'u8, 255'u8))
  dd.sphere(dd3(12, 1, -8), 1.0'f32)
  color(DdWhite)
  label(dd3(12, 2.5'f32, -8), "dot")

  # Animated: marching ants — speed=8 means one full rotation/sec
  setStyle(Style(thickness: 2.0'f32, stipple: DdStippleDash,
    stipplePx: 16'u8, stippleSpeed: 8.0'f32))
  color(DdYellow)
  dd.box(dd3(15, 1, -8), dd3(1, 1, 1))
  color(DdWhite)
  label(dd3(15, 2.5'f32, -8), "marching")

  # Animated thick dash-dot
  setStyle(Style(thickness: 4.0'f32, stipple: DdStippleDashDot,
    stipplePx: 20'u8, stippleSpeed: 4.0'f32))
  color(DdMagenta)
  dd.circle(dd3(18, 1, -8), dd3(0, 1, 0), 1.0'f32, 32)
  color(DdWhite)
  label(dd3(18, 2.5'f32, -8), "anim+thick")

  # Reverse direction
  setStyle(Style(thickness: 1.0'f32, stipple: DdStippleDash,
    stipplePx: 16'u8, stippleSpeed: -6.0'f32))
  color(DdCyan)
  dd.circle(dd3(21, 1, -8), dd3(0, 1, 0), 1.0'f32, 32)
  color(DdWhite)
  label(dd3(21, 2.5'f32, -8), "reverse")

  resetStyle()
  # Run update BEFORE draw so hot_axis is set for the draw call
  if gizmoMode == 0:
    gizmoUpdateTranslate(gw, inp, delta)
    gizmoTranslate(gw)
  elif gizmoMode == 1:
    gizmoUpdateRotate(gw, inp, delta)
    gizmoRotate(gw)
  else:
    gizmoUpdateScale(gw, inp, delta)
    gizmoScale(gw)

  # ---- Static visual-only gizmo on the rotating OBB ----
  let a2 = t * 0.5'f32
  let go = GizmoDesc(
    origin: dd3(-2, 1, 3),
    axisX: dd3(SDL_cosf(a2), 0, SDL_sinf(a2)),
    axisY: dd3(0, 1, 0),
    axisZ: dd3(-SDL_sinf(a2), 0, SDL_cosf(a2)),
    screenSize: 80.0'f32,
    scale: 0.0'f32,
    scaleX: 0.0'f32,
    scaleY: 0.0'f32,
    scaleZ: 0.0'f32,
    hotAxis: ddGizmoAxisNone)
  if gizmoMode == 0:
    gizmoTranslate(go)
  elif gizmoMode == 1:
    gizmoRotate(go)
  else:
    gizmoScale(go)

# -------------------------------------------------------------------------
# Main

var ctx: nil ptr Context = nil
var orbit = OrbitalCamera(yaw: 35.0'f32, pitch: 25.0'f32,
  distance: 18.0'f32, target: dd3(0, 0, 0))
var running = true
var mouseDown = false
var mousePressed = false
var mouseReleased = false
var mouseX = 0.0'f32
var mouseY = 0.0'f32
var mousePrevX = 0.0'f32
var mousePrevY = 0.0'f32
var orbitDxAccum = 0.0'f32 # accumulated between ticks
var orbitDyAccum = 0.0'f32
var t0 = 0'u64
var gizmoMode = 0 # 0=translate 1=rotate 2=scale
# Interactive gizmo state — caller owns the transform
var gw = GizmoDesc(
  origin: dd3(-6, 0, -5),
  axisX: dd3(1, 0, 0),
  axisY: dd3(0, 1, 0),
  axisZ: dd3(0, 0, 1),
  screenSize: 110.0'f32,
  scale: 1.0'f32,
  scaleX: 1.0'f32,
  scaleY: 1.0'f32,
  scaleZ: 1.0'f32,
  hotAxis: ddGizmoAxisNone)
var gwAngle = 0.0'f32 # accumulated rotation angle (radians)
var gwScale = 1.0'f32 # accumulated scale factor
var physVisible = true
const ModeNames = ["TRANSLATE", "ROTATE", "SCALE"]

proc demo(ev: Event) =
  # KIT bug: W and H are non-static locals in main(), so a window resize is
  # forgotten on the next call; kept as locals to preserve that behaviour.
  var W = 1280
  var H = 720

  if ev.init:
    discard render.open(W, H, 0.85'f32, 0'u64)

    discard SDL_SetRenderDrawBlendMode(render.handle(), SDL_BLENDMODE_BLEND)

    ctx = createContext(render.handle())

    # v5: enable depth fade
    let fade = DepthFade(enabled: true, fadeNear: 4.0'f32,
      fadeFar: 60.0'f32, minAlpha: 25'u8)
    setDepthFade(fade)

    t0 = SDL_GetTicks()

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
        orbit.yaw = 35.0'f32
        orbit.pitch = 25.0'f32
        orbit.distance = 18.0'f32
      # G cycles gizmo mode
      if event.key.key == SDLK_SPACE:
        gizmoMode = (gizmoMode + 1) mod 3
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
      orbit.distance -= event.wheel.y * 0.8'f32
      if orbit.distance < 1.0'f32:
        orbit.distance = 1.0'f32
    of SDL_EVENT_WINDOW_RESIZED:
      W = int(event.window.data1)
      H = int(event.window.data2)
      setViewport(W, H)
    else:
      discard

  if ev.tick > 0.0'f32:
    let t = float32(SDL_GetTicks() - t0) / 1000.0'f32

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
      vpX: 0.0'f32,
      vpY: 0.0'f32)

    # Clear edge-triggered flags for next tick
    mousePressed = false
    mouseReleased = false

    # Render
    discard SDL_SetRenderDrawColor(render.handle(), 18'u8, 18'u8, 22'u8,
      255'u8)
    discard SDL_RenderClear(render.handle())

    var delta = GizmoDelta(active: false, part: ddGizmoAxisNone,
      translate: dd3(0, 0, 0), rotate: 0.0'f32, scale: 1.0'f32)
    delta.scale = 1.0'f32

    beginFrame(float64(t), W, H)
    drawScene(t, gizmoMode, gw, inp, delta)
    endFrame()

    # Apply orbit only if gizmo didn't claim the drag this tick
    if not gizmoIsDragging():
      orbit.yaw -= orbitDxAccum * 0.4'f32
      orbit.pitch -= orbitDyAccum * 0.4'f32
      if orbit.pitch > 89.0'f32:
        orbit.pitch = 89.0'f32
      if orbit.pitch < -89.0'f32:
        orbit.pitch = -89.0'f32
    orbitDxAccum = 0.0'f32
    orbitDyAccum = 0.0'f32

    # Apply delta to the gizmo's own transform
    if delta.active:
      # Translation
      gw.origin = add3(gw.origin, delta.translate)

      # Rotation: Rodrigues around the dragged axis
      if delta.rotate != 0.0'f32:
        # For VIEW part, rotate around camera-forward
        let k =
          if delta.part == ddGizmoAxisX: gw.axisX
          elif delta.part == ddGizmoAxisY: gw.axisY
          elif delta.part == ddGizmoAxisZ: gw.axisZ
          else: norm3(sub3(gw.origin, cam.position)) # VIEW
        let c = SDL_cosf(delta.rotate)
        let ss = SDL_sinf(delta.rotate)
        gw.axisX = rod(gw.axisX, k, c, ss)
        gw.axisY = rod(gw.axisY, k, c, ss)
        gw.axisZ = rod(gw.axisZ, k, c, ss)
        gwAngle += delta.rotate

      # Scale: apply to the dragged axis only, or all if ALL
      if delta.scale != 1.0'f32:
        if delta.part == ddGizmoAxisAll:
          gwScale *= delta.scale
          if gwScale < 0.05'f32:
            gwScale = 0.05'f32
          if gwScale > 20.0'f32:
            gwScale = 20.0'f32
          gw.scale = gwScale
        elif delta.part == ddGizmoAxisX:
          gw.scaleX *= delta.scale
          if gw.scaleX < 0.05'f32:
            gw.scaleX = 0.05'f32
          if gw.scaleX > 20.0'f32:
            gw.scaleX = 20.0'f32
        elif delta.part == ddGizmoAxisY:
          gw.scaleY *= delta.scale
          if gw.scaleY < 0.05'f32:
            gw.scaleY = 0.05'f32
          if gw.scaleY > 20.0'f32:
            gw.scaleY = 20.0'f32
        elif delta.part == ddGizmoAxisZ:
          gw.scaleZ *= delta.scale
          if gw.scaleZ < 0.05'f32:
            gw.scaleZ = 0.05'f32
          if gw.scaleZ > 20.0'f32:
            gw.scaleZ = 20.0'f32

    # HUD
    let st = getStats()
    var hud = &("dd3d v5 - lines:", st.linesDrawn, "/", st.linesSubmitted,
      " timed:", st.timedLinesActive, " labels:", st.labelsDrawn,
      " - SPC=[", ModeNames[gizmoMode],
      "]  P=physics-group  LMB=drag/orbit  Scroll=zoom  R=reset")
    discard SDL_SetWindowTitle(window.handle(), toCString(hud))

    discard SDL_RenderPresent(render.handle())
    SDL_Delay(8'u32) # ~120 fps cap

  if ev.quit:
    destroyContext(ctx)

app.main(demo, "11_dd.c")
syncio.quit app.run()
