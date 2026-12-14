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
    target: dd.Vec3

proc orbitalToDd(oc: OrbitalCamera; cam: var dd.Camera) =
  let y = oc.yaw * (dd.ddPi / 180.0'f32)
  let p = oc.pitch * (dd.ddPi / 180.0'f32)
  let d = oc.distance
  cam.position.x = oc.target.x + d * SDL_cosf(p) * SDL_sinf(y)
  cam.position.y = oc.target.y + d * SDL_sinf(p)
  cam.position.z = oc.target.z + d * SDL_cosf(p) * SDL_cosf(y)
  cam.target = oc.target
  cam.up = dd.dd3(0, 1, 0)
  cam.fovY = 60.0'f32
  cam.nearZ = 0.1'f32
  cam.farZ = 500.0'f32

func fmt1(v: float32): string =
  result = formatFloat(float64(v), ffDecimal, 1)

proc rod(v, k: dd.Vec3; c, s: float32): dd.Vec3 =
  result = dd.add3(
    dd.add3(dd.scale3(v, c), dd.scale3(dd.cross3(k, v), s)),
    dd.scale3(k, dd.dot3(k, v) * (1.0'f32 - c)))

# -------------------------------------------------------------------------
# Scene drawing

proc drawScene(t: float32; gizmoMode: int; gw: var dd.GizmoDesc;
    inp: dd.GizmoInput; delta: var dd.GizmoDelta) =
  # ---- Ground grid ----
  # Two-pass grid: major lines every 1 unit, 4 minor subdivisions.
  # Axes are drawn automatically at grid extent, on top of the grid.
  dd.grid(dd.dd3(0, 0, 0), 1.0'f32, 20,
    dd.rgba(100'u8, 100'u8, 100'u8, 255'u8),
    dd.rgba(50'u8, 50'u8, 50'u8, 255'u8), 4)

  # ---- Static AABB ----
  dd.color(dd.ddCyan)
  dd.aabb(dd.dd3(-5, 0, -2), dd.dd3(-3, 2, 0))

  # ---- v5: Group 1 = "physics" - toggle with P key ----
  dd.setGroup(1)
  dd.label(dd.dd3(-5, 2.5'f32, -2), "[physics group]")
  dd.setGroup(0)

  # ---- Animated sphere ----
  let spherePos = dd.dd3(
    2.0'f32 * SDL_cosf(t * 0.8'f32),
    1.0'f32 + 0.5'f32 * SDL_sinf(t * 1.3'f32),
    2.0'f32 * SDL_sinf(t * 0.8'f32))
  dd.color(dd.ddYellow)
  dd.sphere(spherePos, 0.6'f32)
  dd.color(dd.ddWhite)
  dd.point(spherePos, 0.15'f32)

  # v5: label on the sphere
  dd.color(dd.ddYellow)
  dd.label(dd.add3(spherePos, dd.dd3(0, 0.8'f32, 0)),
    &("sphere (", fmt1(spherePos.x), ", ", fmt1(spherePos.y), ", ",
      fmt1(spherePos.z), ")"))

  # ---- Capsule ----
  dd.color(dd.ddLime)
  dd.capsule(dd.dd3(3, -0.5'f32, 3), dd.dd3(3, 1.5'f32, 3), 0.4'f32)
  dd.label(dd.dd3(3, 2.1'f32, 3), "capsule")

  # ---- OBB (rotates) ----
  dd.color(dd.ddOrange)
  let a = t * 0.5'f32
  let obbAx = dd.dd3(SDL_cosf(a), 0, -SDL_sinf(a))
  let obbAy = dd.dd3(0, 1, 0)
  let obbAz = dd.dd3(SDL_sinf(a), 0, SDL_cosf(a))
  dd.obb(dd.dd3(-2, 1, 3),
    dd.scale3(obbAx, 1.0'f32),
    dd.scale3(obbAy, 0.5'f32),
    dd.scale3(obbAz, 0.7'f32))

  # ---- Cone / ray ----
  dd.color(dd.rgba(180'u8, 255'u8, 80'u8, 255'u8))
  dd.cone(dd.dd3(0, 3, 0), dd.dd3(0, 0, 0), 1.5'f32, 16)
  # v5: timed label at cone apex — stays 2 seconds, re-triggered each frame
  dd.color(dd.rgba(180'u8, 255'u8, 80'u8, 255'u8))
  dd.label(dd.dd3(0, 3.3'f32, 0), "cone apex")

  let rayDir = dd.dd3(SDL_cosf(t * 0.4'f32), 0.4'f32, SDL_sinf(t * 0.4'f32))
  dd.color(dd.ddRed)
  dd.ray(dd.dd3(0, 0.05'f32, 0), rayDir, 4.0'f32)

  # ---- Triangle ----
  dd.color(dd.rgba(255'u8, 180'u8, 80'u8, 255'u8))
  dd.triangle(
    dd.dd3(-1, 0, -3),
    dd.dd3(1, 0, -3),
    dd.dd3(0, 2, -3))

  # ---- Circle in XZ plane ----
  dd.color(dd.ddCyan)
  dd.circle(dd.dd3(5, 0.01'f32, -2), dd.dd3(0, 1, 0), 1.2'f32, 32)

  # ---- Bouncing box for fun ----
  dd.color(dd.ddGreen)
  let bh = 0.5'f32 + 0.5'f32 * abs(SDL_sinf(t * 1.8'f32))
  dd.box(dd.dd3(-3, bh, 4), dd.dd3(0.4'f32, bh, 0.4'f32))

  # ---- Frustum of a secondary camera ----
  let secCam = dd.Camera(
    position: dd.dd3(8, 5, -4),
    target: dd.dd3(0, 0, 0),
    up: dd.dd3(0, 1, 0),
    fovY: 45.0'f32,
    nearZ: 0.5'f32,
    farZ: 15.0'f32)
  let sv = dd.m4Lookat(secCam.position, secCam.target, secCam.up)
  let sp = dd.m4Perspective(secCam.fovY, 1.777'f32, secCam.nearZ,
    secCam.farZ)
  let svp = dd.m4Mul(sp, sv)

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
  var invSvp = dd.Mat4(m: default(array[4, array[4, float32]]))
  for r in 0..<4:
    for c in 0..<4:
      invSvp.m[c][r] = src[r][c + 4] # put back into col-major

  dd.color(dd.rgba(200'u8, 200'u8, 50'u8, 255'u8))
  dd.frustum(invSvp)

  # ---- v5.1 new primitives ----
  # Camera body
  dd.color(dd.rgba(200'u8, 200'u8, 50'u8, 255'u8))
  dd.camera(dd.dd3(8, 5, -4), dd.dd3(-8, -5, 4), dd.dd3(0, 1, 0))

  # AABB corner ticks
  dd.color(dd.ddOrange)
  dd.aabbCorners(dd.dd3(5, 0, 3), dd.dd3(7, 2, 5))
  dd.label(dd.dd3(6, 2.3'f32, 4), "corners")

  # Diamond marker
  dd.color(dd.ddCyan)
  dd.diamond(dd.dd3(-4, 1, -4), dd.dd3(0, 1, 0), 0.4'f32)
  dd.label(dd.dd3(-4, 1.8'f32, -4), "diamond")

  # Boid
  dd.color(dd.ddMagenta)
  dd.boid(dd.dd3(6, 0.1'f32, 0), dd.dd3(-1, 0, -0.5'f32))

  # Position marker
  dd.color(dd.rgba(255'u8, 160'u8, 80'u8, 200'u8))
  dd.position(dd.dd3(-6, 3, 2), 0.6'f32)
  dd.position(dd.dd3(-8, -3, 2), 0.6'f32)

  # Prism variants
  dd.color(dd.ddPurple)
  dd.prism(dd.dd3(4, 0, -4), 0.8'f32, 0.0'f32, dd.dd3(0, 1, 0), 5) # pentagon
  dd.color(dd.ddCyan)
  dd.prism(dd.dd3(6, 0, -4), 0.8'f32, 0.0'f32, dd.dd3(0, 1, 0), 6) # hexagon
  dd.color(dd.ddGreen)
  dd.prism(dd.dd3(5, 0, -6), 0.6'f32, -1.5'f32, dd.dd3(0, 1, 0), 6) # hex prism

  # 3-D world text
  dd.color(dd.rgba(180'u8, 255'u8, 80'u8, 255'u8))
  dd.label3d(dd.dd3(-1, 4.2'f32, 0), 0.012'f32, "hello\ndd3d v5")
  dd.label3d(dd.dd3(-4, 0.1'f32, -6), 0.010'f32, "text3d = world space")

  # ---- v6: thickness + stipple showcase ----
  dd.setStyle(dd.Style(thickness: 3.0'f32, stipple: dd.ddStippleSolid,
    stipplePx: 16'u8, stippleSpeed: 0.0'f32))
  dd.color(dd.rgba(255'u8, 100'u8, 100'u8, 255'u8))
  dd.box(dd.dd3(6, 1, -8), dd.dd3(1, 1, 1))
  dd.color(dd.ddWhite)
  dd.label(dd.dd3(6, 2.5'f32, -8), "thick")

  dd.setStyle(dd.Style(thickness: 1.0'f32, stipple: dd.ddStippleDash,
    stipplePx: 16'u8, stippleSpeed: 0.0'f32))
  dd.color(dd.rgba(100'u8, 200'u8, 255'u8, 255'u8))
  dd.box(dd.dd3(9, 1, -8), dd.dd3(1, 1, 1))
  dd.color(dd.ddWhite)
  dd.label(dd.dd3(9, 2.5'f32, -8), "dash")

  dd.setStyle(dd.Style(thickness: 1.0'f32, stipple: dd.ddStippleDot,
    stipplePx: 12'u8, stippleSpeed: 0.0'f32))
  dd.color(dd.rgba(100'u8, 255'u8, 150'u8, 255'u8))
  dd.sphere(dd.dd3(12, 1, -8), 1.0'f32)
  dd.color(dd.ddWhite)
  dd.label(dd.dd3(12, 2.5'f32, -8), "dot")

  # Animated: marching ants — speed=8 means one full rotation/sec
  dd.setStyle(dd.Style(thickness: 2.0'f32, stipple: dd.ddStippleDash,
    stipplePx: 16'u8, stippleSpeed: 8.0'f32))
  dd.color(dd.ddYellow)
  dd.box(dd.dd3(15, 1, -8), dd.dd3(1, 1, 1))
  dd.color(dd.ddWhite)
  dd.label(dd.dd3(15, 2.5'f32, -8), "marching")

  # Animated thick dash-dot
  dd.setStyle(dd.Style(thickness: 4.0'f32, stipple: dd.ddStippleDashDot,
    stipplePx: 20'u8, stippleSpeed: 4.0'f32))
  dd.color(dd.ddMagenta)
  dd.circle(dd.dd3(18, 1, -8), dd.dd3(0, 1, 0), 1.0'f32, 32)
  dd.color(dd.ddWhite)
  dd.label(dd.dd3(18, 2.5'f32, -8), "anim+thick")

  # Reverse direction
  dd.setStyle(dd.Style(thickness: 1.0'f32, stipple: dd.ddStippleDash,
    stipplePx: 16'u8, stippleSpeed: -6.0'f32))
  dd.color(dd.ddCyan)
  dd.circle(dd.dd3(21, 1, -8), dd.dd3(0, 1, 0), 1.0'f32, 32)
  dd.color(dd.ddWhite)
  dd.label(dd.dd3(21, 2.5'f32, -8), "reverse")

  dd.resetStyle()
  # Run update BEFORE draw so hot_axis is set for the draw call
  if gizmoMode == 0:
    dd.gizmoUpdateTranslate(gw, inp, delta)
    dd.gizmoTranslate(gw)
  elif gizmoMode == 1:
    dd.gizmoUpdateRotate(gw, inp, delta)
    dd.gizmoRotate(gw)
  else:
    dd.gizmoUpdateScale(gw, inp, delta)
    dd.gizmoScale(gw)

  # ---- Static visual-only gizmo on the rotating OBB ----
  let a2 = t * 0.5'f32
  let go = dd.GizmoDesc(
    origin: dd.dd3(-2, 1, 3),
    axisX: dd.dd3(SDL_cosf(a2), 0, SDL_sinf(a2)),
    axisY: dd.dd3(0, 1, 0),
    axisZ: dd.dd3(-SDL_sinf(a2), 0, SDL_cosf(a2)),
    screenSize: 80.0'f32,
    scale: 0.0'f32,
    scaleX: 0.0'f32,
    scaleY: 0.0'f32,
    scaleZ: 0.0'f32,
    hotAxis: dd.ddGizmoAxisNone)
  if gizmoMode == 0:
    dd.gizmoTranslate(go)
  elif gizmoMode == 1:
    dd.gizmoRotate(go)
  else:
    dd.gizmoScale(go)

# -------------------------------------------------------------------------
# Main

var ctx: nil ptr dd.Context = nil
var orbit = OrbitalCamera(yaw: 35.0'f32, pitch: 25.0'f32,
  distance: 18.0'f32, target: dd.dd3(0, 0, 0))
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
var gw = dd.GizmoDesc(
  origin: dd.dd3(-6, 0, -5),
  axisX: dd.dd3(1, 0, 0),
  axisY: dd.dd3(0, 1, 0),
  axisZ: dd.dd3(0, 0, 1),
  screenSize: 110.0'f32,
  scale: 1.0'f32,
  scaleX: 1.0'f32,
  scaleY: 1.0'f32,
  scaleZ: 1.0'f32,
  hotAxis: dd.ddGizmoAxisNone)
var gwAngle = 0.0'f32 # accumulated rotation angle (radians)
var gwScale = 1.0'f32 # accumulated scale factor
var physVisible = true
const modeNames = ["TRANSLATE", "ROTATE", "SCALE"]

proc demo(ev: Event) =
  # KIT bug: W and H are non-static locals in main(), so a window resize is
  # forgotten on the next call; kept as locals to preserve that behaviour.
  var W = 1280
  var H = 720

  if ev.init:
    discard render.open(W, H, 0.85'f32, 0'u64)

    # MISSING BINDING: SDL_SetRenderDrawBlendMode
    # MISSING BINDING: SDL_BLENDMODE_BLEND
    # SDL_SetRenderDrawBlendMode(render.handle(), SDL_BLENDMODE_BLEND)

    ctx = dd.createContext(render.handle())

    # v5: enable depth fade
    let fade = dd.DepthFade(enabled: true, fadeNear: 4.0'f32,
      fadeFar: 60.0'f32, minAlpha: 25'u8)
    dd.setDepthFade(fade)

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
        dd.setGroupVisible(1, physVisible)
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
      dd.setViewport(W, H)
    else:
      discard

  if ev.tick > 0.0'f32:
    let t = float32(SDL_GetTicks() - t0) / 1000.0'f32

    # Update camera
    var cam = dd.Camera()
    orbitalToDd(orbit, cam)
    dd.setCamera(cam)

    # Build input snapshot BEFORE clearing edge flags
    let inp = dd.GizmoInput(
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

    var delta = dd.GizmoDelta(active: false, part: dd.ddGizmoAxisNone,
      translate: dd.dd3(0, 0, 0), rotate: 0.0'f32, scale: 1.0'f32)
    delta.scale = 1.0'f32

    dd.beginFrame(float64(t), W, H)
    drawScene(t, gizmoMode, gw, inp, delta)
    dd.endFrame()

    # Apply orbit only if gizmo didn't claim the drag this tick
    if not dd.gizmoIsDragging():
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
      gw.origin = dd.add3(gw.origin, delta.translate)

      # Rotation: Rodrigues around the dragged axis
      if delta.rotate != 0.0'f32:
        # For VIEW part, rotate around camera-forward
        let k =
          if delta.part == dd.ddGizmoAxisX: gw.axisX
          elif delta.part == dd.ddGizmoAxisY: gw.axisY
          elif delta.part == dd.ddGizmoAxisZ: gw.axisZ
          else: dd.norm3(dd.sub3(gw.origin, cam.position)) # VIEW
        let c = SDL_cosf(delta.rotate)
        let ss = SDL_sinf(delta.rotate)
        gw.axisX = rod(gw.axisX, k, c, ss)
        gw.axisY = rod(gw.axisY, k, c, ss)
        gw.axisZ = rod(gw.axisZ, k, c, ss)
        gwAngle += delta.rotate

      # Scale: apply to the dragged axis only, or all if ALL
      if delta.scale != 1.0'f32:
        if delta.part == dd.ddGizmoAxisAll:
          gwScale *= delta.scale
          if gwScale < 0.05'f32:
            gwScale = 0.05'f32
          if gwScale > 20.0'f32:
            gwScale = 20.0'f32
          gw.scale = gwScale
        elif delta.part == dd.ddGizmoAxisX:
          gw.scaleX *= delta.scale
          if gw.scaleX < 0.05'f32:
            gw.scaleX = 0.05'f32
          if gw.scaleX > 20.0'f32:
            gw.scaleX = 20.0'f32
        elif delta.part == dd.ddGizmoAxisY:
          gw.scaleY *= delta.scale
          if gw.scaleY < 0.05'f32:
            gw.scaleY = 0.05'f32
          if gw.scaleY > 20.0'f32:
            gw.scaleY = 20.0'f32
        elif delta.part == dd.ddGizmoAxisZ:
          gw.scaleZ *= delta.scale
          if gw.scaleZ < 0.05'f32:
            gw.scaleZ = 0.05'f32
          if gw.scaleZ > 20.0'f32:
            gw.scaleZ = 20.0'f32

    # HUD
    let st = dd.getStats()
    var hud = &("dd3d v5 - lines:", st.linesDrawn, "/", st.linesSubmitted,
      " timed:", st.timedLinesActive, " labels:", st.labelsDrawn,
      " - SPC=[", modeNames[gizmoMode],
      "]  P=physics-group  LMB=drag/orbit  Scroll=zoom  R=reset")
    discard SDL_SetWindowTitle(window.handle(), toCString(hud))

    discard SDL_RenderPresent(render.handle())
    SDL_Delay(8'u32) # ~120 fps cap

  if ev.quit:
    dd.destroyContext(ctx)

app.main(demo, "11_dd.c")
syncio.quit app.run()
