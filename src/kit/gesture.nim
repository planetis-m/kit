## Gesture service from KIT's `kit.input.h`: dollar-gesture templates through
## the vendored SDL gesture library plus directional swipes and tap counts.

import kit/input
import kit/ffi/[sdl_core, sdl_gesture, sdl_input]

proc record*(name: string): bool =
  # KIT ignores Gesture_RecordGesture's result and always reports success.
  if Gesture_RecordGesture(high(SDL_TouchID)) != 0:
    beginDollarRecord(name)
    result = true
  else:
    result = false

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
  # KIT's -1 for all touches becomes high(SDL_TouchID) with the unsigned
  # SDL3 touch id, so the vendored loader never finds a touch.
  var ids = gestureTouches()
  var count = cint(0)
  let devices = SDL_GetTouchDevices(addr count)
  if devices != nil:
    let arr = cast[ptr UncheckedArray[SDL_TouchID]](devices)
    var i = 0
    while i < int(count):
      var seen = false
      for existing in ids:
        if existing == arr[i]:
          seen = true
      if not seen:
        ids.add arr[i]
      inc i
    SDL_free(cast[nil pointer](devices))
  var loaded = 0
  for id in ids:
    let rw = SDL_IOFromFile(fileName.toCString, mode.toCString)
    if rw != nil:
      let n = Gesture_LoadDollarTemplates(id, rw)
      discard SDL_CloseIO(rw)
      if n > 0:
        loaded += int(n)
  result = loaded > 0

proc recognized*(name: string): float32 =
  result = takeDollarScore(name)

proc swipeUp*(): float32 =
  let g = inputGestureState()
  let v = g[].swipeUp
  g[].swipeUp = false
  if v:
    result = 1
  else:
    result = 0

proc swipeDown*(): float32 =
  let g = inputGestureState()
  let v = g[].swipeDown
  g[].swipeDown = false
  if v:
    result = 1
  else:
    result = 0

proc swipeLeft*(): float32 =
  let g = inputGestureState()
  let v = g[].swipeLeft
  g[].swipeLeft = false
  if v:
    result = 1
  else:
    result = 0

proc swipeRight*(): float32 =
  let g = inputGestureState()
  let v = g[].swipeRight
  g[].swipeRight = false
  if v:
    result = 1
  else:
    result = 0

proc tap*(fingers: int): float32 =
  let g = inputGestureState()
  if (fingers == 1 and g[].tap1) or (fingers == 2 and g[].tap2):
    result = 1
  else:
    result = 0

proc doubleTap*(fingers: int): float32 =
  let g = inputGestureState()
  if (fingers == 1 and g[].dtap1) or (fingers == 2 and g[].dtap2):
    result = 1
  else:
    result = 0
