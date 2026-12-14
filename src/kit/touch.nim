## Touch service from KIT's `kit.input.h`: finger slots, frame deltas, swipes,
## pinch and rotation deltas.

import kit/input

proc count*(): int =
  result = fingerCount()

proc x*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil:
    result = f[].x
  else:
    result = 0.0'f32

proc y*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil:
    result = f[].y
  else:
    result = 0.0'f32

proc pressure*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil:
    result = f[].pressure
  else:
    result = 0.0'f32

# KIT bug: touch delta/swipe is x-px and persists across frames until the next
# motion event; nextFrame does not reset px/py, so it is not a per-frame delta.
proc deltaX*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil:
    result = f[].x - f[].px
  else:
    result = 0.0'f32

proc deltaY*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil:
    result = f[].y - f[].py
  else:
    result = 0.0'f32

proc down*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil and f[].active and not f[].wasActive:
    result = 1.0'f32
  else:
    result = 0.0'f32

proc up*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil and not f[].active and f[].wasActive:
    result = 1.0'f32
  else:
    result = 0.0'f32

proc held*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil and f[].active and f[].wasActive:
    result = 1.0'f32
  else:
    result = 0.0'f32

proc tapped*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil and not f[].active and f[].wasActive and
      f[].upFrame == inputFrameNumber() and f[].downFrame >= 0:
    result = 1.0'f32
  else:
    result = 0.0'f32

proc any*(): float32 =
  if fingerCount() > 0:
    result = 1.0'f32
  else:
    result = 0.0'f32

proc swipeX*(id: int): float32 =
  result = deltaX(id)

proc swipeY*(id: int): float32 =
  result = deltaY(id)

proc pinch*(): float32 =
  result = touchPinchDelta()

proc rotate*(): float32 =
  result = touchRotateDelta()
