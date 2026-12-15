## KIT's thread service: CPU info and spin hint on the stdlib, thread
## creation/join/identity/names on SDL.
##
## std/rawthreads has no thread names and its thread function returns void, so
## join cannot return KIT's integer exit code; the thread calls stay on SDL.

import std/[atomics, cpuinfo]
import kit/ffi/sdl_runtime
import kit/dialog

type
  ThreadFn* = proc (userdata: pointer): cint {.cdecl.}

proc cores*(): int =
  result = countProcessors()

proc yieldCpu*() =
  cpuRelax()

proc primary*(): bool =
  result = SDL_IsMainThread()

proc self*(): uint64 =
  result = uint64(SDL_GetCurrentThreadID())

proc create*(name: string; fn: ThreadFn; userdata: pointer): uint64 =
  var nameBuf = name
  let nameC = toCString(nameBuf)
  let th = SDL_CreateThread(fn, nameC, userdata)
  sdlCheck(th != nil, "th")
  result = if th == nil: 0 else: cast[uint64](th)

proc name*(tid: uint64): string =
  let th = cast[nil ptr SDL_Thread](tid)
  let p = SDL_GetThreadName(th)
  result = if p == nil: "" else: $p

proc join*(tid: uint64): int =
  var rc: cint = 0
  let th = cast[nil ptr SDL_Thread](tid)
  SDL_WaitThread(th, addr rc)
  result = int(rc)
