import std/[assertions, syncio, atomics, cpuinfo, times]
import kit/[thread, timer, clock]

{.feature: "assumeSync".}

type
  Job = object
    input, output: int

proc worker(arg: pointer) {.nimcall.} =
  let job = cast[ptr Job](arg)
  job.output = job.input + 1

var onceCount: int32 = 0
var everyCount: int32 = 0

proc onOnce() {.nimcall.} =
  atomicInc(onceCount)

proc onEvery() {.nimcall.} =
  atomicInc(everyCount)

# threads
assert countProcessors() > 0
assert thread.primary()
assert getThreadId() != 0

var jobs = [Job(input: 41), Job(input: 4)]
var threads: array[2, RawThread]
try:
  for i in 0 ..< threads.len:
    create(threads[i], worker, addr jobs[i])
except:
  assert false, "thread creation failed"
for i in 0 ..< threads.len:
  join(threads[i])
assert jobs[0].output == 42
assert jobs[1].output == 5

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
