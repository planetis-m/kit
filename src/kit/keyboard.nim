## Keyboard service: per-frame virtual-key state from KIT's `kit.input.h`.

import kit/input

proc get*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateRead(s[])
  else:
    result = 0

proc up*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateUp(s[])
  else:
    result = 0

proc down*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateDown(s[])
  else:
    result = 0

proc idle*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateIdle(s[])
  else:
    result = 1

proc held*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateHeld(s[])
  else:
    result = 0

proc tapped*(vk: string): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateTapped(s[])
  else:
    result = 0

proc repeat*(vk: string; delayFrames: int): float32 =
  let s = keyboardState(vk)
  if s != nil:
    result = stateRepeat(s[], delayFrames)
  else:
    result = 0

proc any*(): float32 =
  result = keyboardAny()
