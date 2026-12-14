import std/[assertions, syncio, dirs, paths, strutils]
import kit/[types, audio, speaker, listener, file]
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
  s.add char(int(v and 0xFF'u16))
  s.add char(int((v shr 8) and 0xFF'u16))

proc addU32(s: var string; v: uint32) =
  s.add char(int(v and 0xFF'u32))
  s.add char(int((v shr 8) and 0xFF'u32))
  s.add char(int((v shr 16) and 0xFF'u32))
  s.add char(int((v shr 24) and 0xFF'u32))

proc makeWav(channels, sampleRate, frames: int): string =
  let dataLen = frames * channels * 2
  let byteRate = sampleRate * channels * 2
  let blockAlign = channels * 2
  result = ""
  result.add "RIFF"
  addU32(result, uint32(36 + dataLen))
  result.add "WAVE"
  result.add "fmt "
  addU32(result, 16'u32)
  addU16(result, 1'u16)
  addU16(result, uint16(channels))
  addU32(result, uint32(sampleRate))
  addU32(result, uint32(byteRate))
  addU16(result, uint16(blockAlign))
  addU16(result, 16'u16)
  result.add "data"
  addU32(result, uint32(dataLen))
  for i in 0 ..< dataLen:
    result.add '\0'

proc main() {.raises.} =
  createDir(path("nimcache/w1-audio/tmp"))
  let base = "nimcache/w1-audio/tmp/"
  let monoPath = base & "taudio_mono.wav"
  let stereoPath = base & "taudio_stereo.wav"
  let missingPath = base & "taudio_missing.wav"
  discard tryRemoveFile(path(missingPath))
  assert file.write(monoPath, makeWav(1, 8000, 8000))
  assert file.write(stereoPath, makeWav(2, 44100, 4410))

  # durations: 8000 frames at 8000 Hz = 1000 ms; 4410 stereo frames at
  # 44100 Hz = 100 ms.
  var mono = audio.open(monoPath)
  assert mono != Sample(0'u32)
  assert audio.duration(mono) == 1000
  var stereo = audio.open(stereoPath)
  assert stereo != Sample(0'u32)
  assert audio.duration(stereo) == 100

  # missing file: 0 and KIT's SDL_Log line
  SDL_SetLogOutputFunction(captureLog, nil)
  logCount = 0
  logText = ""
  let missing = audio.open(missingPath)
  assert missing == Sample(0'u32)
  assert logCount == 1
  assert logText.startsWith("Loading '" & missingPath & "' failed!")

  # speaker lifecycle and chaining setters
  var spk = speaker.open([10.0'f32, 0.0'f32, 10.0'f32])
  assert spk != Speaker(0'u32)
  var spk2 = speaker.open()
  assert spk2 != Speaker(0'u32)
  assert speaker.range(spk, 1.0'f32, 100.0'f32, 2.0'f32) == spk
  assert speaker.relative(spk, false) == spk
  assert speaker.position(spk, [1.0'f32, 2.0'f32, 3.0'f32]) == spk
  assert speaker.velocity(spk, [0.0'f32, 0.0'f32, 0.0'f32]) == spk
  assert speaker.direction(spk, [0.0'f32, 0.0'f32, -1.0'f32]) == spk
  assert speaker.loop(spk, true) == spk
  assert speaker.volume(spk, -1.0'f32) == spk
  assert speaker.pitch(spk, 0.0'f32) == spk
  assert speaker.play(spk, mono) == spk
  assert speaker.playing(spk) == spk
  assert speaker.stopped(spk) == Speaker(0'u32)
  assert speaker.paused(spk) == Speaker(0'u32)
  assert speaker.pause(spk) == spk
  assert speaker.paused(spk) == spk
  assert speaker.resume(spk) == spk
  assert speaker.playing(spk) == spk
  assert speaker.stop(spk) == spk
  assert speaker.stopped(spk) == spk
  assert speaker.playing(spk) == Speaker(0'u32)
  speaker.close(spk)
  assert spk == Speaker(0'u32)
  speaker.close(spk2)
  assert spk2 == Speaker(0'u32)

  # listener setters and distance model names produce no OpenAL errors
  discard alGetError()
  logCount = 0
  logText = ""
  listener.volume(0.5'f32)
  listener.volume(-1.0'f32)
  listener.volume(2.0'f32)
  listener.position([0.0'f32, 0.0'f32, 0.0'f32])
  listener.velocity([0.0'f32, 0.0'f32, 0.0'f32])
  listener.orientation([0.0'f32, 0.0'f32, -1.0'f32],
    [0.0'f32, 1.0'f32, 0.0'f32])
  listener.doppler(1.0'f32, 343.3'f32)
  listener.doppler(-1.0'f32, 343.3'f32)
  listener.model("inverse")
  listener.model("inverse clamped")
  listener.model("linear")
  listener.model("linear clamped")
  listener.model("exponent")
  listener.model("exponent clamped")
  listener.model("none")
  listener.model("")
  assert logCount == 0

  # OpenAL version string
  let version = alGetString(AL_VERSION)
  assert version != nil
  assert ($version).len > 0

  audio.close(mono)
  assert mono == Sample(0'u32)
  audio.close(stereo)
  assert stereo == Sample(0'u32)
  discard tryRemoveFile(path(monoPath))
  discard tryRemoveFile(path(stereoPath))
  echo "ok"

try:
  main()
except:
  quit "FAILURE: taudio"
