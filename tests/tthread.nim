import std/[assertions, syncio, atomics]
import kit/[thread, timer, sleep]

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

var onceCount = 0'i32
var everyCount = 0'i32

proc onOnce() {.nimcall.} =
  atomicInc(onceCount)

proc onEvery() {.nimcall.} =
  atomicInc(everyCount)

# threads
assert thread.cores() > 0
assert thread.primary()
assert thread.self() != 0'u64
thread.yieldCpu()

let tid = thread.create("worker-name", workerFn, addr workerArg)
assert tid != 0'u64
assert thread.name(tid) == "worker-name"
assert thread.join(tid) == 7
assert workerSaw == 41

let tid2 = thread.create("second", workerFive, addr workerArg)
assert tid2 != 0'u64
assert thread.name(tid2) == "second"
assert thread.join(tid2) == 5
assert thread.name(0'u64) == ""

# timer.once
timer.once(0.005'f64, onOnce)
var waited = 0
while atomicLoad(onceCount) == 0 and waited < 3000:
  sleep.ms(1.0'f64)
  inc waited
assert atomicLoad(onceCount) == 1
sleep.ms(20.0'f64)
assert atomicLoad(onceCount) == 1

# timer.every
timer.every(0.003'f64, onEvery)
var waitedEvery = 0
while atomicLoad(everyCount) < 3 and waitedEvery < 3000:
  sleep.ms(1.0'f64)
  inc waitedEvery
assert atomicLoad(everyCount) >= 3

echo "ok"
