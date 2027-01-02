## An orbit camera: drag to turn, scroll to zoom, WASD to pan.

import std/math
import kit/[geometry, input]

type
  Orbit* = object
    target*: Vec3
    yaw*, pitch*: float32  ## radians
    radius*: float32 = 5

proc orbitAround*(low, high: Vec3): Orbit =
  ## The orbit that shows the whole box between two corners from the front.
  const Margin: float32 = 1.1
  # Half of `viewProj`'s 60 degrees sees a sphere from twice its radius.
  result = Orbit(target: (low + high) * 0.5, pitch: 0.1,
    radius: length(high - low) * Margin)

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

proc viewProj*(orbit: Orbit; aspect: float32): Mat4 =
  # The planes move with the eye, so that a large model isn't cut off.
  result = gpuPerspective(60, aspect, orbit.radius * 0.02,
    orbit.radius * 2 + 1000) *
    lookAt(orbit.eye, orbit.target, vec3(0, 1, 0))
