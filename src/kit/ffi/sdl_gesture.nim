## SDL gesture library: the vendored `3rd_sdl_gesture.h` is compiled from
## `c/sdl_gesture.c` with `SDL_GESTURE_IMPLEMENTATION`, not ported. The header
## and its event structs are bound here; `sdl_gesture.c` also exposes the
## file-static `GestureProcessEvent` that KIT's input pump calls.

import kit/ffi/sdl_core
import kit/ffi/vendor

const SdlHeader = "<SDL3/SDL.h>"

# -idirafter keeps the system SDL3 headers first; KIT's 3rd/ also carries a
# vendored SDL3 copy and is only needed for headers the system lacks.
{.compile("c/sdl_gesture.c", "-idirafter " & KitDir & "/3rd").}

type
  SDL_IOStream* {.importc: "SDL_IOStream", header: SdlHeader,
      incompleteStruct.} = object

  Gesture_ID* = int64

  # Event layouts from the vendored header. They are read by casting an
  # SDL_Event pointer, as KIT does, so no importc header is attached (the
  # vendored header requires SDL.h to have been included first).
  Gesture_MultiGestureEvent* {.bycopy.} = object
    `type`*: uint32
    reserved*: uint32
    timestamp*: uint64
    touchID*: SDL_TouchID
    dTheta*, dDist*, x*, y*: float32
    numFingers*: uint16
    padding*: uint16

  Gesture_DollarGestureEvent* {.bycopy.} = object
    `type`*: uint32
    reserved*: uint32
    timestamp*: uint64
    touchID*: SDL_TouchID
    gestureId*: Gesture_ID
    numFingers*: uint32
    error*, x*, y*: float32

const
  GESTURE_DOLLARGESTURE* = 0x800'u32
  GESTURE_DOLLARRECORD* = 0x801'u32
  GESTURE_MULTIGESTURE* = 0x802'u32

# The vendored C header provides these symbols from c/sdl_gesture.c. Nimony
# emits the C declarations from the importc pragmas.
proc Gesture_Init*(): cint {.importc, cdecl.}
proc Gesture_Quit*() {.importc, cdecl.}
proc Gesture_RecordGesture*(touchID: SDL_TouchID): cint {.importc, cdecl.}
proc Gesture_SaveAllDollarTemplates*(dst: nil ptr SDL_IOStream): cint
  {.importc, cdecl.}
proc Gesture_SaveDollarTemplate*(gestureId: Gesture_ID;
    dst: nil ptr SDL_IOStream): cint {.importc, cdecl.}
proc Gesture_LoadDollarTemplates*(touchID: SDL_TouchID;
    src: nil ptr SDL_IOStream): cint {.importc, cdecl.}
proc Kit_GestureProcessEvent*(e: ptr SDL_Event) {.importc, cdecl.}

# SDL IOStream, used by gesture.save/load as in KIT
proc SDL_IOFromFile*(file, mode: cstring): nil ptr SDL_IOStream
  {.importc, header: SdlHeader, cdecl.}
proc SDL_CloseIO*(context: nil ptr SDL_IOStream): bool
  {.importc, header: SdlHeader, cdecl.}
