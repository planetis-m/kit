## An SDL audio stream fed by a callback: Nimony code on a thread that SDL made
## uses globals, allocates, and frees what another thread allocated.

import std/[assertions, atomics, syncio]
import kit/ffi/[sdl_audio, sdl_core, sdl_runtime]

{.feature: "assumeSync".}

type Shared = object
  calls, frames, onMain, wrong: int
  toAudio, toMain: int          ## 1 while the other side has a seq to take
  forAudio, forMain: seq[int]

var shared = Shared(calls: 0, frames: 0, onMain: 0, wrong: 0, toAudio: 0, toMain: 0,
  forAudio: @[], forMain: @[])
var isReady {.threadvar.}: bool
var total = 0                   # a plain global of this module
var kept: seq[string] = @[]

proc feed(userdata: nil pointer; stream: ptr SDL_AudioStream;
    additional, whole: cint) {.cdecl.} =
  let s = cast[ptr Shared](userdata)
  if SDL_IsMainThread(): discard atomicFetchAdd(s.onMain, 1)
  if not isReady:
    # Without this the first allocation crashes: only `std/rawthreads` sets up the
    # heap of a thread.
    nimAllocThreadInit()
    isReady = true
  # Allocates and frees here, small and large.
  var words: seq[string] = @[]
  for i in 0 ..< 200: words.add "a word that is too long to be stored in place " & $i
  if words[199].len != 49: discard atomicFetchAdd(s.wrong, 1)
  var big = newSeq[int](50_000)
  for i in 0 ..< big.len: big[i] = i
  if big[49_999] != 49_999: discard atomicFetchAdd(s.wrong, 1)
  kept = words
  inc total
  # Frees a seq of the main thread and hands one over.
  if atomicLoad(s.toAudio) == 1:
    if s.forAudio.len != 1000 or s.forAudio[999] != 7: discard atomicFetchAdd(s.wrong, 1)
    s.forAudio = @[]
    atomicStore(s.toAudio, 0)
  if atomicLoad(s.toMain) == 0:
    s.forMain = newSeq[int](2000)
    s.forMain[1999] = 9
    atomicStore(s.toMain, 1)
  if additional > 0:
    var samples = newSeq[float32](int(additional) div 4)
    if not SDL_PutAudioStreamData(stream, addr samples[0], cint(samples.len * 4)):
      discard atomicFetchAdd(s.wrong, 1)
    discard atomicFetchAdd(s.frames, samples.len div 2)
  discard atomicFetchAdd(s.calls, 1)

assert SDL_Init(SDL_INIT_AUDIO)
var spec = SDL_AudioSpec(format: SDL_AUDIO_F32, channels: 2, freq: 48000)
let stream = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, addr spec, feed,
  addr shared)
assert stream != nil
if stream != nil:
  assert SDL_ResumeAudioStreamDevice(stream)
  var swaps = 0
  for i in 0 ..< 400:
    # The main thread allocates at the same time.
    var mine: seq[string] = @[]
    for k in 0 ..< 200: mine.add "another word that is too long to be stored " & $k
    assert mine[7].len == 44
    if atomicLoad(shared.toAudio) == 0:
      shared.forAudio = newSeq[int](1000)
      shared.forAudio[999] = 7
      atomicStore(shared.toAudio, 1)
    if atomicLoad(shared.toMain) == 1:
      assert shared.forMain.len == 2000 and shared.forMain[1999] == 9
      shared.forMain = @[]
      atomicStore(shared.toMain, 0)
      inc swaps
    SDL_Delay(2)
  assert SDL_PauseAudioStreamDevice(stream)
  SDL_DestroyAudioStream(stream)
  let calls = atomicLoad(shared.calls)
  assert calls > 5 and swaps > 5
  assert total == calls and kept.len == 200
  assert atomicLoad(shared.frames) >= 48000 div 4
  assert atomicLoad(shared.wrong) == 0 and atomicLoad(shared.onMain) == 0
SDL_Quit()
echo "ok"
