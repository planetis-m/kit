## Raw OpenAL (MojoAL) and audio decoder bindings. MojoAL and the four
## decoders are compiled from the glue in `c/` against the vendored headers
## in `vendor/kits/kit.al`.

import kit/ffi/[sdl_audio, sdl_core]
export SDL_AudioFormat, SDL_AudioSpec, SDL_AUDIO_U8, SDL_AUDIO_S16, SDL_AUDIO_S32, SDL_AUDIO_F32

const VendorDir = "${path}/../../../vendor"

{.passC: "-DAL_LIBTYPE_STATIC -DSTB_VORBIS_HEADER_ONLY".}
{.passL: "-lm".}
{.compile("c/mojoal.c", "-I" & VendorDir & "/kits/kit.al").}
{.compile("c/decoders.c", "-I" & VendorDir & "/kits/kit.al").}

const
  SdlHeader = "<SDL3/SDL.h>"
  AlHeader = VendorDir & "/kits/kit.al/AL/al.h"
  AlcHeader = VendorDir & "/kits/kit.al/AL/alc.h"
  DrWavHeader = VendorDir & "/kits/kit.al/3rd_dr_wav.h"
  DrMp3Header = VendorDir & "/kits/kit.al/3rd_dr_mp3.h"
  DrFlacHeader = VendorDir & "/kits/kit.al/3rd_dr_flac.h"
  StbVorbisHeader = VendorDir & "/kits/kit.al/3rd_stb_vorbis.c"

proc SDL_malloc*(size: csize_t): nil pointer
  {.importc, header: SdlHeader, cdecl.}

type
  ALenum* {.importc: "ALenum", header: AlHeader.} = cint
  ALuint* {.importc: "ALuint", header: AlHeader.} = cuint
  ALint* {.importc: "ALint", header: AlHeader.} = cint
  ALsizei* {.importc: "ALsizei", header: AlHeader.} = cint
  ALfloat* {.importc: "ALfloat", header: AlHeader.} = float32
  ALboolean* {.importc: "ALboolean", header: AlHeader.} = cchar

  ALCboolean* {.importc: "ALCboolean", header: AlcHeader.} = cchar
  ALCenum* {.importc: "ALCenum", header: AlcHeader.} = cint
  ALCint* {.importc: "ALCint", header: AlcHeader.} = cint
  ALCsizei* {.importc: "ALCsizei", header: AlcHeader.} = cint
  ALCdevice* {.importc: "ALCdevice", header: AlcHeader,
      incompleteStruct.} = object
  ALCcontext* {.importc: "ALCcontext", header: AlcHeader,
      incompleteStruct.} = object

const
  AL_NONE* = 0'i32
  AL_FALSE* = 0'i32
  AL_TRUE* = 1'i32

  AL_SOURCE_RELATIVE* = 0x202'i32
  AL_PITCH* = 0x1003'i32
  AL_POSITION* = 0x1004'i32
  AL_DIRECTION* = 0x1005'i32
  AL_VELOCITY* = 0x1006'i32
  AL_LOOPING* = 0x1007'i32
  AL_BUFFER* = 0x1009'i32
  AL_GAIN* = 0x100A'i32
  AL_MIN_GAIN* = 0x100D'i32
  AL_MAX_GAIN* = 0x100E'i32
  AL_ORIENTATION* = 0x100F'i32
  AL_SOURCE_STATE* = 0x1010'i32
  AL_INITIAL* = 0x1011'i32
  AL_PLAYING* = 0x1012'i32
  AL_PAUSED* = 0x1013'i32
  AL_STOPPED* = 0x1014'i32
  AL_REFERENCE_DISTANCE* = 0x1020'i32
  AL_ROLLOFF_FACTOR* = 0x1021'i32
  AL_MAX_DISTANCE* = 0x1023'i32

  AL_FORMAT_MONO8* = 0x1100'i32
  AL_FORMAT_MONO16* = 0x1101'i32
  AL_FORMAT_STEREO8* = 0x1102'i32
  AL_FORMAT_STEREO16* = 0x1103'i32

  AL_FREQUENCY* = 0x2001'i32
  AL_BITS* = 0x2002'i32
  AL_CHANNELS* = 0x2003'i32
  AL_SIZE* = 0x2004'i32

  AL_NO_ERROR* = 0'i32
  AL_VENDOR* = 0xB001'i32
  AL_VERSION* = 0xB002'i32
  AL_RENDERER* = 0xB003'i32
  AL_EXTENSIONS* = 0xB004'i32

  AL_INVERSE_DISTANCE* = 0xD001'i32
  AL_INVERSE_DISTANCE_CLAMPED* = 0xD002'i32
  AL_LINEAR_DISTANCE* = 0xD003'i32
  AL_LINEAR_DISTANCE_CLAMPED* = 0xD004'i32
  AL_EXPONENT_DISTANCE* = 0xD005'i32
  AL_EXPONENT_DISTANCE_CLAMPED* = 0xD006'i32

# OpenAL context, state and listener
proc alcOpenDevice*(devicename: nil cstring): nil ptr ALCdevice
  {.importc, header: AlcHeader, cdecl.}
proc alcCloseDevice*(device: nil ptr ALCdevice): ALCboolean
  {.importc, header: AlcHeader, cdecl.}
proc alcCreateContext*(device: nil ptr ALCdevice;
    attrlist: nil ptr ALCint): nil ptr ALCcontext
  {.importc, header: AlcHeader, cdecl.}
proc alcMakeContextCurrent*(context: nil ptr ALCcontext): ALCboolean
  {.importc, header: AlcHeader, cdecl.}
proc alcDestroyContext*(context: nil ptr ALCcontext)
  {.importc, header: AlcHeader, cdecl.}

proc alGetString*(param: ALenum): nil cstring
  {.importc, header: AlHeader, cdecl.}
proc alGetError*(): ALenum {.importc, header: AlHeader, cdecl.}
proc alIsExtensionPresent*(extname: cstring): ALboolean
  {.importc, header: AlHeader, cdecl.}
proc alGetEnumValue*(ename: cstring): ALenum
  {.importc, header: AlHeader, cdecl.}

proc alListenerf*(param: ALenum; value: ALfloat)
  {.importc, header: AlHeader, cdecl.}
proc alListenerfv*(param: ALenum; values: ptr ALfloat)
  {.importc, header: AlHeader, cdecl.}
proc alDopplerFactor*(value: ALfloat)
  {.importc, header: AlHeader, cdecl.}
proc alSpeedOfSound*(value: ALfloat)
  {.importc, header: AlHeader, cdecl.}
proc alDistanceModel*(value: ALenum)
  {.importc, header: AlHeader, cdecl.}

# OpenAL sources
proc alGenSources*(n: ALsizei; sources: ptr ALuint)
  {.importc, header: AlHeader, cdecl.}
proc alDeleteSources*(n: ALsizei; sources: ptr ALuint)
  {.importc, header: AlHeader, cdecl.}
proc alSourcef*(source: ALuint; param: ALenum; value: ALfloat)
  {.importc, header: AlHeader, cdecl.}
proc alSourcefv*(source: ALuint; param: ALenum; values: ptr ALfloat)
  {.importc, header: AlHeader, cdecl.}
proc alSourcei*(source: ALuint; param: ALenum; value: ALint)
  {.importc, header: AlHeader, cdecl.}
proc alGetSourcei*(source: ALuint; param: ALenum; value: ptr ALint)
  {.importc, header: AlHeader, cdecl.}
proc alSourcePlay*(source: ALuint)
  {.importc, header: AlHeader, cdecl.}
proc alSourcePause*(source: ALuint)
  {.importc, header: AlHeader, cdecl.}
proc alSourceStop*(source: ALuint)
  {.importc, header: AlHeader, cdecl.}

# OpenAL buffers
proc alGenBuffers*(n: ALsizei; buffers: ptr ALuint)
  {.importc, header: AlHeader, cdecl.}
proc alDeleteBuffers*(n: ALsizei; buffers: ptr ALuint)
  {.importc, header: AlHeader, cdecl.}
proc alBufferData*(buffer: ALuint; format: ALenum; data: nil pointer;
    size: ALsizei; freq: ALsizei)
  {.importc, header: AlHeader, cdecl.}
proc alGetBufferi*(buffer: ALuint; param: ALenum; value: ptr ALint)
  {.importc, header: AlHeader, cdecl.}

# Decoders: dr_wav, dr_mp3, dr_flac, stb_vorbis
type
  # The native backend lays these out from here, so no field may be missing
  # before one that is used; `Drwav` is also held by value and needs them all.
  Drwav* {.bycopy, importc: "drwav", header: DrWavHeader.} = object
    onRead, onWrite, onSeek, onTell, pUserData: nil pointer
    allocationCallbacks: array[4, nil pointer]
    container: cint
    fmt: DrwavFmt
    sampleRate*: uint32
    channels*: uint16
    bitsPerSample, translatedFormatTag: uint16
    totalPCMFrameCount*: uint64
    dataChunkDataSize, dataChunkDataPos, bytesRemaining: uint64
    readCursorInPCMFrames, dataChunkDataSizeTargetWrite: uint64
    isSequentialWrite: uint32
    pMetadata: nil pointer
    metadataCount: uint32
    memoryStream: array[3, uint]
    memoryStreamWrite: array[5, uint]
    msadpcm: array[13, int32]
    ima: array[22, int32]
    aiff: array[2, uint8]

  DrwavFmt {.bycopy, importc: "drwav_fmt", header: DrWavHeader.} = object
    formatTag, channels: uint16
    sampleRate, avgBytesPerSec: uint32
    blockAlign, bitsPerSample, extendedSize, validBitsPerSample: uint16
    channelMask: uint32
    subFormat: array[16, uint8]

  DrMp3Config* {.bycopy, importc: "drmp3_config", header: DrMp3Header.} = object
    channels*: uint32
    sampleRate*: uint32

  DrMp3Uint64* {.importc: "drmp3_uint64", header: DrMp3Header.} = uint64

  Drflac* {.bycopy, importc: "drflac", header: DrFlacHeader.} = object
    ## Longer in C; only for use behind a `ptr`.
    onMeta, pUserDataMD: nil pointer
    allocationCallbacks: array[4, nil pointer]
    sampleRate*: uint32
    channels*: uint8
    bitsPerSample: uint8
    maxBlockSizeInPCMFrames: uint16
    totalPCMFrameCount*: uint64

  StbVorbis* {.importc: "stb_vorbis", header: StbVorbisHeader,
      incompleteStruct.} = object

  StbVorbisInfo* {.bycopy, importc: "stb_vorbis_info",
      header: StbVorbisHeader.} = object
    sample_rate*: uint32
    channels*: cint
    setup_memory_required*: uint32
    setup_temp_memory_required*: uint32
    temp_memory_required*: uint32
    max_frame_size*: cint

proc drwav_init_file*(pWav: ptr Drwav; filename: cstring;
    pAllocationCallbacks: nil pointer): uint32
  {.importc, header: DrWavHeader, cdecl.}
proc drwav_read_pcm_frames_s16*(pWav: ptr Drwav; framesToRead: uint64;
    pBufferOut: ptr int16): uint64
  {.importc, header: DrWavHeader, cdecl.}
proc drwav_uninit*(pWav: ptr Drwav): cint
  {.importc, header: DrWavHeader, cdecl.}

proc drmp3_open_file_and_read_pcm_frames_s16*(filePath: cstring;
    pConfig: ptr DrMp3Config; pTotalFrameCount: ptr DrMp3Uint64;
    pAllocationCallbacks: nil pointer): nil ptr int16
  {.importc, header: DrMp3Header, cdecl.}

proc drflac_open_file*(pFileName: cstring;
    pAllocationCallbacks: nil pointer): nil ptr Drflac
  {.importc, header: DrFlacHeader, cdecl.}
proc drflac_close*(pFlac: nil ptr Drflac)
  {.importc, header: DrFlacHeader, cdecl.}
proc drflac_read_pcm_frames_s16*(pFlac: nil ptr Drflac; framesToRead: uint64;
    pBufferOut: ptr int16): uint64
  {.importc, header: DrFlacHeader, cdecl.}

proc stb_vorbis_open_filename*(filename: cstring; error: nil ptr cint;
    alloc: nil pointer): nil ptr StbVorbis
  {.importc, header: StbVorbisHeader, cdecl.}
proc stb_vorbis_open_memory*(data: ptr uint8; len: cint; error: nil ptr cint;
    alloc: nil pointer): nil ptr StbVorbis
  {.importc, header: StbVorbisHeader, cdecl.}
proc stb_vorbis_get_info*(f: nil ptr StbVorbis): StbVorbisInfo
  {.importc, header: StbVorbisHeader, cdecl.}
proc stb_vorbis_close*(f: nil ptr StbVorbis)
  {.importc, header: StbVorbisHeader, cdecl.}
proc stb_vorbis_stream_length_in_samples*(f: nil ptr StbVorbis): cuint
  {.importc, header: StbVorbisHeader, cdecl.}
proc stb_vorbis_get_samples_short_interleaved*(f: nil ptr StbVorbis;
    channels: cint; buffer: ptr int16; num_shorts: cint): cint
  {.importc, header: StbVorbisHeader, cdecl.}
proc stb_vorbis_seek*(f: nil ptr StbVorbis; sample_number: cuint): cint
  {.importc, header: StbVorbisHeader, cdecl.}

proc alLogError(funcName, expr: string; err: ALenum) =
  var fn = funcName
  var ex = expr
  SDL_Log("OpenAL Error at %s (%s)! %s (%u)",
    toCString(fn), toCString(ex), alGetString(err), uint32(err))

template alCheck*(funcName: string; expr: string; body: untyped) =
  body
  when not (defined(release) or defined(danger)):
    let err = alGetError()
    if err != AL_NONE:
      alLogError(funcName, expr, err)
