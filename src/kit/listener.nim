## KIT's listener service: OpenAL listener properties, doppler and distance
## model selection.

import kit/ffi/al

type
  DistanceModel* {.pure.} = enum
    None = 0
    Inverse = 0xD001
    InverseClamped = 0xD002
    Linear = 0xD003
    LinearClamped = 0xD004
    Exponent = 0xD005
    ExponentClamped = 0xD006

proc volume*(v: float32) =
  let value: float32 =
    if v <= 0: 1e-5
    elif v >= 1: 1
    else: v
  alCheck("al_listener_volume",
    "alListenerf( AL_GAIN, volume <= 0 ? 1e-5f : volume >= 1 ? 1.f : volume )",
    alListenerf(AL_GAIN, value))

proc position*(p: array[3, float32]) =
  var v = p
  alCheck("al_listener_position", "alListenerfv( AL_POSITION, position )",
    alListenerfv(AL_POSITION, addr v[0]))

proc velocity*(v: array[3, float32]) =
  var copy = v
  alCheck("al_listener_velocity", "alListenerfv( AL_VELOCITY, velocity )",
    alListenerfv(AL_VELOCITY, addr copy[0]))

proc orientation*(normDir, normUp: array[3, float32]) =
  # KIT negates the up vector.
  var orientation6: array[6, float32] = [
    normDir[0], normDir[1], normDir[2],
    normUp[0], normUp[1], normUp[2]
  ]
  alCheck("al_listener_orientation",
    "alListenerfv( AL_ORIENTATION, orientation6 )",
    alListenerfv(AL_ORIENTATION, addr orientation6[0]))

proc doppler*(factor, speedOfSound: float32) =
  alCheck("al_listener_doppler", "alSpeedOfSound(speed_of_sound_meters_sec)",
    alSpeedOfSound(speedOfSound))
  let clamped: float32 = if factor < 0: 1e-5 else: factor
  alCheck("al_listener_doppler", "alDopplerFactor(factor < 0 ? 1e-5f : factor )",
    alDopplerFactor(clamped))

proc model*(distanceModel: DistanceModel) =
  alCheck("al_listener_model", "alDistanceModel( value )",
    alDistanceModel(ALenum(ord(distanceModel))))
