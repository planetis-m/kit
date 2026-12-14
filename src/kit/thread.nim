## KIT's thread service on SDL threads.

import kit/ffi/sdl_core
import kit/ffi/sdl_runtime
import kit/dialog

type
  ThreadFn* = proc (userdata: pointer): cint {.cdecl.}

proc cores*(): int =
  result = int(SDL_GetNumLogicalCPUCores())

proc yieldCpu*() =
  SDL_CPUPauseInstruction()

proc primary*(): bool =
  result = SDL_IsMainThread()

proc self*(): uint64 =
  result = uint64(SDL_GetCurrentThreadID())

proc create*(name: string; fn: ThreadFn; userdata: pointer): uint64 =
  var nameBuf = name
  let nameC = toCString(nameBuf)
  let th = SDL_CreateThread(fn, nameC, userdata)
  sdlCheck(th != nil, "th")
  result = if th == nil: 0'u64 else: cast[uint64](th)

proc name*(tid: uint64): string =
  let th = cast[nil ptr SDL_Thread](tid)
  let p = SDL_GetThreadName(th)
  result = if p == nil: "" else: $p

proc join*(tid: uint64): int =
  var rc = 0'i32
  let th = cast[nil ptr SDL_Thread](tid)
  SDL_WaitThread(th, addr rc)
  result = int(rc)
