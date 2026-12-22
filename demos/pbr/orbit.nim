## An orbit camera: drag to turn, scroll to zoom, WASD to pan.

import std/math
import kit/[ddcore, input]

type
  Orbit* = object
    target*: Vec3
    yaw*, pitch*: float32  ## radians
    radius*: float32 = 5

proc orbitFrom*(eye, target: Vec3): Orbit =
  ## The orbit around `target` that starts at `eye`.
  let d = eye - target
  result = Orbit(target: target, yaw: arctan2(d.x, d.z),
    pitch: arctan2(d.y, sqrt(d.x * d.x + d.z * d.z)), radius: length(d))

proc update*(orbit: var Orbit; dt: float32) =
  ## Applies this frame's mouse and keyboard input.
  const
    TurnSpeed: float32 = 0.005  # radians per pixel
    ZoomSpeed: float32 = 0.3
    MaxPitch = float32(0.49 * PI)
  if mouseHeld(Left) and not mouseDown(Left):
    let drag = mouseDelta() * TurnSpeed
    orbit.yaw -= drag.x
    orbit.pitch = clamp(orbit.pitch + drag.y, -MaxPitch, MaxPitch)
  orbit.radius = max(orbit.radius - mouseWheel() * ZoomSpeed, 0.5)

  let forward = vec3(-sin(orbit.yaw), 0, -cos(orbit.yaw))
  let right = vec3(cos(orbit.yaw), 0, -sin(orbit.yaw))
  let step = orbit.radius * 0.5 * dt
  if keyHeld(W): orbit.target += forward * step
  if keyHeld(S): orbit.target -= forward * step
  if keyHeld(D): orbit.target += right * step
  if keyHeld(A): orbit.target -= right * step

proc eye*(orbit: Orbit): Vec3 =
  result = orbit.target + vec3(cos(orbit.pitch) * sin(orbit.yaw),
    sin(orbit.pitch), cos(orbit.pitch) * cos(orbit.yaw)) * orbit.radius

proc projection(fovY, aspect, near, far: float32): Mat4 =
  ## Like `perspective`, which `dd` uses, but with depth from 0 to 1, as SDL's
  ## GPU API expects.
  let f = 1 / tan(degToRad(fovY) * 0.5)
  result = Mat4(m: [[f / aspect, 0, 0, 0], [0'f32, f, 0, 0],
    [0'f32, 0, far / (near - far), -1],
    [0'f32, 0, near * far / (near - far), 0]])

proc viewProj*(orbit: Orbit; aspect: float32): Mat4 =
  result = projection(60, aspect, 0.1, 1000) *
    lookAt(orbit.eye, orbit.target, vec3(0, 1, 0))
