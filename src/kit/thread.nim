## KIT's thread service on the stdlib: threads are std/rawthreads'
## `RawThread`, re-exported with `create`, `join` and `getThreadId`.
##
## KIT's thread names and integer exit codes are not ported (rawthreads has
## neither): a thread hands results back through its `arg` pointer. The
## `RawThread` must stay in place until `join`, since the thread holds its
## address.

import std/rawthreads
import kit/ffi/sdl_runtime

export RawThread, create, join, getThreadId

proc threadPrimary*(): bool =
  ## Whether this is the thread SDL was initialized on.
  result = SDL_IsMainThread()
