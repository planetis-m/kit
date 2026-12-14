## KIT's byte-order queries and swaps.

import kit/ffi/sdl_runtime

proc big*(): bool =
  result = SDL_BYTEORDER_BIG

proc little*(): bool =
  result = not SDL_BYTEORDER_BIG

proc swapf*(x: float32): float32 =
  result = SDL_SwapFloat(x)

proc swap16*(x: uint16): uint16 =
  result = SDL_Swap16(x)

proc swap32*(x: uint32): uint32 =
  result = SDL_Swap32(x)

proc swap64*(x: uint64): uint64 =
  result = SDL_Swap64(x)
