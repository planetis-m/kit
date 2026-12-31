import std/[assertions, atomics, cpuinfo, syncio, times]
from std/os import sleep
import kit/[thread, timer, types]
import kit/ffi/sdl_runtime

{.feature: "assumeSync".}

type
  Job = object
    input, output: int

proc worker(arg: pointer) {.nimcall.} =
  let job = cast[ptr Job](arg)
  job.output = job.input + 1

var onceCount: int32 = 0
var everyCount: int32 = 0

proc sdlWorker(data: pointer): cint {.cdecl.} =
  result = cint(cast[ptr Job](data).input)

proc onOnce() {.nimcall.} =
  atomicInc(onceCount)

proc onEvery() {.nimcall.} =
  atomicInc(everyCount)

# threads
assert countProcessors() > 0
assert threadPrimary()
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

# SDL's own threads
var sdlJob = Job(input: 7)
var sdlStatus: cint = 0
let sdlThread = SDL_CreateThread(sdlWorker, "worker", addr sdlJob)
assert sdlThread != nil
SDL_WaitThread(sdlThread, addr sdlStatus)
assert sdlStatus == 7

# timer.once
timerOnce(milliseconds(5), onOnce)
var waited = 0
while atomicLoad(onceCount) == 0 and waited < 3000:
  sleep(1)
  inc waited
assert atomicLoad(onceCount) == 1
sleep(20)
assert atomicLoad(onceCount) == 1

# timer.every
timerEvery(milliseconds(3), onEvery)
var waitedEvery = 0
while atomicLoad(everyCount) < 3 and waitedEvery < 3000:
  sleep(1)
  inc waitedEvery
assert atomicLoad(everyCount) >= 3

echo "ok"
