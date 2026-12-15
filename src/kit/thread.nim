## KIT's thread service: spin hint on the stdlib, thread
## creation/join/identity/names on SDL.
##
## std/rawthreads has no thread names and its thread function returns void, so
## join cannot return KIT's integer exit code; the thread calls stay on SDL.

import std/atomics
import kit/ffi/sdl_runtime
import kit/private/sdlcheck

type
  ThreadFn* = proc (userdata: pointer): cint {.cdecl.}

proc yieldCpu*() =
  cpuRelax()

proc primary*(): bool =
  result = SDL_IsMainThread()

proc self*(): uint64 =
  result = uint64(SDL_GetCurrentThreadID())

proc create*(name: string; fn: ThreadFn; userdata: pointer): uint64 =
  var name = name
  let th = SDL_CreateThread(fn, toCString(name), userdata)
  sdlCheck(th != nil, "th")
  result = if th == nil: 0 else: cast[uint64](th)

proc name*(tid: uint64): string =
  let th = cast[nil ptr SDL_Thread](tid)
  result = $SDL_GetThreadName(th)

proc join*(tid: uint64): int =
  var rc: cint = 0
  let th = cast[nil ptr SDL_Thread](tid)
  SDL_WaitThread(th, addr rc)
  result = int(rc)
