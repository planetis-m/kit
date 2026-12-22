## KIT's audio service on MojoAL: decodes files to 16-bit PCM and stores them
## in OpenAL buffers, with OpenAL speaker sources and the listener. Opening
## OpenAL is a module-init action (kit.c:112).

{.feature: "assumeSync".}
{.feature: "staticContracts".}

import std/paths
import kit/ffi/[al, sdl_core]
import kit/[dialog, types]
import kit/private/sdllog

var device: nil ptr ALCdevice = nil
var context: nil ptr ALCcontext = nil

proc alClose(): bool =
  if context != nil:
    discard alcMakeContextCurrent(nil)
    alcDestroyContext(context)
    context = nil
  if device != nil:
    discard alcCloseDevice(device)
    device = nil
  result = true

proc alOpen(): bool =
  discard alClose()
  device = alcOpenDevice(nil)
  if device == nil:
    sdlLog("Couldn't open OpenAL default device.")
    result = false
  else:
    context = alcCreateContext(device, nil)
    if context == nil:
      sdlLog("Couldn't create OpenAL context.")
      result = false
    else:
      discard alcMakeContextCurrent(context)
      result = true

if not alOpen():
  fatalDialog("cannot init audio")

type
  DecodedAudio = object
    buf: nil pointer
    buflen: uint32
    spec: SDL_AudioSpec

proc decodeAudio(file: Path): DecodedAudio =
  var fileStr = $file
  let pathC = toCString(fileStr)
  result = DecodedAudio(buf: nil, buflen: 0, spec: default(SDL_AudioSpec))

  # KIT's decoder order: dr_wav, stb_vorbis, dr_mp3, dr_flac. Every decoder
  # converts to interleaved 16-bit PCM.
  var wav {.noinit.}: Drwav
  if drwav_init_file(addr wav, pathC, nil) != 0:
    result.spec.channels = cint(wav.channels)
    result.spec.freq = cint(wav.sampleRate)
    result.spec.format = SDL_AUDIO_S16
    let frames = wav.totalPCMFrameCount
    result.buflen = uint32(frames * 2 * uint64(wav.channels))
    result.buf = SDL_malloc(csize_t(result.buflen))
    discard drwav_read_pcm_frames_s16(addr wav, frames,
      cast[ptr int16](result.buf))
    discard drwav_uninit(addr wav)

  if result.buf == nil:
    let oss = stb_vorbis_open_filename(pathC, nil, nil)
    if oss != nil:
      let info = stb_vorbis_get_info(oss)
      result.spec.channels = info.channels
      result.spec.format = SDL_AUDIO_S16
      result.spec.freq = cint(info.sample_rate)
      let samples = uint64(stb_vorbis_stream_length_in_samples(oss)) *
        uint64(uint32(info.channels))
      result.buflen = uint32(2 * samples)
      result.buf = SDL_malloc(csize_t(result.buflen))
      discard stb_vorbis_get_samples_short_interleaved(oss, info.channels,
        cast[ptr int16](result.buf), cint(result.buflen div 2))
      stb_vorbis_close(oss)

  if result.buf == nil:
    var mp3Cfg = DrMp3Config(channels: 2, sampleRate: 44100)
    var mp3Frames: DrMp3Uint64 = 0
    let mp3 = drmp3_open_file_and_read_pcm_frames_s16(pathC, addr mp3Cfg,
      addr mp3Frames, nil)
    if mp3 != nil:
      result.spec.channels = cint(mp3Cfg.channels)
      result.spec.freq = cint(mp3Cfg.sampleRate)
      result.spec.format = SDL_AUDIO_S16
      result.buflen = uint32(uint64(mp3Frames) *
        uint64(mp3Cfg.channels) * 2)
      result.buf = cast[nil pointer](mp3)

  if result.buf == nil:
    let flac = drflac_open_file(pathC, nil)
    if flac != nil:
      result.spec.channels = cint(flac.channels)
      result.spec.freq = cint(flac.sampleRate)
      result.spec.format = SDL_AUDIO_S16
      let frames = flac.totalPCMFrameCount
      result.buflen = uint32(frames * 2 * uint64(flac.channels))
      result.buf = SDL_malloc(csize_t(result.buflen))
      discard drflac_read_pcm_frames_s16(flac, frames,
        cast[ptr int16](result.buf))
      drflac_close(flac)

proc openSound*(file: Path): Sound {.raises.} =
  ## Decodes a WAV, Ogg Vorbis, MP3 or FLAC file into an OpenAL buffer.
  ## Raises `IOError` when no decoder reads the file, `FormatMismatch` when
  ## OpenAL can't play its format and `ResourceExhaustedError` when OpenAL
  ## has no buffer left.
  let decoded = decodeAudio(file)
  if decoded.buf == nil:
    sdlFail(IOError, "openSound: " & $file)
  else:
    var fmt: ALenum = AL_NONE
    if decoded.spec.format == SDL_AUDIO_U8 and decoded.spec.channels == 1:
      fmt = AL_FORMAT_MONO8
    elif decoded.spec.format == SDL_AUDIO_U8 and decoded.spec.channels == 2:
      fmt = AL_FORMAT_STEREO8
    elif decoded.spec.format == SDL_AUDIO_S16 and
        decoded.spec.channels == 1:
      fmt = AL_FORMAT_MONO16
    elif decoded.spec.format == SDL_AUDIO_S16 and
        decoded.spec.channels == 2:
      fmt = AL_FORMAT_STEREO16
    elif decoded.spec.format == SDL_AUDIO_S32 and
        decoded.spec.channels == 1 and
        alIsExtensionPresent("AL_EXT_32bit_formats") != '\0':
      fmt = alGetEnumValue("AL_FORMAT_MONO_I32")
    elif decoded.spec.format == SDL_AUDIO_S32 and
        decoded.spec.channels == 2 and
        alIsExtensionPresent("AL_EXT_32bit_formats") != '\0':
      fmt = alGetEnumValue("AL_FORMAT_STEREO_I32")
    elif decoded.spec.format == SDL_AUDIO_F32 and
        decoded.spec.channels == 1 and
        alIsExtensionPresent("AL_EXT_FLOAT32") != '\0':
      fmt = alGetEnumValue("AL_FORMAT_MONO_FLOAT32")
    elif decoded.spec.format == SDL_AUDIO_F32 and
        decoded.spec.channels == 2 and
        alIsExtensionPresent("AL_EXT_FLOAT32") != '\0':
      fmt = alGetEnumValue("AL_FORMAT_STEREO_FLOAT32")

    if fmt == AL_NONE:
      SDL_free(decoded.buf)
      sdlFail(FormatMismatch, "openSound: " & $file &
        ": format not supported by OpenAL")
    else:
      var bid: ALuint = 0
      alGenBuffers(1, addr bid)
      if alGetError() != AL_NO_ERROR:
        SDL_free(decoded.buf)
        sdlFail(ResourceExhaustedError, "openSound: " & $file &
          ": no OpenAL buffer left")
      else:
        alCheck("al_audio_new",
          "alBufferData(bid, fmt, buf, buflen, spec.freq)",
          alBufferData(bid, fmt, decoded.buf,
            ALsizei(decoded.buflen), decoded.spec.freq))
        SDL_free(decoded.buf)
        result = Sound(bid)

proc duration*(s: Sound): int =
  let buffer = ALuint(uint32(s))
  result = 0
  if buffer != 0:
    var size: ALint = 0
    var bits: ALint = 0
    var channels: ALint = 0
    var freq: ALint = 0
    alGetBufferi(buffer, AL_SIZE, addr size)
    alGetBufferi(buffer, AL_BITS, addr bits)
    alGetBufferi(buffer, AL_CHANNELS, addr channels)
    alGetBufferi(buffer, AL_FREQUENCY, addr freq)
    if alGetError() == AL_NO_ERROR:
      if channels > 0 and bits >= 8 and freq >= 0:
        let frames = uint32(size) div uint32(channels) div
          uint32(bits div 8)
        let hz: cint = if freq == 0: 1 else: freq
        let ms = (1000 * float64(frames)) / float64(hz)
        result = int(ms)

proc close*(s: var Sound) =
  var bid = ALuint(uint32(s))
  alCheck("al_audio_free", "alDeleteBuffers(1, &bid)",
    alDeleteBuffers(1, addr bid))
  s = Sound(0)

proc initSpeaker(hasPosition: bool; position: Vec3): Speaker {.raises.} =
  var sid: ALuint = 0
  alGenSources(1, addr sid)
  if alGetError() != AL_NONE:
    sdlFail(ResourceExhaustedError, "openSpeaker: no OpenAL source left")
  else:
    alCheck("al_speaker_new", "alSourcef(sid, AL_MIN_GAIN, 0.0f)",
      alSourcef(sid, AL_MIN_GAIN, 0))
    alCheck("al_speaker_new", "alSourcef(sid, AL_MAX_GAIN, 1.0f)",
      alSourcef(sid, AL_MAX_GAIN, 1))
    let audio3d = hasPosition and
      (position.x > 1 or position.x < -1 or
       position.y > 1 or position.y < -1 or
       position.z > 1 or position.z < -1)
    let relativePos: cint = if audio3d: 0 else: 1
    alSourcei(sid, AL_SOURCE_RELATIVE, relativePos)
    if hasPosition:
      alSourcefv(sid, AL_POSITION, addr position.x)
    result = Speaker(sid)

proc openSpeaker*(position: Vec3): Speaker {.raises.} =
  ## Raises `ResourceExhaustedError` when OpenAL has no source left.
  result = initSpeaker(true, position)

proc openSpeaker*(): Speaker {.raises.} =
  ## Raises `ResourceExhaustedError` when OpenAL has no source left.
  result = initSpeaker(false, vec3(0, 0, 0))

proc range*(s: Speaker; minDistance: float32 = 1;
    maxDistance: float32 = high(float32); rollOff: float32 = 1) =
  let source = ALuint(uint32(s))
  # Distance at which attenuation begins.
  alSourcef(source, AL_REFERENCE_DISTANCE, minDistance)
  # Maximum distance for attenuation in clamped distance models.
  alSourcef(source, AL_MAX_DISTANCE, maxDistance)
  # How quickly the sound fades with distance.
  alSourcef(source, AL_ROLLOFF_FACTOR, rollOff)

proc `relative=`*(s: Speaker; relativePos: bool) =
  let value: cint = if relativePos: 1 else: 0
  alSourcei(ALuint(uint32(s)), AL_SOURCE_RELATIVE, value)

proc `position=`*(s: Speaker; p: Vec3) =
  alSourcefv(ALuint(uint32(s)), AL_POSITION, addr p.x)

proc `velocity=`*(s: Speaker; v: Vec3) =
  alSourcefv(ALuint(uint32(s)), AL_VELOCITY, addr v.x)

proc `direction=`*(s: Speaker; d: Vec3) =
  alSourcefv(ALuint(uint32(s)), AL_DIRECTION, addr d.x)

proc `looping=`*(s: Speaker; on: bool) =
  let value: cint = if on: 1 else: 0
  alSourcei(ALuint(uint32(s)), AL_LOOPING, value)

proc `volume=`*(s: Speaker; v: float32) =
  let value: float32 =
    if v <= 0: 1e-5
    elif v >= 1: 1
    else: v
  alSourcef(ALuint(uint32(s)), AL_GAIN, value)

proc `pitch=`*(s: Speaker; p: float32) =
  let value: float32 =
    if p <= 0: 1e-5
    elif p >= 10: 10
    else: p
  alSourcef(ALuint(uint32(s)), AL_PITCH, value)

proc stop*(s: Speaker) =
  let source = ALuint(uint32(s))
  alCheck("al_speaker_stop", "alSourceStop(source)",
    alSourceStop(source))
  alCheck("al_speaker_stop", "alSourcei(source, AL_BUFFER, 0)",
    alSourcei(source, AL_BUFFER, 0))

proc play*(s: Speaker; sample: Sound) =
  stop(s)
  if sample != Sound(0):
    let source = ALuint(uint32(s))
    alCheck("al_speaker_play", "alSourcei(source, AL_BUFFER, sample)",
      alSourcei(source, AL_BUFFER, ALint(uint32(sample))))
    alCheck("al_speaker_play", "alSourcePlay(source)",
      alSourcePlay(source))

proc pause*(s: Speaker) =
  alSourcePause(ALuint(uint32(s)))

proc resume*(s: Speaker) =
  alSourcePlay(ALuint(uint32(s)))

proc playing*(s: Speaker): bool =
  var state: ALint = 0
  alGetSourcei(ALuint(uint32(s)), AL_SOURCE_STATE, addr state)
  result = state == AL_PLAYING

proc stopped*(s: Speaker): bool =
  var state: ALint = 0
  alGetSourcei(ALuint(uint32(s)), AL_SOURCE_STATE, addr state)
  result = state == AL_STOPPED

proc paused*(s: Speaker): bool =
  var state: ALint = 0
  alGetSourcei(ALuint(uint32(s)), AL_SOURCE_STATE, addr state)
  result = state == AL_PAUSED

proc close*(s: var Speaker) =
  stop(s)
  var sid = ALuint(uint32(s))
  alCheck("al_speaker_free", "alDeleteSources(1, &sid)",
    alDeleteSources(1, addr sid))
  s = Speaker(0)

type
  DistanceModel* {.pure.} = enum
    None = 0
    Inverse = 0xD001
    InverseClamped = 0xD002
    Linear = 0xD003
    LinearClamped = 0xD004
    Exponent = 0xD005
    ExponentClamped = 0xD006

proc listenerVolume*(v: float32) =
  let value: float32 =
    if v <= 0: 1e-5
    elif v >= 1: 1
    else: v
  alCheck("al_listener_volume",
    "alListenerf( AL_GAIN, volume <= 0 ? 1e-5f : volume >= 1 ? 1.f : volume )",
    alListenerf(AL_GAIN, value))

proc listenerPosition*(p: Vec3) =
  alCheck("al_listener_position", "alListenerfv( AL_POSITION, position )",
    alListenerfv(AL_POSITION, addr p.x))

proc listenerVelocity*(v: Vec3) =
  alCheck("al_listener_velocity", "alListenerfv( AL_VELOCITY, velocity )",
    alListenerfv(AL_VELOCITY, addr v.x))

proc listenerOrientation*(normDir, normUp: Vec3) =
  # KIT negates the up vector.
  var orientation6: array[6, float32] = [
    normDir.x, normDir.y, normDir.z,
    normUp.x, normUp.y, normUp.z
  ]
  alCheck("al_listener_orientation",
    "alListenerfv( AL_ORIENTATION, orientation6 )",
    alListenerfv(AL_ORIENTATION, addr orientation6[0]))

proc listenerDoppler*(factor, speedOfSound: float32) =
  alCheck("al_listener_doppler", "alSpeedOfSound(speed_of_sound_meters_sec)",
    alSpeedOfSound(speedOfSound))
  let clamped: float32 = if factor < 0: 1e-5 else: factor
  alCheck("al_listener_doppler", "alDopplerFactor(factor < 0 ? 1e-5f : factor )",
    alDopplerFactor(clamped))

proc listenerModel*(distanceModel: DistanceModel) =
  alCheck("al_listener_model", "alDistanceModel( value )",
    alDistanceModel(ALenum(ord(distanceModel))))
