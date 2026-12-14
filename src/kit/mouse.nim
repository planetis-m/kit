## Mouse service: per-frame button/axis/wheel state from KIT's `kit.input.h`.
## `mouse.cursor` is not implemented yet because it needs the window handle
## from the graphics agent's `window.handle()`.

import kit/input

proc get*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateRead(s[])
  else:
    result = 0.0'f32

proc delta*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateDelta(s[])
  else:
    result = 0.0'f32

proc up*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateUp(s[])
  else:
    result = 0.0'f32

proc down*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateDown(s[])
  else:
    result = 0.0'f32

proc idle*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateIdle(s[])
  else:
    result = 1.0'f32

proc held*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateHeld(s[])
  else:
    result = 0.0'f32

proc tapped*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateTapped(s[])
  else:
    result = 0.0'f32

proc repeat*(vk: string; delayFrames: int): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateRepeat(s[], delayFrames)
  else:
    result = 0.0'f32

proc any*(): float32 =
  let states = mouseStates()
  result = 0.0'f32
  for i in 0 ..< 5:
    if states[i].now != 0.0'f32:
      result = 1.0'f32
      break
