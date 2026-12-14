## Gesture service from KIT's `kit.input.h`: dollar-gesture templates through
## the vendored SDL gesture library plus directional swipes and tap counts.

import kit/input
import kit/ffi/[sdl_core, sdl_gesture]

proc record*(name: string): bool =
  # KIT bug: Gesture_RecordGesture's result is ignored, so record always
  # reports success.
  discard Gesture_RecordGesture(high(SDL_TouchID))
  beginDollarRecord(name)
  result = true

proc save*(file: string): bool =
  var fileName = file
  var mode = "wb"
  let rw = SDL_IOFromFile(fileName.toCString, mode.toCString)
  if rw == nil:
    result = false
  else:
    let ok = Gesture_SaveAllDollarTemplates(rw)
    discard SDL_CloseIO(rw)
    result = ok != 0

proc load*(file: string): bool =
  var fileName = file
  var mode = "rb"
  let rw = SDL_IOFromFile(fileName.toCString, mode.toCString)
  if rw == nil:
    result = false
  else:
    # KIT bug: the vendored group's Gesture_LoadDollarTemplates takes the
    # unsigned SDL3 SDL_TouchID, so KIT's -1 ("all touches") is a concrete
    # max-id touch; pass high(SDL_TouchID) to keep KIT's call value exactly.
    let ok = Gesture_LoadDollarTemplates(high(SDL_TouchID), rw)
    discard SDL_CloseIO(rw)
    result = ok != 0

proc recognized*(name: string): float32 =
  result = takeDollarScore(name)

proc swipeUp*(): float32 =
  let g = inputGestureState()
  let v = g[].swipeUp
  g[].swipeUp = false
  if v:
    result = 1.0'f32
  else:
    result = 0.0'f32

proc swipeDown*(): float32 =
  let g = inputGestureState()
  let v = g[].swipeDown
  g[].swipeDown = false
  if v:
    result = 1.0'f32
  else:
    result = 0.0'f32

proc swipeLeft*(): float32 =
  let g = inputGestureState()
  let v = g[].swipeLeft
  g[].swipeLeft = false
  if v:
    result = 1.0'f32
  else:
    result = 0.0'f32

proc swipeRight*(): float32 =
  let g = inputGestureState()
  let v = g[].swipeRight
  g[].swipeRight = false
  if v:
    result = 1.0'f32
  else:
    result = 0.0'f32

proc tap*(fingers: int): float32 =
  let g = inputGestureState()
  if (fingers == 1 and g[].tap1) or (fingers == 2 and g[].tap2):
    result = 1.0'f32
  else:
    result = 0.0'f32

proc doubleTap*(fingers: int): float32 =
  let g = inputGestureState()
  if (fingers == 1 and g[].dtap1) or (fingers == 2 and g[].dtap2):
    result = 1.0'f32
  else:
    result = 0.0'f32
