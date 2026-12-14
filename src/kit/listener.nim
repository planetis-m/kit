## KIT's listener service: OpenAL listener properties, doppler and distance
## model selection.

import kit/ffi/al

func lowerAscii(c: char): char =
  if c >= 'A' and c <= 'Z':
    result = char(ord(c) + 32)
  else:
    result = c

func containsAsciiCI(text, sub: string): bool =
  result = false
  if sub.len == 0:
    result = true
  elif sub.len <= text.len:
    var i = 0
    var searching = true
    while searching and i + sub.len <= text.len:
      var j = 0
      var matches = true
      while matches and j < sub.len:
        if lowerAscii(text[i + j]) != lowerAscii(sub[j]):
          matches = false
        else:
          inc j
      if matches:
        result = true
        searching = false
      else:
        inc i

proc volume*(v: float32) =
  let value =
    if v <= 0.0'f32: 1e-5'f32
    elif v >= 1.0'f32: 1.0'f32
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
  # KIT bug: negates the up vector when passing AL_ORIENTATION.
  var orientation6: array[6, float32] = [
    normDir[0], normDir[1], normDir[2],
    -normUp[0], -normUp[1], -normUp[2]
  ]
  alCheck("al_listener_orientation",
    "alListenerfv( AL_ORIENTATION, orientation6 )",
    alListenerfv(AL_ORIENTATION, addr orientation6[0]))

proc doppler*(factor, speedOfSound: float32) =
  alCheck("al_listener_doppler", "alSpeedOfSound(speed_of_sound_meters_sec)",
    alSpeedOfSound(speedOfSound))
  let clamped = if factor < 0.0'f32: 1e-5'f32 else: factor
  alCheck("al_listener_doppler", "alDopplerFactor(factor < 0 ? 1e-5f : factor )",
    alDopplerFactor(clamped))

proc model*(distanceModel: string) =
  let m = if distanceModel.len == 0: "none" else: distanceModel
  var value: ALenum = AL_NONE
  if containsAsciiCI(m, "lin"):
    value = if containsAsciiCI(m, "clamp"):
      AL_LINEAR_DISTANCE_CLAMPED else: AL_LINEAR_DISTANCE
  elif containsAsciiCI(m, "inv"):
    value = if containsAsciiCI(m, "clamp"):
      AL_INVERSE_DISTANCE_CLAMPED else: AL_INVERSE_DISTANCE
  elif containsAsciiCI(m, "exp"):
    value = if containsAsciiCI(m, "clamp"):
      AL_EXPONENT_DISTANCE_CLAMPED else: AL_EXPONENT_DISTANCE
  alCheck("al_listener_model", "alDistanceModel( value )",
    alDistanceModel(value))
