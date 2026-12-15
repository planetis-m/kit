import std/[assertions, syncio, atomics, cpuinfo, times]
import kit/[thread, timer, clock]

{.feature: "assumeSync".}

var workerArg = 41
var workerSaw = 0

proc workerFn(ud: pointer): cint {.cdecl.} =
  let p = cast[ptr int](ud)
  workerSaw = p[]
  result = 7

proc workerFive(ud: pointer): cint {.cdecl.} =
  discard ud
  result = 5

var onceCount: int32 = 0
var everyCount: int32 = 0

proc onOnce() {.nimcall.} =
  atomicInc(onceCount)

proc onEvery() {.nimcall.} =
  atomicInc(everyCount)

# threads
assert countProcessors() > 0
assert thread.primary()
assert thread.self() != 0
thread.yieldCpu()

let tid = thread.create("worker-name", workerFn, addr workerArg)
assert tid != 0
assert thread.name(tid) == "worker-name"
assert thread.join(tid) == 7
assert workerSaw == 41

let tid2 = thread.create("second", workerFive, addr workerArg)
assert tid2 != 0
assert thread.name(tid2) == "second"
assert thread.join(tid2) == 5
assert thread.name(0) == ""

# timer.once
timer.once(0.005, onOnce)
var waited = 0
while atomicLoad(onceCount) == 0 and waited < 3000:
  clock.sleep(initDuration(milliseconds = 1))
  inc waited
assert atomicLoad(onceCount) == 1
clock.sleep(initDuration(milliseconds = 20))
assert atomicLoad(onceCount) == 1

# timer.every
timer.every(0.003, onEvery)
var waitedEvery = 0
while atomicLoad(everyCount) < 3 and waitedEvery < 3000:
  clock.sleep(initDuration(milliseconds = 1))
  inc waitedEvery
assert atomicLoad(everyCount) >= 3

echo "ok"
