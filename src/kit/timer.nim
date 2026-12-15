## KIT's SDL timer service. Callbacks run on SDL's timer thread.

import std/times
import kit/ffi/sdl_runtime
import kit/private/sdlcheck

proc timerCallbackOnce(userdata: pointer; timerID: SDL_TimerID;
    interval: uint64): uint64 {.cdecl.} =
  discard timerID
  discard interval
  let fn = cast[proc () {.nimcall.}](userdata)
  fn()
  result = 0

proc timerCallbackEvery(userdata: pointer; timerID: SDL_TimerID;
    interval: uint64): uint64 {.cdecl.} =
  discard timerID
  let fn = cast[proc () {.nimcall.}](userdata)
  fn()
  result = interval

proc timerOnce*(duration: Duration; fn: proc () {.nimcall.}) =
  let ns = uint64(inNanoseconds(duration))
  let id = SDL_AddTimerNS(ns, timerCallbackOnce, cast[pointer](fn))
  sdlCheck(id != 0, "id")

proc timerEvery*(duration: Duration; fn: proc () {.nimcall.}) =
  let ns = uint64(inNanoseconds(duration))
  let id = SDL_AddTimerNS(ns, timerCallbackEvery, cast[pointer](fn))
  sdlCheck(id != 0, "id")
