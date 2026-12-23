## Raw SDL3 core bindings: init, errors, logging, hints, events, main
## callbacks, timing, shared video types, minimal window/renderer and
## filesystem bindings. C names are kept; declarations come from the
## installed SDL3 headers.

{.passL: "-lSDL3".}

const
  SdlHeader = "<SDL3/SDL.h>"
  SdlMainHeader = "<SDL3/SDL_main.h>"

type
  SDL_InitFlags* {.importc: "SDL_InitFlags", header: SdlHeader.} = uint32
  SDL_Time* {.importc: "SDL_Time", header: SdlHeader.} = int64
  SDL_WindowFlags* {.importc: "SDL_WindowFlags", header: SdlHeader.} = uint64
  SDL_PixelFormat* {.importc: "SDL_PixelFormat", header: SdlHeader.} = uint32
  SDL_EventType* {.importc: "SDL_EventType", header: SdlHeader.} = uint32
  SDL_EventAction* {.importc: "SDL_EventAction", header: SdlHeader.} = uint32
  SDL_LogPriority* {.importc: "SDL_LogPriority", header: SdlHeader.} = uint32
  SDL_AppResult* {.importc: "SDL_AppResult", header: SdlHeader.} = uint32
  SDL_PathType* {.importc: "SDL_PathType", header: SdlHeader.} = uint32

  SDL_DisplayID* {.importc: "SDL_DisplayID", header: SdlHeader.} = uint32
  SDL_WindowID* {.importc: "SDL_WindowID", header: SdlHeader.} = uint32
  SDL_KeyboardID* {.importc: "SDL_KeyboardID", header: SdlHeader.} = uint32
  SDL_MouseID* {.importc: "SDL_MouseID", header: SdlHeader.} = uint32
  SDL_MouseButtonFlags* {.importc: "SDL_MouseButtonFlags", header: SdlHeader.} = uint32
  SDL_MouseWheelDirection* {.importc: "SDL_MouseWheelDirection", header: SdlHeader.} = uint32
  SDL_JoystickID* {.importc: "SDL_JoystickID", header: SdlHeader.} = uint32
  SDL_TouchID* {.importc: "SDL_TouchID", header: SdlHeader.} = uint64
  SDL_FingerID* {.importc: "SDL_FingerID", header: SdlHeader.} = uint64
  SDL_Keycode* {.importc: "SDL_Keycode", header: SdlHeader.} = uint32
  SDL_Scancode* {.importc: "SDL_Scancode", header: SdlHeader.} = uint32
  SDL_Keymod* {.importc: "SDL_Keymod", header: SdlHeader.} = uint16

# GAP: the log callback's `const char *` parameter uses SDL_ConstCString
# rather than cstring, because Nimony emits cstring as NC8* (unsigned char*),
# which C rejects as an incompatible function-pointer target for `const char*`.
type
  SDL_ConstCString* {.importc: "const char*", header: SdlHeader.} = ptr object
  SDL_Argv* = ptr UncheckedArray[ptr cchar]

type
  SDL_Window* {.importc: "SDL_Window", header: SdlHeader, incompleteStruct.} = object
  SDL_Renderer* {.importc: "SDL_Renderer", header: SdlHeader, incompleteStruct.} = object
  WindowPtr = nil ptr SDL_Window
  RendererPtr = nil ptr SDL_Renderer

  SDL_Texture* {.bycopy, importc: "SDL_Texture", header: SdlHeader.} = object
    format*: SDL_PixelFormat
    w*, h*: cint
    refcount*: cint

  SDL_Surface* {.bycopy, importc: "SDL_Surface", header: SdlHeader.} = object
    flags*: uint32
    format*: SDL_PixelFormat
    w*, h*, pitch*: cint
    pixels*: nil pointer
    refcount*: cint
    reserved: nil pointer

  SDL_Point* {.bycopy, importc: "SDL_Point", header: SdlHeader.} = object
    x*, y*: cint

  SDL_FPoint* {.bycopy, importc: "SDL_FPoint", header: SdlHeader.} = object
    x*, y*: float32

  SDL_Rect* {.bycopy, importc: "SDL_Rect", header: SdlHeader.} = object
    x*, y*, w*, h*: cint

  SDL_FRect* {.bycopy, importc: "SDL_FRect", header: SdlHeader.} = object
    x*, y*, w*, h*: float32

  SDL_Color* {.bycopy, importc: "SDL_Color", header: SdlHeader.} = object
    r*, g*, b*, a*: uint8

  SDL_FColor* {.bycopy, importc: "SDL_FColor", header: SdlHeader.} = object
    r*, g*, b*, a*: float32

  SDL_PathInfo* {.bycopy, importc: "SDL_PathInfo", header: SdlHeader.} = object
    `type`*: SDL_PathType
    size*: uint64
    create_time*: SDL_Time
    modify_time*: SDL_Time
    access_time*: SDL_Time

type
  SDL_CommonEvent* {.bycopy, importc: "SDL_CommonEvent", header: SdlHeader.} = object
    `type`*: uint32
    reserved*: uint32
    timestamp*: uint64

  SDL_DisplayEvent* {.bycopy, importc: "SDL_DisplayEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    displayID*: SDL_DisplayID
    data1*, data2*: int32

  SDL_WindowEvent* {.bycopy, importc: "SDL_WindowEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    windowID*: SDL_WindowID
    data1*, data2*: int32

  SDL_KeyboardDeviceEvent* {.bycopy, importc: "SDL_KeyboardDeviceEvent",
      header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    which*: SDL_KeyboardID

  SDL_KeyboardEvent* {.bycopy, importc: "SDL_KeyboardEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    windowID*: SDL_WindowID
    which*: SDL_KeyboardID
    scancode*: SDL_Scancode
    key*: SDL_Keycode
    `mod`*: SDL_Keymod
    raw*: uint16
    down*, repeat*: bool

  SDL_TextEditingEvent* {.bycopy, importc: "SDL_TextEditingEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    windowID*: SDL_WindowID
    text*: nil cstring
    start*, length*: int32

  SDL_TextInputEvent* {.bycopy, importc: "SDL_TextInputEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    windowID*: SDL_WindowID
    text*: nil cstring

  SDL_MouseDeviceEvent* {.bycopy, importc: "SDL_MouseDeviceEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    which*: SDL_MouseID

  SDL_MouseMotionEvent* {.bycopy, importc: "SDL_MouseMotionEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    windowID*: SDL_WindowID
    which*: SDL_MouseID
    state*: SDL_MouseButtonFlags
    x*, y*, xrel*, yrel*: float32

  SDL_MouseButtonEvent* {.bycopy, importc: "SDL_MouseButtonEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    windowID*: SDL_WindowID
    which*: SDL_MouseID
    button*: uint8
    down*: bool
    clicks*: uint8
    padding*: uint8
    x*, y*: float32

  SDL_MouseWheelEvent* {.bycopy, importc: "SDL_MouseWheelEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    windowID*: SDL_WindowID
    which*: SDL_MouseID
    x*, y*: float32
    direction*: SDL_MouseWheelDirection
    mouse_x*, mouse_y*: float32
    integer_x*, integer_y*: int32

  SDL_JoyDeviceEvent* {.bycopy, importc: "SDL_JoyDeviceEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    which*: SDL_JoystickID

  SDL_GamepadDeviceEvent* {.bycopy, importc: "SDL_GamepadDeviceEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    which*: SDL_JoystickID

  SDL_GamepadAxisEvent* {.bycopy, importc: "SDL_GamepadAxisEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    which*: SDL_JoystickID
    axis*: uint8
    padding1*, padding2*, padding3*: uint8
    value*: int16
    padding4*: uint16

  SDL_GamepadButtonEvent* {.bycopy, importc: "SDL_GamepadButtonEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    which*: SDL_JoystickID
    button*: uint8
    down*: bool
    padding1*, padding2*: uint8

  SDL_GamepadTouchpadEvent* {.bycopy, importc: "SDL_GamepadTouchpadEvent",
      header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    which*: SDL_JoystickID
    touchpad*, finger*: int32
    x*, y*, pressure*: float32

  SDL_GamepadSensorEvent* {.bycopy, importc: "SDL_GamepadSensorEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    which*: SDL_JoystickID
    sensor*: int32
    data*: array[3, float32]
    sensor_timestamp*: uint64

  SDL_TouchFingerEvent* {.bycopy, importc: "SDL_TouchFingerEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    touchID*: SDL_TouchID
    fingerID*: SDL_FingerID
    x*, y*, dx*, dy*, pressure*: float32
    windowID*: SDL_WindowID

  SDL_PinchFingerEvent* {.bycopy, importc: "SDL_PinchFingerEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    scale*: float32
    windowID*: SDL_WindowID

  SDL_DropEvent* {.bycopy, importc: "SDL_DropEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64
    windowID*: SDL_WindowID
    x*, y*: float32
    source*, data*: nil cstring

  SDL_QuitEvent* {.bycopy, importc: "SDL_QuitEvent", header: SdlHeader.} = object
    `type`*: SDL_EventType
    reserved*: uint32
    timestamp*: uint64

  SDL_UserEvent* {.bycopy, importc: "SDL_UserEvent", header: SdlHeader.} = object
    `type`*: uint32
    reserved*: uint32
    timestamp*: uint64
    windowID*: SDL_WindowID
    code*: int32
    data1*, data2*: nil pointer

  SDL_Event* {.importc: "SDL_Event", header: SdlHeader, union.} = object
    `type`*: uint32
    common*: SDL_CommonEvent
    display*: SDL_DisplayEvent
    window*: SDL_WindowEvent
    kdevice*: SDL_KeyboardDeviceEvent
    key*: SDL_KeyboardEvent
    edit*: SDL_TextEditingEvent
    text*: SDL_TextInputEvent
    mdevice*: SDL_MouseDeviceEvent
    motion*: SDL_MouseMotionEvent
    button*: SDL_MouseButtonEvent
    wheel*: SDL_MouseWheelEvent
    jdevice*: SDL_JoyDeviceEvent
    gdevice*: SDL_GamepadDeviceEvent
    gaxis*: SDL_GamepadAxisEvent
    gbutton*: SDL_GamepadButtonEvent
    gtouchpad*: SDL_GamepadTouchpadEvent
    gsensor*: SDL_GamepadSensorEvent
    tfinger*: SDL_TouchFingerEvent
    pinch*: SDL_PinchFingerEvent
    drop*: SDL_DropEvent
    quit*: SDL_QuitEvent
    user*: SDL_UserEvent
    padding: array[128, uint8]   ## SDL writes all of it

type
  SDL_LogOutputFunction* = proc (userdata: nil pointer; category: cint;
    priority: SDL_LogPriority; message: SDL_ConstCString) {.cdecl.}
  SDL_AppInit_func* = proc (appstate: ptr pointer; argc: cint;
    argv: SDL_Argv): SDL_AppResult {.cdecl.}
  SDL_AppIterate_func* = proc (appstate: nil pointer): SDL_AppResult {.cdecl.}
  SDL_AppEvent_func* = proc (appstate: nil pointer;
    event: ptr SDL_Event): SDL_AppResult {.cdecl.}
  SDL_AppQuit_func* = proc (appstate: nil pointer; result: SDL_AppResult) {.cdecl.}

const
  SDL_INIT_AUDIO* = 0x00000010'u32
  SDL_INIT_VIDEO* = 0x00000020'u32
  SDL_INIT_JOYSTICK* = 0x00000200'u32
  SDL_INIT_HAPTIC* = 0x00001000'u32
  SDL_INIT_GAMEPAD* = 0x00002000'u32
  SDL_INIT_EVENTS* = 0x00004000'u32
  SDL_INIT_SENSOR* = 0x00008000'u32
  SDL_INIT_CAMERA* = 0x00010000'u32

  SDL_LOG_PRIORITY_INVALID* = 0'u32
  SDL_LOG_PRIORITY_TRACE* = 1'u32
  SDL_LOG_PRIORITY_VERBOSE* = 2'u32
  SDL_LOG_PRIORITY_DEBUG* = 3'u32
  SDL_LOG_PRIORITY_INFO* = 4'u32
  SDL_LOG_PRIORITY_WARN* = 5'u32
  SDL_LOG_PRIORITY_ERROR* = 6'u32
  SDL_LOG_PRIORITY_CRITICAL* = 7'u32
  SDL_LOG_PRIORITY_COUNT* = 8'u32

  SDL_APP_CONTINUE* = 0'u32
  SDL_APP_SUCCESS* = 1'u32
  SDL_APP_FAILURE* = 2'u32

  SDL_ADDEVENT* = 0'u32
  SDL_PEEKEVENT* = 1'u32
  SDL_GETEVENT* = 2'u32

  SDL_PATHTYPE_NONE* = 0'u32
  SDL_PATHTYPE_FILE* = 1'u32
  SDL_PATHTYPE_DIRECTORY* = 2'u32
  SDL_PATHTYPE_OTHER* = 3'u32

  SDL_PIXELFORMAT_UNKNOWN* = 0x00000000'u32
  SDL_PIXELFORMAT_RGB24* = 0x17101803'u32
  SDL_PIXELFORMAT_NV12* = 0x3231564e'u32
  SDL_PIXELFORMAT_YUY2* = 0x32595559'u32

  SDL_HINT_VIDEO_DRIVER* = "SDL_VIDEO_DRIVER"
  SDL_HINT_NO_SIGNAL_HANDLERS* = "SDL_NO_SIGNAL_HANDLERS"
  SDL_HINT_QUIT_ON_LAST_WINDOW_CLOSE* = "SDL_QUIT_ON_LAST_WINDOW_CLOSE"

  SDL_PROP_APP_METADATA_NAME_STRING* = "SDL.app.metadata.name"
  SDL_PROP_APP_METADATA_VERSION_STRING* = "SDL.app.metadata.version"
  SDL_PROP_APP_METADATA_IDENTIFIER_STRING* = "SDL.app.metadata.identifier"
  SDL_PROP_APP_METADATA_CREATOR_STRING* = "SDL.app.metadata.creator"
  SDL_PROP_APP_METADATA_COPYRIGHT_STRING* = "SDL.app.metadata.copyright"
  SDL_PROP_APP_METADATA_URL_STRING* = "SDL.app.metadata.url"
  SDL_PROP_APP_METADATA_TYPE_STRING* = "SDL.app.metadata.type"

when defined(bigEndian):
  const SDL_PIXELFORMAT_RGBA32* = 0x16462004'u32
else:
  const SDL_PIXELFORMAT_RGBA32* = 0x16762004'u32

const
  SDL_EVENT_FIRST* = 0x0'u32
  SDL_EVENT_QUIT* = 0x100'u32
  SDL_EVENT_TERMINATING* = 0x101'u32
  SDL_EVENT_LOW_MEMORY* = 0x102'u32
  SDL_EVENT_WILL_ENTER_BACKGROUND* = 0x103'u32
  SDL_EVENT_DID_ENTER_BACKGROUND* = 0x104'u32
  SDL_EVENT_WILL_ENTER_FOREGROUND* = 0x105'u32
  SDL_EVENT_DID_ENTER_FOREGROUND* = 0x106'u32
  SDL_EVENT_LOCALE_CHANGED* = 0x107'u32
  SDL_EVENT_SYSTEM_THEME_CHANGED* = 0x108'u32
  SDL_EVENT_DISPLAY_ORIENTATION* = 0x151'u32
  SDL_EVENT_DISPLAY_ADDED* = 0x152'u32
  SDL_EVENT_DISPLAY_REMOVED* = 0x153'u32
  SDL_EVENT_DISPLAY_MOVED* = 0x154'u32
  SDL_EVENT_DISPLAY_DESKTOP_MODE_CHANGED* = 0x155'u32
  SDL_EVENT_DISPLAY_CURRENT_MODE_CHANGED* = 0x156'u32
  SDL_EVENT_DISPLAY_CONTENT_SCALE_CHANGED* = 0x157'u32
  SDL_EVENT_DISPLAY_USABLE_BOUNDS_CHANGED* = 0x158'u32
  SDL_EVENT_DISPLAY_FIRST* = 0x151'u32
  SDL_EVENT_DISPLAY_LAST* = 0x158'u32
  SDL_EVENT_WINDOW_SHOWN* = 0x202'u32
  SDL_EVENT_WINDOW_HIDDEN* = 0x203'u32
  SDL_EVENT_WINDOW_EXPOSED* = 0x204'u32
  SDL_EVENT_WINDOW_MOVED* = 0x205'u32
  SDL_EVENT_WINDOW_RESIZED* = 0x206'u32
  SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED* = 0x207'u32
  SDL_EVENT_WINDOW_METAL_VIEW_RESIZED* = 0x208'u32
  SDL_EVENT_WINDOW_MINIMIZED* = 0x209'u32
  SDL_EVENT_WINDOW_MAXIMIZED* = 0x20a'u32
  SDL_EVENT_WINDOW_RESTORED* = 0x20b'u32
  SDL_EVENT_WINDOW_MOUSE_ENTER* = 0x20c'u32
  SDL_EVENT_WINDOW_MOUSE_LEAVE* = 0x20d'u32
  SDL_EVENT_WINDOW_FOCUS_GAINED* = 0x20e'u32
  SDL_EVENT_WINDOW_FOCUS_LOST* = 0x20f'u32
  SDL_EVENT_WINDOW_CLOSE_REQUESTED* = 0x210'u32
  SDL_EVENT_WINDOW_HIT_TEST* = 0x211'u32
  SDL_EVENT_WINDOW_ICCPROF_CHANGED* = 0x212'u32
  SDL_EVENT_WINDOW_DISPLAY_CHANGED* = 0x213'u32
  SDL_EVENT_WINDOW_DISPLAY_SCALE_CHANGED* = 0x214'u32
  SDL_EVENT_WINDOW_SAFE_AREA_CHANGED* = 0x215'u32
  SDL_EVENT_WINDOW_OCCLUDED* = 0x216'u32
  SDL_EVENT_WINDOW_ENTER_FULLSCREEN* = 0x217'u32
  SDL_EVENT_WINDOW_LEAVE_FULLSCREEN* = 0x218'u32
  SDL_EVENT_WINDOW_DESTROYED* = 0x219'u32
  SDL_EVENT_WINDOW_HDR_STATE_CHANGED* = 0x21a'u32
  SDL_EVENT_WINDOW_FIRST* = 0x202'u32
  SDL_EVENT_WINDOW_LAST* = 0x21a'u32
  SDL_EVENT_KEY_DOWN* = 0x300'u32
  SDL_EVENT_KEY_UP* = 0x301'u32
  SDL_EVENT_TEXT_EDITING* = 0x302'u32
  SDL_EVENT_TEXT_INPUT* = 0x303'u32
  SDL_EVENT_KEYMAP_CHANGED* = 0x304'u32
  SDL_EVENT_KEYBOARD_ADDED* = 0x305'u32
  SDL_EVENT_KEYBOARD_REMOVED* = 0x306'u32
  SDL_EVENT_TEXT_EDITING_CANDIDATES* = 0x307'u32
  SDL_EVENT_SCREEN_KEYBOARD_SHOWN* = 0x308'u32
  SDL_EVENT_SCREEN_KEYBOARD_HIDDEN* = 0x309'u32
  SDL_EVENT_MOUSE_MOTION* = 0x400'u32
  SDL_EVENT_MOUSE_BUTTON_DOWN* = 0x401'u32
  SDL_EVENT_MOUSE_BUTTON_UP* = 0x402'u32
  SDL_EVENT_MOUSE_WHEEL* = 0x403'u32
  SDL_EVENT_MOUSE_ADDED* = 0x404'u32
  SDL_EVENT_MOUSE_REMOVED* = 0x405'u32
  SDL_EVENT_JOYSTICK_AXIS_MOTION* = 0x600'u32
  SDL_EVENT_JOYSTICK_BALL_MOTION* = 0x601'u32
  SDL_EVENT_JOYSTICK_HAT_MOTION* = 0x602'u32
  SDL_EVENT_JOYSTICK_BUTTON_DOWN* = 0x603'u32
  SDL_EVENT_JOYSTICK_BUTTON_UP* = 0x604'u32
  SDL_EVENT_JOYSTICK_ADDED* = 0x605'u32
  SDL_EVENT_JOYSTICK_REMOVED* = 0x606'u32
  SDL_EVENT_JOYSTICK_BATTERY_UPDATED* = 0x607'u32
  SDL_EVENT_JOYSTICK_UPDATE_COMPLETE* = 0x608'u32
  SDL_EVENT_GAMEPAD_AXIS_MOTION* = 0x650'u32
  SDL_EVENT_GAMEPAD_BUTTON_DOWN* = 0x651'u32
  SDL_EVENT_GAMEPAD_BUTTON_UP* = 0x652'u32
  SDL_EVENT_GAMEPAD_ADDED* = 0x653'u32
  SDL_EVENT_GAMEPAD_REMOVED* = 0x654'u32
  SDL_EVENT_GAMEPAD_REMAPPED* = 0x655'u32
  SDL_EVENT_GAMEPAD_TOUCHPAD_DOWN* = 0x656'u32
  SDL_EVENT_GAMEPAD_TOUCHPAD_MOTION* = 0x657'u32
  SDL_EVENT_GAMEPAD_TOUCHPAD_UP* = 0x658'u32
  SDL_EVENT_GAMEPAD_SENSOR_UPDATE* = 0x659'u32
  SDL_EVENT_GAMEPAD_UPDATE_COMPLETE* = 0x65a'u32
  SDL_EVENT_GAMEPAD_STEAM_HANDLE_UPDATED* = 0x65b'u32
  SDL_EVENT_FINGER_DOWN* = 0x700'u32
  SDL_EVENT_FINGER_UP* = 0x701'u32
  SDL_EVENT_FINGER_MOTION* = 0x702'u32
  SDL_EVENT_FINGER_CANCELED* = 0x703'u32
  SDL_EVENT_PINCH_BEGIN* = 0x710'u32
  SDL_EVENT_PINCH_UPDATE* = 0x711'u32
  SDL_EVENT_PINCH_END* = 0x712'u32
  SDL_EVENT_CLIPBOARD_UPDATE* = 0x900'u32
  SDL_EVENT_DROP_FILE* = 0x1000'u32
  SDL_EVENT_DROP_TEXT* = 0x1001'u32
  SDL_EVENT_DROP_BEGIN* = 0x1002'u32
  SDL_EVENT_DROP_COMPLETE* = 0x1003'u32
  SDL_EVENT_DROP_POSITION* = 0x1004'u32
  SDL_EVENT_AUDIO_DEVICE_ADDED* = 0x1100'u32
  SDL_EVENT_AUDIO_DEVICE_REMOVED* = 0x1101'u32
  SDL_EVENT_AUDIO_DEVICE_FORMAT_CHANGED* = 0x1102'u32
  SDL_EVENT_SENSOR_UPDATE* = 0x1200'u32
  SDL_EVENT_PEN_PROXIMITY_IN* = 0x1300'u32
  SDL_EVENT_PEN_PROXIMITY_OUT* = 0x1301'u32
  SDL_EVENT_PEN_DOWN* = 0x1302'u32
  SDL_EVENT_PEN_UP* = 0x1303'u32
  SDL_EVENT_PEN_BUTTON_DOWN* = 0x1304'u32
  SDL_EVENT_PEN_BUTTON_UP* = 0x1305'u32
  SDL_EVENT_PEN_MOTION* = 0x1306'u32
  SDL_EVENT_PEN_AXIS* = 0x1307'u32
  SDL_EVENT_CAMERA_DEVICE_ADDED* = 0x1400'u32
  SDL_EVENT_CAMERA_DEVICE_REMOVED* = 0x1401'u32
  SDL_EVENT_CAMERA_DEVICE_APPROVED* = 0x1402'u32
  SDL_EVENT_CAMERA_DEVICE_DENIED* = 0x1403'u32
  SDL_EVENT_RENDER_TARGETS_RESET* = 0x2000'u32
  SDL_EVENT_RENDER_DEVICE_RESET* = 0x2001'u32
  SDL_EVENT_RENDER_DEVICE_LOST* = 0x2002'u32
  SDL_EVENT_PRIVATE0* = 0x4000'u32
  SDL_EVENT_PRIVATE1* = 0x4001'u32
  SDL_EVENT_PRIVATE2* = 0x4002'u32
  SDL_EVENT_PRIVATE3* = 0x4003'u32
  SDL_EVENT_POLL_SENTINEL* = 0x7f00'u32
  SDL_EVENT_USER* = 0x8000'u32
  SDL_EVENT_LAST* = 0xffff'u32
  SDL_EVENT_ENUM_PADDING* = 0x7fffffff'u32

const
  SDL_WINDOW_FULLSCREEN* = 0x0000000000000001'u64
  SDL_WINDOW_OPENGL* = 0x0000000000000002'u64
  SDL_WINDOW_OCCLUDED* = 0x0000000000000004'u64
  SDL_WINDOW_HIDDEN* = 0x0000000000000008'u64
  SDL_WINDOW_BORDERLESS* = 0x0000000000000010'u64
  SDL_WINDOW_RESIZABLE* = 0x0000000000000020'u64
  SDL_WINDOW_MINIMIZED* = 0x0000000000000040'u64
  SDL_WINDOW_MAXIMIZED* = 0x0000000000000080'u64
  SDL_WINDOW_MOUSE_GRABBED* = 0x0000000000000100'u64
  SDL_WINDOW_INPUT_FOCUS* = 0x0000000000000200'u64
  SDL_WINDOW_MOUSE_FOCUS* = 0x0000000000000400'u64
  SDL_WINDOW_EXTERNAL* = 0x0000000000000800'u64
  SDL_WINDOW_MODAL* = 0x0000000000001000'u64
  SDL_WINDOW_HIGH_PIXEL_DENSITY* = 0x0000000000002000'u64
  SDL_WINDOW_MOUSE_CAPTURE* = 0x0000000000004000'u64
  SDL_WINDOW_MOUSE_RELATIVE_MODE* = 0x0000000000008000'u64
  SDL_WINDOW_ALWAYS_ON_TOP* = 0x0000000000010000'u64
  SDL_WINDOW_UTILITY* = 0x0000000000020000'u64
  SDL_WINDOW_TOOLTIP* = 0x0000000000040000'u64
  SDL_WINDOW_POPUP_MENU* = 0x0000000000080000'u64
  SDL_WINDOW_KEYBOARD_GRABBED* = 0x0000000000100000'u64
  SDL_WINDOW_FILL_DOCUMENT* = 0x0000000000200000'u64
  SDL_WINDOW_VULKAN* = 0x0000000010000000'u64
  SDL_WINDOW_METAL* = 0x0000000020000000'u64
  SDL_WINDOW_TRANSPARENT* = 0x0000000040000000'u64
  SDL_WINDOW_NOT_FOCUSABLE* = 0x0000000080000000'u64

# Init, errors and memory
proc SDL_Init*(flags: SDL_InitFlags): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_InitSubSystem*(flags: SDL_InitFlags): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_QuitSubSystem*(flags: SDL_InitFlags) {.importc, header: SdlHeader, cdecl.}
proc SDL_WasInit*(flags: SDL_InitFlags): SDL_InitFlags {.importc, header: SdlHeader, cdecl.}
proc SDL_Quit*() {.importc, header: SdlHeader, cdecl.}
proc SDL_GetError*(): nil cstring {.importc, header: SdlHeader, cdecl.}
proc SDL_SetError*(fmt: cstring): bool {.importc, header: SdlHeader, cdecl, varargs, discardable.}
proc SDL_ClearError*(): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_free*(mem: nil pointer) {.importc, header: SdlHeader, cdecl.}

# Logging
proc SDL_Log*(fmt: cstring) {.importc, header: SdlHeader, cdecl, varargs.}
proc SDL_LogMessage*(category: cint; priority: SDL_LogPriority; fmt: cstring)
  {.importc, header: SdlHeader, cdecl, varargs.}
proc SDL_SetLogOutputFunction*(callback: SDL_LogOutputFunction; userdata: nil pointer)
  {.importc, header: SdlHeader, cdecl.}

# Hints and metadata
proc SDL_SetHint*(name, value: cstring): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetHint*(name: cstring): nil cstring {.importc, header: SdlHeader, cdecl.}
proc SDL_SetAppMetadata*(appname, appversion, appidentifier: cstring): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetAppMetadataProperty*(name, value: cstring): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetAppMetadataProperty*(name: cstring): nil cstring
  {.importc, header: SdlHeader, cdecl.}

# Events
proc SDL_PumpEvents*() {.importc, header: SdlHeader, cdecl.}
proc SDL_PeepEvents*(events: nil ptr SDL_Event; numevents: cint; action: SDL_EventAction;
    minType, maxType: uint32): cint {.importc, header: SdlHeader, cdecl.}
proc SDL_PollEvent*(event: nil ptr SDL_Event): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_PushEvent*(event: ptr SDL_Event): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_RegisterEvents*(numevents: cint): uint32 {.importc, header: SdlHeader, cdecl.}

# Main callbacks
proc SDL_EnterAppMainCallbacks*(argc: cint; argv: SDL_Argv;
    appinit: SDL_AppInit_func; appiter: SDL_AppIterate_func;
    appevent: SDL_AppEvent_func; appquit: SDL_AppQuit_func): cint
  {.importc, header: SdlMainHeader, cdecl.}

# Time
proc SDL_GetTicksNS*(): uint64 {.importc, header: SdlHeader, cdecl.}
proc SDL_GetPerformanceCounter*(): uint64 {.importc, header: SdlHeader, cdecl.}
proc SDL_GetPerformanceFrequency*(): uint64 {.importc, header: SdlHeader, cdecl.}
proc SDL_Delay*(ms: uint32) {.importc, header: SdlHeader, cdecl.}
proc SDL_DelayNS*(ns: uint64) {.importc, header: SdlHeader, cdecl.}
proc SDL_DelayPrecise*(ns: uint64) {.importc, header: SdlHeader, cdecl.}
proc SDL_GetCurrentTime*(ticks: ptr SDL_Time): bool {.importc, header: SdlHeader, cdecl.}

# Minimal window and renderer
proc SDL_CreateWindowAndRenderer*(title: cstring; width, height: cint;
    window_flags: SDL_WindowFlags; window: ptr WindowPtr; renderer: ptr RendererPtr): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_DestroyRenderer*(renderer: nil ptr SDL_Renderer) {.importc, header: SdlHeader, cdecl.}
proc SDL_DestroyWindow*(window: nil ptr SDL_Window) {.importc, header: SdlHeader, cdecl.}
proc SDL_SetRenderDrawColor*(renderer: nil ptr SDL_Renderer;
    r, g, b, a: uint8): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderClear*(renderer: nil ptr SDL_Renderer): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_RenderPresent*(renderer: nil ptr SDL_Renderer): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_DestroySurface*(surface: nil ptr SDL_Surface) {.importc, header: SdlHeader, cdecl.}

# Minimal filesystem
proc SDL_GetPathInfo*(path: cstring; info: ptr SDL_PathInfo): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_LoadFile*(file: cstring; datasize: nil ptr csize_t): nil pointer
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SaveFile*(file: cstring; data: nil pointer; datasize: csize_t): bool
  {.importc, header: SdlHeader, cdecl.}
