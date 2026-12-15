## Gamepad service: per-frame button/axis state from KIT's `kit.input.h`.

import kit/input
import kit/private/inputstate

proc connected*(gid: int): float32 =
  if gamepadIsConnected(gid):
    result = 1
  else:
    result = 0

proc get*(gid: int; b: GamepadInput): float32 =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateRead(s[])
  else:
    result = 0

proc delta*(gid: int; b: GamepadInput): float32 =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateDelta(s[])
  else:
    result = 0

proc up*(gid: int; b: GamepadInput): float32 =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateUp(s[])
  else:
    result = 0

proc down*(gid: int; b: GamepadInput): float32 =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateDown(s[])
  else:
    result = 0

proc idle*(gid: int; b: GamepadInput): float32 =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateIdle(s[])
  else:
    result = 1

proc held*(gid: int; b: GamepadInput): float32 =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateHeld(s[])
  else:
    result = 0

proc tapped*(gid: int; b: GamepadInput): float32 =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateTapped(s[])
  else:
    result = 0

proc repeat*(gid: int; b: GamepadInput; delayFrames: int): float32 =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateRepeat(s[], delayFrames)
  else:
    result = 0

proc any*(gid: int): float32 =
  result = gamepadAny(gid)
