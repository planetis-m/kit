## Raw SDL3 input bindings that `sdl_core` lacks: keyboard names, cursor,
## gamepad, joystick, haptic and touch. C names are kept; declarations come
## from the installed SDL3 headers.

import kit/ffi/sdl_core

const SdlHeader = "<SDL3/SDL.h>"

type
  SDL_Gamepad* {.importc: "SDL_Gamepad", header: SdlHeader,
      incompleteStruct.} = object
  SDL_Haptic* {.importc: "SDL_Haptic", header: SdlHeader,
      incompleteStruct.} = object
  SDL_Cursor* {.importc: "SDL_Cursor", header: SdlHeader,
      incompleteStruct.} = object

  SDL_HapticID* {.importc: "SDL_HapticID", header: SdlHeader.} = uint32
  SDL_SystemCursor* {.importc: "SDL_SystemCursor", header: SdlHeader.} = uint32
  SDL_GamepadButton* {.importc: "SDL_GamepadButton", header: SdlHeader.} = uint32
  SDL_GamepadAxis* {.importc: "SDL_GamepadAxis", header: SdlHeader.} = uint32

const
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

const
  # Keycodes (SDL_keycode.h)
  SDLK_EXTENDED_MASK* = 0x20000000'u32
  SDLK_SCANCODE_MASK* = 0x40000000'u32
  SDLK_UNKNOWN* = 0x00000000'u32
  SDLK_RETURN* = 0x0000000d'u32
  SDLK_ESCAPE* = 0x0000001b'u32
  SDLK_BACKSPACE* = 0x00000008'u32
  SDLK_TAB* = 0x00000009'u32
  SDLK_SPACE* = 0x00000020'u32
  SDLK_EXCLAIM* = 0x00000021'u32
  SDLK_DBLAPOSTROPHE* = 0x00000022'u32
  SDLK_HASH* = 0x00000023'u32
  SDLK_DOLLAR* = 0x00000024'u32
  SDLK_PERCENT* = 0x00000025'u32
  SDLK_AMPERSAND* = 0x00000026'u32
  SDLK_APOSTROPHE* = 0x00000027'u32
  SDLK_LEFTPAREN* = 0x00000028'u32
  SDLK_RIGHTPAREN* = 0x00000029'u32
  SDLK_ASTERISK* = 0x0000002a'u32
  SDLK_PLUS* = 0x0000002b'u32
  SDLK_COMMA* = 0x0000002c'u32
  SDLK_MINUS* = 0x0000002d'u32
  SDLK_PERIOD* = 0x0000002e'u32
  SDLK_SLASH* = 0x0000002f'u32
  SDLK_0* = 0x00000030'u32
  SDLK_1* = 0x00000031'u32
  SDLK_2* = 0x00000032'u32
  SDLK_3* = 0x00000033'u32
  SDLK_4* = 0x00000034'u32
  SDLK_5* = 0x00000035'u32
  SDLK_6* = 0x00000036'u32
  SDLK_7* = 0x00000037'u32
  SDLK_8* = 0x00000038'u32
  SDLK_9* = 0x00000039'u32
  SDLK_COLON* = 0x0000003a'u32
  SDLK_SEMICOLON* = 0x0000003b'u32
  SDLK_LESS* = 0x0000003c'u32
  SDLK_EQUALS* = 0x0000003d'u32
  SDLK_GREATER* = 0x0000003e'u32
  SDLK_QUESTION* = 0x0000003f'u32
  SDLK_AT* = 0x00000040'u32
  SDLK_LEFTBRACKET* = 0x0000005b'u32
  SDLK_BACKSLASH* = 0x0000005c'u32
  SDLK_RIGHTBRACKET* = 0x0000005d'u32
  SDLK_CARET* = 0x0000005e'u32
  SDLK_UNDERSCORE* = 0x0000005f'u32
  SDLK_GRAVE* = 0x00000060'u32
  SDLK_A* = 0x00000061'u32
  SDLK_B* = 0x00000062'u32
  SDLK_C* = 0x00000063'u32
  SDLK_D* = 0x00000064'u32
  SDLK_E* = 0x00000065'u32
  SDLK_F* = 0x00000066'u32
  SDLK_G* = 0x00000067'u32
  SDLK_H* = 0x00000068'u32
  SDLK_I* = 0x00000069'u32
  SDLK_J* = 0x0000006a'u32
  SDLK_K* = 0x0000006b'u32
  SDLK_L* = 0x0000006c'u32
  SDLK_M* = 0x0000006d'u32
  SDLK_N* = 0x0000006e'u32
  SDLK_O* = 0x0000006f'u32
  SDLK_P* = 0x00000070'u32
  SDLK_Q* = 0x00000071'u32
  SDLK_R* = 0x00000072'u32
  SDLK_S* = 0x00000073'u32
  SDLK_T* = 0x00000074'u32
  SDLK_U* = 0x00000075'u32
  SDLK_V* = 0x00000076'u32
  SDLK_W* = 0x00000077'u32
  SDLK_X* = 0x00000078'u32
  SDLK_Y* = 0x00000079'u32
  SDLK_Z* = 0x0000007a'u32
  SDLK_LEFTBRACE* = 0x0000007b'u32
  SDLK_PIPE* = 0x0000007c'u32
  SDLK_RIGHTBRACE* = 0x0000007d'u32
  SDLK_TILDE* = 0x0000007e'u32
  SDLK_DELETE* = 0x0000007f'u32
  SDLK_PLUSMINUS* = 0x000000b1'u32
  SDLK_CAPSLOCK* = 0x40000039'u32
  SDLK_F1* = 0x4000003a'u32
  SDLK_F2* = 0x4000003b'u32
  SDLK_F3* = 0x4000003c'u32
  SDLK_F4* = 0x4000003d'u32
  SDLK_F5* = 0x4000003e'u32
  SDLK_F6* = 0x4000003f'u32
  SDLK_F7* = 0x40000040'u32
  SDLK_F8* = 0x40000041'u32
  SDLK_F9* = 0x40000042'u32
  SDLK_F10* = 0x40000043'u32
  SDLK_F11* = 0x40000044'u32
  SDLK_F12* = 0x40000045'u32
  SDLK_PRINTSCREEN* = 0x40000046'u32
  SDLK_SCROLLLOCK* = 0x40000047'u32
  SDLK_PAUSE* = 0x40000048'u32
  SDLK_INSERT* = 0x40000049'u32
  SDLK_HOME* = 0x4000004a'u32
  SDLK_PAGEUP* = 0x4000004b'u32
  SDLK_END* = 0x4000004d'u32
  SDLK_PAGEDOWN* = 0x4000004e'u32
  SDLK_RIGHT* = 0x4000004f'u32
  SDLK_LEFT* = 0x40000050'u32
  SDLK_DOWN* = 0x40000051'u32
  SDLK_UP* = 0x40000052'u32
  SDLK_NUMLOCKCLEAR* = 0x40000053'u32
  SDLK_KP_DIVIDE* = 0x40000054'u32
  SDLK_KP_MULTIPLY* = 0x40000055'u32
  SDLK_KP_MINUS* = 0x40000056'u32
  SDLK_KP_PLUS* = 0x40000057'u32
  SDLK_KP_ENTER* = 0x40000058'u32
  SDLK_KP_1* = 0x40000059'u32
  SDLK_KP_2* = 0x4000005a'u32
  SDLK_KP_3* = 0x4000005b'u32
  SDLK_KP_4* = 0x4000005c'u32
  SDLK_KP_5* = 0x4000005d'u32
  SDLK_KP_6* = 0x4000005e'u32
  SDLK_KP_7* = 0x4000005f'u32
  SDLK_KP_8* = 0x40000060'u32
  SDLK_KP_9* = 0x40000061'u32
  SDLK_KP_0* = 0x40000062'u32
  SDLK_KP_PERIOD* = 0x40000063'u32
  SDLK_APPLICATION* = 0x40000065'u32
  SDLK_POWER* = 0x40000066'u32
  SDLK_KP_EQUALS* = 0x40000067'u32
  SDLK_F13* = 0x40000068'u32
  SDLK_F14* = 0x40000069'u32
  SDLK_F15* = 0x4000006a'u32
  SDLK_F16* = 0x4000006b'u32
  SDLK_F17* = 0x4000006c'u32
  SDLK_F18* = 0x4000006d'u32
  SDLK_F19* = 0x4000006e'u32
  SDLK_F20* = 0x4000006f'u32
  SDLK_F21* = 0x40000070'u32
  SDLK_F22* = 0x40000071'u32
  SDLK_F23* = 0x40000072'u32
  SDLK_F24* = 0x40000073'u32
  SDLK_EXECUTE* = 0x40000074'u32
  SDLK_HELP* = 0x40000075'u32
  SDLK_MENU* = 0x40000076'u32
  SDLK_SELECT* = 0x40000077'u32
  SDLK_STOP* = 0x40000078'u32
  SDLK_AGAIN* = 0x40000079'u32
  SDLK_UNDO* = 0x4000007a'u32
  SDLK_CUT* = 0x4000007b'u32
  SDLK_COPY* = 0x4000007c'u32
  SDLK_PASTE* = 0x4000007d'u32
  SDLK_FIND* = 0x4000007e'u32
  SDLK_MUTE* = 0x4000007f'u32
  SDLK_VOLUMEUP* = 0x40000080'u32
  SDLK_VOLUMEDOWN* = 0x40000081'u32
  SDLK_KP_COMMA* = 0x40000085'u32
  SDLK_KP_EQUALSAS400* = 0x40000086'u32
  SDLK_ALTERASE* = 0x40000099'u32
  SDLK_SYSREQ* = 0x4000009a'u32
  SDLK_CANCEL* = 0x4000009b'u32
  SDLK_CLEAR* = 0x4000009c'u32
  SDLK_PRIOR* = 0x4000009d'u32
  SDLK_RETURN2* = 0x4000009e'u32
  SDLK_SEPARATOR* = 0x4000009f'u32
  SDLK_OUT* = 0x400000a0'u32
  SDLK_OPER* = 0x400000a1'u32
  SDLK_CLEARAGAIN* = 0x400000a2'u32
  SDLK_CRSEL* = 0x400000a3'u32
  SDLK_EXSEL* = 0x400000a4'u32
  SDLK_FRONT* = 0x400000a5'u32
  SDLK_KP_00* = 0x400000b0'u32
  SDLK_KP_000* = 0x400000b1'u32
  SDLK_THOUSANDSSEPARATOR* = 0x400000b2'u32
  SDLK_DECIMALSEPARATOR* = 0x400000b3'u32
  SDLK_CURRENCYUNIT* = 0x400000b4'u32
  SDLK_CURRENCYSUBUNIT* = 0x400000b5'u32
  SDLK_KP_LEFTPAREN* = 0x400000b6'u32
  SDLK_KP_RIGHTPAREN* = 0x400000b7'u32
  SDLK_KP_LEFTBRACE* = 0x400000b8'u32
  SDLK_KP_RIGHTBRACE* = 0x400000b9'u32
  SDLK_KP_TAB* = 0x400000ba'u32
  SDLK_KP_BACKSPACE* = 0x400000bb'u32
  SDLK_KP_A* = 0x400000bc'u32
  SDLK_KP_B* = 0x400000bd'u32
  SDLK_KP_C* = 0x400000be'u32
  SDLK_KP_D* = 0x400000bf'u32
  SDLK_KP_E* = 0x400000c0'u32
  SDLK_KP_F* = 0x400000c1'u32
  SDLK_KP_XOR* = 0x400000c2'u32
  SDLK_KP_POWER* = 0x400000c3'u32
  SDLK_KP_PERCENT* = 0x400000c4'u32
  SDLK_KP_LESS* = 0x400000c5'u32
  SDLK_KP_GREATER* = 0x400000c6'u32
  SDLK_KP_AMPERSAND* = 0x400000c7'u32
  SDLK_KP_DBLAMPERSAND* = 0x400000c8'u32
  SDLK_KP_VERTICALBAR* = 0x400000c9'u32
  SDLK_KP_DBLVERTICALBAR* = 0x400000ca'u32
  SDLK_KP_COLON* = 0x400000cb'u32
  SDLK_KP_HASH* = 0x400000cc'u32
  SDLK_KP_SPACE* = 0x400000cd'u32
  SDLK_KP_AT* = 0x400000ce'u32
  SDLK_KP_EXCLAM* = 0x400000cf'u32
  SDLK_KP_MEMSTORE* = 0x400000d0'u32
  SDLK_KP_MEMRECALL* = 0x400000d1'u32
  SDLK_KP_MEMCLEAR* = 0x400000d2'u32
  SDLK_KP_MEMADD* = 0x400000d3'u32
  SDLK_KP_MEMSUBTRACT* = 0x400000d4'u32
  SDLK_KP_MEMMULTIPLY* = 0x400000d5'u32
  SDLK_KP_MEMDIVIDE* = 0x400000d6'u32
  SDLK_KP_PLUSMINUS* = 0x400000d7'u32
  SDLK_KP_CLEAR* = 0x400000d8'u32
  SDLK_KP_CLEARENTRY* = 0x400000d9'u32
  SDLK_KP_BINARY* = 0x400000da'u32
  SDLK_KP_OCTAL* = 0x400000db'u32
  SDLK_KP_DECIMAL* = 0x400000dc'u32
  SDLK_KP_HEXADECIMAL* = 0x400000dd'u32
  SDLK_LCTRL* = 0x400000e0'u32
  SDLK_LSHIFT* = 0x400000e1'u32
  SDLK_LALT* = 0x400000e2'u32
  SDLK_LGUI* = 0x400000e3'u32
  SDLK_RCTRL* = 0x400000e4'u32
  SDLK_RSHIFT* = 0x400000e5'u32
  SDLK_RALT* = 0x400000e6'u32
  SDLK_RGUI* = 0x400000e7'u32
  SDLK_MODE* = 0x40000101'u32
  SDLK_SLEEP* = 0x40000102'u32
  SDLK_WAKE* = 0x40000103'u32
  SDLK_CHANNEL_INCREMENT* = 0x40000104'u32
  SDLK_CHANNEL_DECREMENT* = 0x40000105'u32
  SDLK_MEDIA_PLAY* = 0x40000106'u32
  SDLK_MEDIA_PAUSE* = 0x40000107'u32
  SDLK_MEDIA_RECORD* = 0x40000108'u32
  SDLK_MEDIA_FAST_FORWARD* = 0x40000109'u32
  SDLK_MEDIA_REWIND* = 0x4000010a'u32
  SDLK_MEDIA_NEXT_TRACK* = 0x4000010b'u32
  SDLK_MEDIA_PREVIOUS_TRACK* = 0x4000010c'u32
  SDLK_MEDIA_STOP* = 0x4000010d'u32
  SDLK_MEDIA_EJECT* = 0x4000010e'u32
  SDLK_MEDIA_PLAY_PAUSE* = 0x4000010f'u32
  SDLK_MEDIA_SELECT* = 0x40000110'u32
  SDLK_AC_NEW* = 0x40000111'u32
  SDLK_AC_OPEN* = 0x40000112'u32
  SDLK_AC_CLOSE* = 0x40000113'u32
  SDLK_AC_EXIT* = 0x40000114'u32
  SDLK_AC_SAVE* = 0x40000115'u32
  SDLK_AC_PRINT* = 0x40000116'u32
  SDLK_AC_PROPERTIES* = 0x40000117'u32
  SDLK_AC_SEARCH* = 0x40000118'u32
  SDLK_AC_HOME* = 0x40000119'u32
  SDLK_AC_BACK* = 0x4000011a'u32
  SDLK_AC_FORWARD* = 0x4000011b'u32
  SDLK_AC_STOP* = 0x4000011c'u32
  SDLK_AC_REFRESH* = 0x4000011d'u32
  SDLK_AC_BOOKMARKS* = 0x4000011e'u32
  SDLK_SOFTLEFT* = 0x4000011f'u32
  SDLK_SOFTRIGHT* = 0x40000120'u32
  SDLK_CALL* = 0x40000121'u32
  SDLK_ENDCALL* = 0x40000122'u32
  SDLK_LEFT_TAB* = 0x20000001'u32
  SDLK_LEVEL5_SHIFT* = 0x20000002'u32
  SDLK_MULTI_KEY_COMPOSE* = 0x20000003'u32
  SDLK_LMETA* = 0x20000004'u32
  SDLK_RMETA* = 0x20000005'u32
  SDLK_LHYPER* = 0x20000006'u32
  SDLK_RHYPER* = 0x20000007'u32

  # Mouse buttons (SDL_mouse.h)
  SDL_BUTTON_LEFT* = 1'u32
  SDL_BUTTON_MIDDLE* = 2'u32
  SDL_BUTTON_RIGHT* = 3'u32
  SDL_BUTTON_X1* = 4'u32
  SDL_BUTTON_X2* = 5'u32
  SDL_BUTTON_LMASK* = 1'u32
  SDL_BUTTON_MMASK* = 2'u32
  SDL_BUTTON_RMASK* = 4'u32
  SDL_BUTTON_X1MASK* = 8'u32
  SDL_BUTTON_X2MASK* = 16'u32

proc SDL_BUTTON_MASK*(x: uint32): uint32 {.inline.} =
  result = 1'u32 shl (x - 1'u32)

# Keyboard names
proc SDL_GetScancodeFromName*(name: cstring): SDL_Scancode
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetKeyFromName*(name: cstring): SDL_Keycode
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetScancodeFromKey*(key: SDL_Keycode; modstate: nil ptr SDL_Keymod):
    SDL_Scancode {.importc, header: SdlHeader, cdecl.}

# Events, window coordinates for mouse motion
proc SDL_GetWindowFromEvent*(event: ptr SDL_Event): nil ptr SDL_Window
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowSize*(window: nil ptr SDL_Window; w, h: nil ptr cint): bool
  {.importc, header: SdlHeader, cdecl.}

# Cursor
proc SDL_CreateSystemCursor*(id: SDL_SystemCursor): nil ptr SDL_Cursor
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetCursor*(cursor: nil ptr SDL_Cursor): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ShowCursor*(): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_HideCursor*(): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetWindowRelativeMouseMode*(window: nil ptr SDL_Window;
    enabled: bool): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetWindowRelativeMouseMode*(window: nil ptr SDL_Window): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_CursorVisible*(): bool {.importc, header: SdlHeader, cdecl.}

# Gamepad and joystick
proc SDL_GetGamepads*(count: ptr cint): nil ptr SDL_JoystickID
  {.importc, header: SdlHeader, cdecl.}
proc SDL_OpenGamepad*(instance_id: SDL_JoystickID): nil ptr SDL_Gamepad
  {.importc, header: SdlHeader, cdecl.}
proc SDL_CloseGamepad*(gamepad: nil ptr SDL_Gamepad)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetGamepadID*(gamepad: nil ptr SDL_Gamepad): SDL_JoystickID
  {.importc, header: SdlHeader, cdecl.}
proc SDL_RumbleGamepad*(gamepad: nil ptr SDL_Gamepad;
    low_frequency_rumble, high_frequency_rumble: uint16;
    duration_ms: uint32): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_RumbleGamepadTriggers*(gamepad: nil ptr SDL_Gamepad;
    left_rumble, right_rumble: uint16; duration_ms: uint32): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetJoysticks*(count: ptr cint): nil ptr SDL_JoystickID
  {.importc, header: SdlHeader, cdecl.}

# Haptic
proc SDL_GetHaptics*(count: ptr cint): nil ptr SDL_HapticID
  {.importc, header: SdlHeader, cdecl.}
proc SDL_OpenHaptic*(instance_id: SDL_HapticID): nil ptr SDL_Haptic
  {.importc, header: SdlHeader, cdecl.}
proc SDL_InitHapticRumble*(haptic: nil ptr SDL_Haptic): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_PlayHapticRumble*(haptic: nil ptr SDL_Haptic; strength: float32;
    length: uint32): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_StopHapticRumble*(haptic: nil ptr SDL_Haptic): bool
  {.importc, header: SdlHeader, cdecl.}

# Touch devices
proc SDL_GetTouchDevices*(count: ptr cint): nil ptr SDL_TouchID
  {.importc, header: SdlHeader, cdecl.}
