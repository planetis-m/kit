import std/[assertions, dirs, paths, strutils, syncio]
import kit/[audio, types]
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
  assert tryWriteFile($monoPath, makeWav(1, 8000, 8000))
  assert tryWriteFile($stereoPath, makeWav(2, 44100, 4410))

  # durations: 8000 frames at 8000 Hz = 1000 ms; 4410 stereo frames at
  # 44100 Hz = 100 ms.
  var mono = openSound(monoPath)
  assert mono != Sound(0)
  assert mono.duration == 1000
  var stereo = openSound(stereoPath)
  assert stereo != Sound(0)
  assert stereo.duration == 100

  # missing file: IOError, the file in SDL's error string, nothing logged
  SDL_SetLogOutputFunction(captureLog, nil)
  logCount = 0
  logText = ""
  try:
    discard openSound(missingPath)
    assert false
  except ErrorCode as e:
    assert e == IOError
  assert $SDL_GetError() == "openSound: " & $missingPath
  assert logCount == 0

  # speaker lifecycle and property setters
  var spk = openSpeaker(vec3(10, 0, 10))
  assert spk != Speaker(0)
  var spk2 = openSpeaker()
  assert spk2 != Speaker(0)
  spk.range( minDistance = 1, maxDistance = 100, rollOff = 2)
  spk.relative = false
  spk.position = vec3(1, 2, 3)
  spk.velocity = vec3(0, 0, 0)
  spk.direction = vec3(0, 0, -1)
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
  listenerVolume(0.5)
  listenerVolume(-1)
  listenerVolume(2)
  listenerPosition(vec3(0, 0, 0))
  listenerVelocity(vec3(0, 0, 0))
  listenerOrientation(vec3(0, 0, -1), vec3(0, 1, 0))
  listenerDoppler(1, 343.3)
  listenerDoppler(-1, 343.3)
  listenerModel(Inverse)
  listenerModel(InverseClamped)
  listenerModel(Linear)
  listenerModel(LinearClamped)
  listenerModel(Exponent)
  listenerModel(ExponentClamped)
  listenerModel(None)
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
