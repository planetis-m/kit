## Raw SDL3 audio bindings: sample formats, and one stream that plays on its own
## device, fed by a callback on SDL's audio thread. `kit/audio` uses only the
## formats; the stream is for programs that mix their own sound.

import kit/ffi/sdl_core # links SDL3

const SdlHeader = "<SDL3/SDL.h>"

type
  SDL_AudioFormat* {.importc: "SDL_AudioFormat", header: SdlHeader.} = uint32
  SDL_AudioSpec* {.bycopy, importc: "SDL_AudioSpec", header: SdlHeader.} = object
    format*: SDL_AudioFormat
    channels*, freq*: cint

const
  SDL_AUDIO_U8* = 0x0008'u32

when defined(bigEndian):
  const
    SDL_AUDIO_S16* = 0x9010'u32
    SDL_AUDIO_S32* = 0x9020'u32
    SDL_AUDIO_F32* = 0x9120'u32
else:
  const
    SDL_AUDIO_S16* = 0x8010'u32
    SDL_AUDIO_S32* = 0x8020'u32
    SDL_AUDIO_F32* = 0x8120'u32

type
  SDL_AudioDeviceID* {.importc: "SDL_AudioDeviceID", header: SdlHeader.} = uint32
  SDL_AudioStream* {.importc: "SDL_AudioStream", header: SdlHeader, incompleteStruct.} = object
  SDL_AudioStreamCallback* = proc (userdata: nil pointer; stream: ptr SDL_AudioStream;
    additionalAmount, totalAmount: cint) {.cdecl.}

const
  SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK* = 0xFFFFFFFF'u32

proc SDL_OpenAudioDeviceStream*(devid: SDL_AudioDeviceID; spec: ptr SDL_AudioSpec;
    callback: SDL_AudioStreamCallback; userdata: nil pointer): nil ptr SDL_AudioStream
  {.importc, header: SdlHeader, cdecl.}
  ## The stream starts paused. `callback` runs on SDL's audio thread, where
  ## Nimony's heap isn't set up: it must not allocate or free, or has to call
  ## `nimAllocThreadInit()` once before it does.
proc SDL_ResumeAudioStreamDevice*(stream: ptr SDL_AudioStream): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_PauseAudioStreamDevice*(stream: ptr SDL_AudioStream): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_PutAudioStreamData*(stream: ptr SDL_AudioStream; buf: pointer; len: cint): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_DestroyAudioStream*(stream: ptr SDL_AudioStream)
  {.importc, header: SdlHeader, cdecl.}
  ## Also closes the device that `SDL_OpenAudioDeviceStream` opened for it, and
  ## waits for a callback that is running.
