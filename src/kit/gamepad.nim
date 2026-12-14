## Gamepad service: per-frame button/axis state from KIT's `kit.input.h`.

import kit/input

proc connected*(gid: int): float32 =
  if gamepadIsConnected(gid):
    result = 1.0'f32
  else:
    result = 0.0'f32

proc get*(gid: int; vk: string): float32 =
  let s = gamepadState(gid, vk)
  if s != nil:
    result = stateRead(s[])
  else:
    result = 0.0'f32

proc delta*(gid: int; vk: string): float32 =
  let s = gamepadState(gid, vk)
  if s != nil:
    result = stateDelta(s[])
  else:
    result = 0.0'f32

proc up*(gid: int; vk: string): float32 =
  let s = gamepadState(gid, vk)
  if s != nil:
    result = stateUp(s[])
  else:
    result = 0.0'f32

proc down*(gid: int; vk: string): float32 =
  let s = gamepadState(gid, vk)
  if s != nil:
    result = stateDown(s[])
  else:
    result = 0.0'f32

proc idle*(gid: int; vk: string): float32 =
  let s = gamepadState(gid, vk)
  if s != nil:
    result = stateIdle(s[])
  else:
    result = 1.0'f32

proc held*(gid: int; vk: string): float32 =
  let s = gamepadState(gid, vk)
  if s != nil:
    result = stateHeld(s[])
  else:
    result = 0.0'f32

proc tapped*(gid: int; vk: string): float32 =
  let s = gamepadState(gid, vk)
  if s != nil:
    result = stateTapped(s[])
  else:
    result = 0.0'f32

proc repeat*(gid: int; vk: string; delayFrames: int): float32 =
  let s = gamepadState(gid, vk)
  if s != nil:
    result = stateRepeat(s[], delayFrames)
  else:
    result = 0.0'f32

proc any*(gid: int): float32 =
  result = 0.0'f32
  if gid >= 0 and gid < InputMaxGamepads:
    let states = gamepadStates(gid)
    for i in 0 ..< InputMaxGp:
      if states[i].now != 0.0'f32:
        result = 1.0'f32
        break
