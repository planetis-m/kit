## KIT's audio service on MojoAL: decodes files to 16-bit PCM and stores them
## in OpenAL buffers. Opening OpenAL is a module-init action (kit.c:112).

{.feature: "assumeSync".}

import kit/[types, os]
import kit/ffi/[al, sdl_core]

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
    SDL_Log("Couldn't open OpenAL default device.")
    result = false
  else:
    context = alcCreateContext(device, nil)
    if context == nil:
      SDL_Log("Couldn't create OpenAL context.")
      result = false
    else:
      discard alcMakeContextCurrent(context)
      result = true

if not alOpen():
  os.die("cannot init audio")

type
  DecodedAudio = object
    buf: nil pointer
    buflen: uint32
    spec: SDL_AudioSpec

proc decodeAudio(pathC: cstring): DecodedAudio =
  result = DecodedAudio(buf: nil, buflen: 0'u32, spec: default(SDL_AudioSpec))

  # KIT's decoder order: dr_wav, stb_vorbis, dr_mp3, dr_flac. Every decoder
  # converts to interleaved 16-bit PCM.
  var wav {.noinit.}: Drwav
  if drwav_init_file(addr wav, pathC, nil) != 0'u32:
    result.spec.channels = cint(wav.channels)
    result.spec.freq = cint(wav.sampleRate)
    result.spec.format = SDL_AUDIO_S16
    let frames = wav.totalPCMFrameCount
    result.buflen = uint32(frames * 2'u64 * uint64(wav.channels))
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
      result.buflen = uint32(2'u64 * samples)
      result.buf = SDL_malloc(csize_t(result.buflen))
      discard stb_vorbis_get_samples_short_interleaved(oss, info.channels,
        cast[ptr int16](result.buf), cint(result.buflen div 2'u32))
      stb_vorbis_close(oss)

  if result.buf == nil:
    var mp3Cfg = DrMp3Config(channels: 2'u32, sampleRate: 44100'u32)
    var mp3Frames: DrMp3Uint64 = 0
    let mp3 = drmp3_open_file_and_read_pcm_frames_s16(pathC, addr mp3Cfg,
      addr mp3Frames, nil)
    if mp3 != nil:
      result.spec.channels = cint(mp3Cfg.channels)
      result.spec.freq = cint(mp3Cfg.sampleRate)
      result.spec.format = SDL_AUDIO_S16
      result.buflen = uint32(uint64(mp3Frames) *
        uint64(mp3Cfg.channels) * 2'u64)
      result.buf = cast[nil pointer](mp3)

  if result.buf == nil:
    let flac = drflac_open_file(pathC, nil)
    if flac != nil:
      result.spec.channels = cint(flac.channels)
      result.spec.freq = cint(flac.sampleRate)
      result.spec.format = SDL_AUDIO_S16
      let frames = flac.totalPCMFrameCount
      result.buflen = uint32(frames * 2'u64 * uint64(flac.channels))
      result.buf = SDL_malloc(csize_t(result.buflen))
      discard drflac_read_pcm_frames_s16(flac, frames,
        cast[ptr int16](result.buf))
      drflac_close(flac)

proc open*(file: string): Sample =
  var path = file
  let pathC = toCString(path)
  let decoded = decodeAudio(pathC)
  if decoded.buf == nil:
    SDL_Log("Loading '%s' failed! %s", pathC, SDL_GetError())
    result = Sample(0'u32)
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
      SDL_Log("Can't queue '%s', format not supported by the AL.", pathC)
      SDL_free(decoded.buf)
      result = Sample(0'u32)
    else:
      var bid: ALuint = 0
      alGenBuffers(1'i32, addr bid)
      if alGetError() != AL_NO_ERROR:
        SDL_free(decoded.buf)
        result = Sample(0'u32)
      else:
        alCheck("al_audio_new",
          "alBufferData(bid, fmt, buf, buflen, spec.freq)",
          alBufferData(bid, fmt, decoded.buf,
            ALsizei(decoded.buflen), decoded.spec.freq))
        SDL_free(decoded.buf)
        result = Sample(bid)

proc duration*(s: Sample): int =
  let buffer = ALuint(uint32(s))
  result = 0
  if buffer != 0'u32:
    var size: ALint = 0
    var bits: ALint = 0
    var channels: ALint = 0
    var freq: ALint = 0
    alGetBufferi(buffer, AL_SIZE, addr size)
    alGetBufferi(buffer, AL_BITS, addr bits)
    alGetBufferi(buffer, AL_CHANNELS, addr channels)
    alGetBufferi(buffer, AL_FREQUENCY, addr freq)
    if alGetError() == AL_NO_ERROR:
      if channels > 0'i32 and bits >= 8'i32 and freq >= 0'i32:
        let frames = uint32(size) div uint32(channels) div
          uint32(bits div 8'i32)
        let hz = if freq == 0'i32: 1'i32 else: freq
        let ms = (1000.0 * float64(frames)) / float64(hz)
        result = int(ms)

proc close*(s: var Sample) =
  var bid = ALuint(uint32(s))
  alCheck("al_audio_free", "alDeleteBuffers(1, &bid)",
    alDeleteBuffers(1'i32, addr bid))
  s = Sample(0'u32)
