## KIT's byte-order queries and swaps.

import std/bitops

proc big*(): bool =
  when defined(bigEndian):
    result = true
  else:
    result = false

proc little*(): bool =
  result = not big()

proc swapBytes*(x: float32): float32 =
  result = cast[float32](byteSwap(cast[uint32](x)))

proc swapBytes*(x: uint16): uint16 =
  result = byteSwap(x)

proc swapBytes*(x: uint32): uint32 =
  result = byteSwap(x)

proc swapBytes*(x: uint64): uint64 =
  result = byteSwap(x)
