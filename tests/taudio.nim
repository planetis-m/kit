import std/[assertions, syncio, dirs, paths, strutils]
import kit/[types, audio, file]
import kit/ffi/[al, sdl_core]

{.feature: "assumeSync".}

var logCount = 0
var logText = ""

proc captureLog(userdata: nil pointer; category: cint; priority: SDL_LogPriority;
    message: SDL_ConstCString) {.cdecl.} =
  discard userdata
  discard category
  discard priority
  inc logCount
  logText = if message == nil: "" else: $cast[cstring](message)

proc addU16(s: var string; v: uint16) =
  s.add char(int(v and 0xFF))
  s.add char(int((v shr 8) and 0xFF))

proc addU32(s: var string; v: uint32) =
  s.add char(int(v and 0xFF))
  s.add char(int((v shr 8) and 0xFF))
  s.add char(int((v shr 16) and 0xFF))
  s.add char(int((v shr 24) and 0xFF))

proc makeWav(channels, sampleRate, frames: int): string =
  let dataLen = frames * channels * 2
  let byteRate = sampleRate * channels * 2
  let blockAlign = channels * 2
  result = ""
  result.add "RIFF"
  addU32(result, uint32(36 + dataLen))
  result.add "WAVE"
  result.add "fmt "
  addU32(result, 16)
  addU16(result, 1)
  addU16(result, uint16(channels))
  addU32(result, uint32(sampleRate))
  addU32(result, uint32(byteRate))
  addU16(result, uint16(blockAlign))
  addU16(result, 16)
  result.add "data"
  addU32(result, uint32(dataLen))
  for i in 0 ..< dataLen:
    result.add '\0'

proc main() {.raises.} =
  let tmp = path("nimcache/w1-audio/tmp")
  createDir(tmp)
  let monoPath = tmp / path("taudio_mono.wav")
  let stereoPath = tmp / path("taudio_stereo.wav")
  let missingPath = tmp / path("taudio_missing.wav")
  discard tryRemoveFile(missingPath)
  assert file.write(monoPath, makeWav(1, 8000, 8000))
  assert file.write(stereoPath, makeWav(2, 44100, 4410))

  # durations: 8000 frames at 8000 Hz = 1000 ms; 4410 stereo frames at
  # 44100 Hz = 100 ms.
  var mono = loadSound(monoPath)
  assert mono != Sound(0)
  assert mono.duration == 1000
  var stereo = loadSound(stereoPath)
  assert stereo != Sound(0)
  assert stereo.duration == 100

  # missing file: 0 and KIT's SDL_Log line
  SDL_SetLogOutputFunction(captureLog, nil)
  logCount = 0
  logText = ""
  let missing = loadSound(missingPath)
  assert missing == Sound(0)
  assert logCount == 1
  assert logText.startsWith("Loading '" & $missingPath & "' failed!")

  # speaker lifecycle and property setters
  var spk = newSpeaker([10'f32, 0, 10])
  assert spk != Speaker(0)
  var spk2 = newSpeaker()
  assert spk2 != Speaker(0)
  setRange(spk, minDistance = 1, maxDistance = 100, rollOff = 2)
  spk.relative = false
  spk.position = [1'f32, 2, 3]
  spk.velocity = [0'f32, 0, 0]
  spk.direction = [0'f32, 0, -1]
  spk.looping = true
  spk.volume = -1
  spk.pitch = 0
  spk.play(mono)
  assert spk.playing
  assert not spk.stopped
  assert not spk.paused
  spk.pause()
  assert spk.paused
  assert not spk.playing
  spk.resume()
  assert spk.playing
  spk.stop()
  assert spk.stopped
  assert not spk.playing
  close(spk)
  assert spk == Speaker(0)
  close(spk2)
  assert spk2 == Speaker(0)

  # listener setters and distance model names produce no OpenAL errors
  discard alGetError()
  logCount = 0
  logText = ""
  setListenerVolume(0.5)
  setListenerVolume(-1)
  setListenerVolume(2)
  setListenerPosition([0'f32, 0, 0])
  setListenerVelocity([0'f32, 0, 0])
  setListenerOrientation([0'f32, 0, -1],
    [0'f32, 1, 0])
  setListenerDoppler(1, 343.3)
  setListenerDoppler(-1, 343.3)
  setListenerModel(Inverse)
  setListenerModel(InverseClamped)
  setListenerModel(Linear)
  setListenerModel(LinearClamped)
  setListenerModel(Exponent)
  setListenerModel(ExponentClamped)
  setListenerModel(None)
  assert logCount == 0

  # OpenAL version string
  let version = alGetString(AL_VERSION)
  assert version != nil
  assert ($version).len > 0

  close(mono)
  assert mono == Sound(0)
  close(stereo)
  assert stereo == Sound(0)
  discard tryRemoveFile(monoPath)
  discard tryRemoveFile(stereoPath)
  echo "ok"

try:
  main()
except:
  quit "FAILURE: taudio"
