## Raw SDL3 input bindings that `sdl_core` lacks: keyboard names, cursor,
## gamepad, joystick, haptic and touch. C names are kept; declarations come
## from the installed SDL3 headers.

import kit/ffi/sdl_core

const sdlHeader = "<SDL3/SDL.h>"

type
  SDL_Gamepad* {.importc: "SDL_Gamepad", header: sdlHeader,
      incompleteStruct.} = object
  SDL_Haptic* {.importc: "SDL_Haptic", header: sdlHeader,
      incompleteStruct.} = object
  SDL_Cursor* {.importc: "SDL_Cursor", header: sdlHeader,
      incompleteStruct.} = object

  SDL_HapticID* {.importc: "SDL_HapticID", header: sdlHeader.} = uint32
  SDL_SystemCursor* {.importc: "SDL_SystemCursor", header: sdlHeader.} = uint32
  SDL_GamepadButton* {.importc: "SDL_GamepadButton", header: sdlHeader.} = uint32
  SDL_GamepadAxis* {.importc: "SDL_GamepadAxis", header: sdlHeader.} = uint32

const
  SDLK_UNKNOWN* = 0'u32
  SDL_SCANCODE_UNKNOWN* = 0'u32

  SDL_GAMEPAD_BUTTON_SOUTH* = 0'u32
  SDL_GAMEPAD_BUTTON_EAST* = 1'u32
  SDL_GAMEPAD_BUTTON_WEST* = 2'u32
  SDL_GAMEPAD_BUTTON_NORTH* = 3'u32
  SDL_GAMEPAD_BUTTON_BACK* = 4'u32
  SDL_GAMEPAD_BUTTON_GUIDE* = 5'u32
  SDL_GAMEPAD_BUTTON_START* = 6'u32
  SDL_GAMEPAD_BUTTON_LEFT_STICK* = 7'u32
  SDL_GAMEPAD_BUTTON_RIGHT_STICK* = 8'u32
  SDL_GAMEPAD_BUTTON_LEFT_SHOULDER* = 9'u32
  SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER* = 10'u32
  SDL_GAMEPAD_BUTTON_DPAD_UP* = 11'u32
  SDL_GAMEPAD_BUTTON_DPAD_DOWN* = 12'u32
  SDL_GAMEPAD_BUTTON_DPAD_LEFT* = 13'u32
  SDL_GAMEPAD_BUTTON_DPAD_RIGHT* = 14'u32

  SDL_GAMEPAD_AXIS_LEFTX* = 0'u32
  SDL_GAMEPAD_AXIS_LEFTY* = 1'u32
  SDL_GAMEPAD_AXIS_RIGHTX* = 2'u32
  SDL_GAMEPAD_AXIS_RIGHTY* = 3'u32
  SDL_GAMEPAD_AXIS_LEFT_TRIGGER* = 4'u32
  SDL_GAMEPAD_AXIS_RIGHT_TRIGGER* = 5'u32

  SDL_SYSTEM_CURSOR_DEFAULT* = 0'u32
  SDL_SYSTEM_CURSOR_TEXT* = 1'u32
  SDL_SYSTEM_CURSOR_WAIT* = 2'u32
  SDL_SYSTEM_CURSOR_CROSSHAIR* = 3'u32
  SDL_SYSTEM_CURSOR_PROGRESS* = 4'u32
  SDL_SYSTEM_CURSOR_NWSE_RESIZE* = 5'u32
  SDL_SYSTEM_CURSOR_NESW_RESIZE* = 6'u32
  SDL_SYSTEM_CURSOR_EW_RESIZE* = 7'u32
  SDL_SYSTEM_CURSOR_NS_RESIZE* = 8'u32
  SDL_SYSTEM_CURSOR_MOVE* = 9'u32
  SDL_SYSTEM_CURSOR_NOT_ALLOWED* = 10'u32
  SDL_SYSTEM_CURSOR_POINTER* = 11'u32
  SDL_SYSTEM_CURSOR_NW_RESIZE* = 12'u32
  SDL_SYSTEM_CURSOR_N_RESIZE* = 13'u32
  SDL_SYSTEM_CURSOR_NE_RESIZE* = 14'u32
  SDL_SYSTEM_CURSOR_E_RESIZE* = 15'u32
  SDL_SYSTEM_CURSOR_SE_RESIZE* = 16'u32
  SDL_SYSTEM_CURSOR_S_RESIZE* = 17'u32
  SDL_SYSTEM_CURSOR_SW_RESIZE* = 18'u32
  SDL_SYSTEM_CURSOR_W_RESIZE* = 19'u32
  SDL_SYSTEM_CURSOR_COUNT* = 20'u32

# Keyboard names
proc SDL_GetScancodeFromName*(name: cstring): SDL_Scancode
  {.importc, header: sdlHeader, cdecl.}
proc SDL_GetKeyFromName*(name: cstring): SDL_Keycode
  {.importc, header: sdlHeader, cdecl.}
proc SDL_GetScancodeFromKey*(key: SDL_Keycode; modstate: nil ptr SDL_Keymod):
    SDL_Scancode {.importc, header: sdlHeader, cdecl.}

# Events, window coordinates for mouse motion
proc SDL_GetWindowFromEvent*(event: ptr SDL_Event): nil ptr SDL_Window
  {.importc, header: sdlHeader, cdecl.}
proc SDL_GetWindowSize*(window: nil ptr SDL_Window; w, h: nil ptr cint): bool
  {.importc, header: sdlHeader, cdecl.}

# Cursor
proc SDL_CreateSystemCursor*(id: SDL_SystemCursor): nil ptr SDL_Cursor
  {.importc, header: sdlHeader, cdecl.}
proc SDL_SetCursor*(cursor: nil ptr SDL_Cursor): bool
  {.importc, header: sdlHeader, cdecl.}
proc SDL_ShowCursor*(): bool {.importc, header: sdlHeader, cdecl.}
proc SDL_HideCursor*(): bool {.importc, header: sdlHeader, cdecl.}
proc SDL_SetWindowRelativeMouseMode*(window: nil ptr SDL_Window;
    enabled: bool): bool {.importc, header: sdlHeader, cdecl.}
proc SDL_GetWindowRelativeMouseMode*(window: nil ptr SDL_Window): bool
  {.importc, header: sdlHeader, cdecl.}
proc SDL_CursorVisible*(): bool {.importc, header: sdlHeader, cdecl.}

# Gamepad and joystick
proc SDL_GetGamepads*(count: ptr cint): nil ptr SDL_JoystickID
  {.importc, header: sdlHeader, cdecl.}
proc SDL_OpenGamepad*(instance_id: SDL_JoystickID): nil ptr SDL_Gamepad
  {.importc, header: sdlHeader, cdecl.}
proc SDL_CloseGamepad*(gamepad: nil ptr SDL_Gamepad)
  {.importc, header: sdlHeader, cdecl.}
proc SDL_GetGamepadID*(gamepad: nil ptr SDL_Gamepad): SDL_JoystickID
  {.importc, header: sdlHeader, cdecl.}
proc SDL_RumbleGamepad*(gamepad: nil ptr SDL_Gamepad;
    low_frequency_rumble, high_frequency_rumble: uint16;
    duration_ms: uint32): bool {.importc, header: sdlHeader, cdecl.}
proc SDL_RumbleGamepadTriggers*(gamepad: nil ptr SDL_Gamepad;
    left_rumble, right_rumble: uint16; duration_ms: uint32): bool
  {.importc, header: sdlHeader, cdecl.}
proc SDL_GetJoysticks*(count: ptr cint): nil ptr SDL_JoystickID
  {.importc, header: sdlHeader, cdecl.}

# Haptic
proc SDL_GetHaptics*(count: ptr cint): nil ptr SDL_HapticID
  {.importc, header: sdlHeader, cdecl.}
proc SDL_OpenHaptic*(instance_id: SDL_HapticID): nil ptr SDL_Haptic
  {.importc, header: sdlHeader, cdecl.}
proc SDL_InitHapticRumble*(haptic: nil ptr SDL_Haptic): bool
  {.importc, header: sdlHeader, cdecl.}
proc SDL_PlayHapticRumble*(haptic: nil ptr SDL_Haptic; strength: float32;
    length: uint32): bool {.importc, header: sdlHeader, cdecl.}
proc SDL_StopHapticRumble*(haptic: nil ptr SDL_Haptic): bool
  {.importc, header: sdlHeader, cdecl.}

# Touch devices
proc SDL_GetTouchDevices*(count: ptr cint): nil ptr SDL_TouchID
  {.importc, header: sdlHeader, cdecl.}
