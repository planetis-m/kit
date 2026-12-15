## Keyboard service: per-frame virtual-key state from KIT's `kit.input.h`.

import kit/input
import kit/private/inputstate

proc get*(k: Key): bool =
  result = stateRead(keyboardState(k)[]) != 0

proc up*(k: Key): bool =
  result = stateUp(keyboardState(k)[])

proc down*(k: Key): bool =
  result = stateDown(keyboardState(k)[])

proc idle*(k: Key): bool =
  result = stateIdle(keyboardState(k)[])

proc held*(k: Key): bool =
  result = stateHeld(keyboardState(k)[])

proc tapped*(k: Key): bool =
  result = stateTapped(keyboardState(k)[])

proc repeat*(k: Key; delayFrames: int): bool =
  result = stateRepeat(keyboardState(k)[], delayFrames)

proc any*(): bool =
  result = keyboardAny()
