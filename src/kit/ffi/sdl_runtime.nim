## Raw SDL3 and libc bindings for the layer-1 runtime services: asserts,
## random, byte swapping, threads, timers, message boxes, file dialogs,
## platform queries, backtrace and statvfs.

{.passL: "-lSDL3".}

when defined(release) or defined(danger):
  {.passC: "-DSDL_ASSERT_LEVEL=0".}
else:
  {.passC: "-DSDL_ASSERT_LEVEL=2".}

import kit/ffi/sdl_core

const SdlHeader = "<SDL3/SDL.h>"

# Asserts
proc SDL_assert*(condition: bool) {.importc, header: SdlHeader, cdecl.}
proc SDL_assert_release*(condition: bool) {.importc, header: SdlHeader, cdecl.}

# Random
proc SDL_srand*(seed: uint64) {.importc, header: SdlHeader, cdecl.}
proc SDL_rand*(n: int32): int32 {.importc, header: SdlHeader, cdecl.}
proc SDL_randf*(): float32 {.importc, header: SdlHeader, cdecl.}
proc SDL_rand_bits*(): uint32 {.importc, header: SdlHeader, cdecl.}

# Math
const
  SDL_PI_D* = 3.141592653589793238462643383279502884'f64
  SDL_PI_F* = 3.141592653589793238462643383279502884'f32

proc SDL_sin*(x: float64): float64 {.importc, header: SdlHeader, cdecl.}
proc SDL_cos*(x: float64): float64 {.importc, header: SdlHeader, cdecl.}
proc SDL_sinf*(x: float32): float32 {.importc, header: SdlHeader, cdecl.}
proc SDL_cosf*(x: float32): float32 {.importc, header: SdlHeader, cdecl.}

# Byte order and swaps
when defined(bigEndian):
  const SDL_BYTEORDER_BIG* = true
else:
  const SDL_BYTEORDER_BIG* = false

proc SDL_Swap16*(x: uint16): uint16 {.importc, header: SdlHeader, cdecl.}
proc SDL_Swap32*(x: uint32): uint32 {.importc, header: SdlHeader, cdecl.}
proc SDL_Swap64*(x: uint64): uint64 {.importc, header: SdlHeader, cdecl.}
proc SDL_SwapFloat*(x: float32): float32 {.importc, header: SdlHeader, cdecl.}

# Threads and CPU info
type
  SDL_Thread* {.importc: "SDL_Thread", header: SdlHeader, incompleteStruct.} = object
  SDL_ThreadFunction* = proc (data: pointer): cint {.cdecl.}
  SDL_ThreadID* {.importc: "SDL_ThreadID", header: SdlHeader.} = uint64

proc SDL_CreateThread*(fn: SDL_ThreadFunction; name: cstring; data: pointer):
  nil ptr SDL_Thread {.importc, header: SdlHeader, cdecl.}
proc SDL_WaitThread*(thread: nil ptr SDL_Thread; status: nil ptr cint)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetThreadName*(thread: nil ptr SDL_Thread): nil cstring
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetCurrentThreadID*(): SDL_ThreadID {.importc, header: SdlHeader, cdecl.}
proc SDL_IsMainThread*(): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_CPUPauseInstruction*() {.importc, header: SdlHeader, cdecl.}
proc SDL_GetNumLogicalCPUCores*(): cint {.importc, header: SdlHeader, cdecl.}
proc SDL_GetSystemRAM*(): cint {.importc, header: SdlHeader, cdecl.}

# Timers
type
  SDL_TimerID* {.importc: "SDL_TimerID", header: SdlHeader.} = uint32
  SDL_NSTimerCallback* = proc (userdata: pointer; timerID: SDL_TimerID;
    interval: uint64): uint64 {.cdecl.}

proc SDL_AddTimerNS*(interval: uint64; callback: SDL_NSTimerCallback;
    userdata: pointer): SDL_TimerID {.importc, header: SdlHeader, cdecl.}

# Message boxes
type
  SDL_MessageBoxFlags* {.importc: "SDL_MessageBoxFlags", header: SdlHeader.} = uint32
  SDL_MessageBoxButtonFlags* {.importc: "SDL_MessageBoxButtonFlags",
    header: SdlHeader.} = uint32

  SDL_MessageBoxButtonData* {.bycopy, importc: "SDL_MessageBoxButtonData",
    header: SdlHeader.} = object
    flags*: SDL_MessageBoxButtonFlags
    buttonID*: cint
    text*: nil cstring

  SDL_MessageBoxColorScheme* {.importc: "SDL_MessageBoxColorScheme",
    header: SdlHeader, incompleteStruct.} = object

  SDL_MessageBoxData* {.bycopy, importc: "SDL_MessageBoxData",
    header: SdlHeader.} = object
    flags*: SDL_MessageBoxFlags
    window*: nil ptr SDL_Window
    title*: nil cstring
    message*: nil cstring
    numbuttons*: cint
    buttons*: nil ptr SDL_MessageBoxButtonData
    colorScheme*: nil ptr SDL_MessageBoxColorScheme

const
  SDL_MESSAGEBOX_ERROR* = 0x00000010'u32
  SDL_MESSAGEBOX_WARNING* = 0x00000020'u32
  SDL_MESSAGEBOX_INFORMATION* = 0x00000040'u32
  SDL_MESSAGEBOX_BUTTON_RETURNKEY_DEFAULT* = 0x00000001'u32

proc SDL_ShowMessageBox*(messageboxdata: ptr SDL_MessageBoxData;
    buttonid: ptr cint): bool {.importc, header: SdlHeader, cdecl.}

# File and folder dialogs
type
  SDL_DialogFileFilter* {.bycopy, importc: "SDL_DialogFileFilter",
    header: SdlHeader.} = object
    name*: nil cstring
    pattern*: nil cstring

  SDL_DialogFileList* {.importc: "const char* const*", header: SdlHeader.} = ptr object

  SDL_DialogFileCallback* = proc (userdata: pointer; filelist: SDL_DialogFileList;
    filter: cint) {.cdecl.}

proc SDL_ShowOpenFileDialog*(callback: SDL_DialogFileCallback; userdata: pointer;
    window: nil ptr SDL_Window; filters: nil ptr SDL_DialogFileFilter;
    nfilters: cint; default_location: nil cstring; allow_many: bool)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ShowSaveFileDialog*(callback: SDL_DialogFileCallback; userdata: pointer;
    window: nil ptr SDL_Window; filters: nil ptr SDL_DialogFileFilter;
    nfilters: cint; default_location: nil cstring)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ShowOpenFolderDialog*(callback: SDL_DialogFileCallback; userdata: pointer;
    window: nil ptr SDL_Window; default_location: nil cstring; allow_many: bool)
  {.importc, header: SdlHeader, cdecl.}

# Platform queries
proc SDL_GetPlatform*(): nil cstring {.importc, header: SdlHeader, cdecl.}
proc SDL_OpenURL*(url: cstring): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetPrefPath*(org: cstring; app: cstring): nil pointer
  {.importc, header: SdlHeader, cdecl.}

# libc: backtrace
type
  BacktraceBuffer* = ptr nil pointer
  BacktraceSymbols* = nil ptr UncheckedArray[ptr cchar]

when defined(linux):
  proc backtrace*(buffer: BacktraceBuffer; size: cint): cint
    {.importc, header: "<execinfo.h>", cdecl.}
  proc backtrace_symbols*(buffer: BacktraceBuffer; size: cint): BacktraceSymbols
    {.importc, header: "<execinfo.h>", cdecl.}

proc free*(mem: nil pointer) {.importc, header: "<stdlib.h>", cdecl.}

# libc: filesystem statistics
type
  Statvfs* {.bycopy, importc: "struct statvfs", header: "<sys/statvfs.h>".} = object
    f_bsize*: culong
    f_frsize*: culong
    f_blocks*: culong
    f_bfree*: culong
    f_bavail*: culong
    f_files*: culong
    f_ffree*: culong
    f_favail*: culong
    f_fsid*: culong
    f_flag*: culong
    f_namemax*: culong
    f_type*: cuint
    f_spare*: array[5, cint]

proc statvfs*(path: cstring; buf: ptr Statvfs): cint
  {.importc, header: "<sys/statvfs.h>", cdecl.}
