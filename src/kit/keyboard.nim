## Keyboard service: per-frame virtual-key state from KIT's `kit.input.h`.

import kit/input
import kit/private/inputstate

proc get*(k: Key): float32 =
  result = stateRead(keyboardState(k)[])

proc up*(k: Key): float32 =
  result = stateUp(keyboardState(k)[])

proc down*(k: Key): float32 =
  result = stateDown(keyboardState(k)[])

proc idle*(k: Key): float32 =
  result = stateIdle(keyboardState(k)[])

proc held*(k: Key): float32 =
  result = stateHeld(keyboardState(k)[])

proc tapped*(k: Key): float32 =
  result = stateTapped(keyboardState(k)[])

proc repeat*(k: Key; delayFrames: int): float32 =
  result = stateRepeat(keyboardState(k)[], delayFrames)

proc any*(): float32 =
  result = keyboardAny()
