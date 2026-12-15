## Touch service from KIT's `kit.input.h`: finger slots, frame deltas, swipes,
## pinch and rotation deltas.

import kit/private/inputstate

proc count*(): int =
  result = fingerCount()

proc x*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil:
    result = f[].x
  else:
    result = 0

proc y*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil:
    result = f[].y
  else:
    result = 0

proc pressure*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil:
    result = f[].pressure
  else:
    result = 0

# KIT keeps px/py until the next motion event, so the delta persists across
# frames instead of being a per-frame delta.
proc deltaX*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil:
    result = f[].x - f[].px
  else:
    result = 0

proc deltaY*(id: int): float32 =
  let f = fingerAt(id)
  if f != nil:
    result = f[].y - f[].py
  else:
    result = 0

proc down*(id: int): bool =
  let f = fingerAt(id)
  if f != nil and f[].active and not f[].wasActive:
    result = true
  else:
    result = false

proc up*(id: int): bool =
  let f = fingerAt(id)
  if f != nil and not f[].active and f[].wasActive:
    result = true
  else:
    result = false

proc held*(id: int): bool =
  let f = fingerAt(id)
  if f != nil and f[].active and f[].wasActive:
    result = true
  else:
    result = false

proc tapped*(id: int): bool =
  let f = fingerAt(id)
  if f != nil and not f[].active and f[].wasActive and
      f[].upFrame == inputFrameNumber() and f[].downFrame >= 0:
    result = true
  else:
    result = false

proc any*(): bool =
  result = fingerCount() > 0

proc swipeX*(id: int): float32 =
  result = deltaX(id)

proc swipeY*(id: int): float32 =
  result = deltaY(id)

proc pinch*(): float32 =
  result = touchPinchDelta()

proc rotate*(): float32 =
  result = touchRotateDelta()
