## Gamepad service: per-frame button/axis state from KIT's `kit.input.h`.

import kit/input
import kit/private/inputstate

proc connected*(gid: int): bool =
  result = gamepadIsConnected(gid)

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

proc up*(gid: int; b: GamepadInput): bool =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateUp(s[])
  else:
    result = false

proc down*(gid: int; b: GamepadInput): bool =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateDown(s[])
  else:
    result = false

proc idle*(gid: int; b: GamepadInput): bool =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateIdle(s[])
  else:
    result = true

proc held*(gid: int; b: GamepadInput): bool =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateHeld(s[])
  else:
    result = false

proc tapped*(gid: int; b: GamepadInput): bool =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateTapped(s[])
  else:
    result = false

proc repeat*(gid: int; b: GamepadInput; delayFrames: int): bool =
  let s = gamepadState(gid, b)
  if s != nil:
    result = stateRepeat(s[], delayFrames)
  else:
    result = false

proc any*(gid: int): bool =
  result = gamepadAny(gid)
