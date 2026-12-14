## Keyboard service: per-frame virtual-key state from KIT's `kit.input.h`.

import kit/input

proc get*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateRead(s[])
  else:
    result = 0.0'f32

proc up*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateUp(s[])
  else:
    result = 0.0'f32

proc down*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateDown(s[])
  else:
    result = 0.0'f32

proc idle*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateIdle(s[])
  else:
    result = 1.0'f32

proc held*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateHeld(s[])
  else:
    result = 0.0'f32

proc tapped*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateTapped(s[])
  else:
    result = 0.0'f32

proc repeat*(vk: string; delayFrames: int): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateRepeat(s[], delayFrames)
  else:
    result = 0.0'f32

proc any*(): float32 =
  let states = keyboardStates()
  result = 0.0'f32
  for i in 0 ..< InputMaxKeys:
    if states[i].now != 0.0'f32:
      result = 1.0'f32
      break
