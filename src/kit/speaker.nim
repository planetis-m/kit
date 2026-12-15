## KIT's speaker service: OpenAL sources with the audio3d position rule,
## clamped volume and pitch, and lifecycle helpers.

import kit/[types]
import kit/ffi/al

proc newSpeaker(hasPosition: bool; position: array[3, float32]): Speaker =
  var sid: ALuint = 0
  alGenSources(1, addr sid)
  if alGetError() != AL_NONE:
    result = Speaker(0)
  else:
    alCheck("al_speaker_new", "alSourcef(sid, AL_MIN_GAIN, 0.0f)",
      alSourcef(sid, AL_MIN_GAIN, 0))
    alCheck("al_speaker_new", "alSourcef(sid, AL_MAX_GAIN, 1.0f)",
      alSourcef(sid, AL_MAX_GAIN, 1))
    let audio3d = hasPosition and
      (position[0] > 1 or position[0] < -1 or
       position[1] > 1 or position[1] < -1 or
       position[2] > 1 or position[2] < -1)
    let relativePos: cint = if audio3d: 0 else: 1
    alSourcei(sid, AL_SOURCE_RELATIVE, relativePos)
    if hasPosition:
      var p = position
      alSourcefv(sid, AL_POSITION, addr p[0])
    result = Speaker(sid)

proc open*(position: array[3, float32]): Speaker =
  result = newSpeaker(true, position)

proc open*(): Speaker =
  result = newSpeaker(false, [0'f32, 0, 0])

proc range*(s: Speaker; minDistance: float32 = 1;
    maxDistance: float32 = high(float32); rollOff: float32 = 1): Speaker =
  let source = ALuint(uint32(s))
  # Distance at which attenuation begins.
  alSourcef(source, AL_REFERENCE_DISTANCE, minDistance)
  # Maximum distance for attenuation in clamped distance models.
  alSourcef(source, AL_MAX_DISTANCE, maxDistance)
  # How quickly the sound fades with distance.
  alSourcef(source, AL_ROLLOFF_FACTOR, rollOff)
  result = s

proc relative*(s: Speaker; relativePos: bool): Speaker =
  let value: cint = if relativePos: 1 else: 0
  alSourcei(ALuint(uint32(s)), AL_SOURCE_RELATIVE, value)
  result = s

proc position*(s: Speaker; p: array[3, float32]): Speaker =
  var v = p
  alSourcefv(ALuint(uint32(s)), AL_POSITION, addr v[0])
  result = s

proc velocity*(s: Speaker; v: array[3, float32]): Speaker =
  var copy = v
  alSourcefv(ALuint(uint32(s)), AL_VELOCITY, addr copy[0])
  result = s

proc direction*(s: Speaker; d: array[3, float32]): Speaker =
  var copy = d
  alSourcefv(ALuint(uint32(s)), AL_DIRECTION, addr copy[0])
  result = s

proc loop*(s: Speaker; on: bool): Speaker =
  let value: cint = if on: 1 else: 0
  alSourcei(ALuint(uint32(s)), AL_LOOPING, value)
  result = s

proc volume*(s: Speaker; v: float32): Speaker =
  let value: float32 =
    if v <= 0: 1e-5
    elif v >= 1: 1
    else: v
  alSourcef(ALuint(uint32(s)), AL_GAIN, value)
  result = s

proc pitch*(s: Speaker; p: float32): Speaker =
  let value: float32 =
    if p <= 0: 1e-5
    elif p >= 10: 10
    else: p
  alSourcef(ALuint(uint32(s)), AL_PITCH, value)
  result = s

proc stop*(s: Speaker): Speaker =
  let source = ALuint(uint32(s))
  alCheck("al_speaker_stop", "alSourceStop(source)",
    alSourceStop(source))
  alCheck("al_speaker_stop", "alSourcei(source, AL_BUFFER, 0)",
    alSourcei(source, AL_BUFFER, 0))
  result = s

proc play*(s: Speaker; sample: Sample): Speaker =
  discard stop(s)
  if sample == Sample(0):
    result = s
  else:
    let source = ALuint(uint32(s))
    alCheck("al_speaker_play", "alSourcei(source, AL_BUFFER, sample)",
      alSourcei(source, AL_BUFFER, ALint(uint32(sample))))
    alCheck("al_speaker_play", "alSourcePlay(source)",
      alSourcePlay(source))
    result = s

proc pause*(s: Speaker): Speaker =
  alSourcePause(ALuint(uint32(s)))
  result = s

proc resume*(s: Speaker): Speaker =
  alSourcePlay(ALuint(uint32(s)))
  result = s

proc playing*(s: Speaker): Speaker =
  var state: ALint = 0
  alGetSourcei(ALuint(uint32(s)), AL_SOURCE_STATE, addr state)
  result = if state == AL_PLAYING: s else: Speaker(0)

proc stopped*(s: Speaker): Speaker =
  var state: ALint = 0
  alGetSourcei(ALuint(uint32(s)), AL_SOURCE_STATE, addr state)
  result = if state == AL_STOPPED: s else: Speaker(0)

proc paused*(s: Speaker): Speaker =
  var state: ALint = 0
  alGetSourcei(ALuint(uint32(s)), AL_SOURCE_STATE, addr state)
  result = if state == AL_PAUSED: s else: Speaker(0)

proc close*(s: var Speaker) =
  discard stop(s)
  var sid = ALuint(uint32(s))
  alCheck("al_speaker_free", "alDeleteSources(1, &sid)",
    alDeleteSources(1, addr sid))
  s = Speaker(0)
