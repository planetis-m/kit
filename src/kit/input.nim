## Input service: keyboard, mouse, gamepad, touch, gestures and device
## rumble from KIT's `kits/kit.io/kit.input.h` without its Lua parts. The
## engine state lives in `kit/private/inputstate`.

import std/[paths, times]
import kit/ffi/[sdl_core, sdl_gesture, sdl_input]
import kit/[types, window]
import kit/private/[inputstate, sdllog]

{.feature: "assumeSync".}

type
  Key* {.pure.} = enum
    A = 4, B = 5, C = 6, D = 7,
    E = 8, F = 9, G = 10, H = 11,
    I = 12, J = 13, K = 14, L = 15,
    M = 16, N = 17, O = 18, P = 19,
    Q = 20, R = 21, S = 22, T = 23,
    U = 24, V = 25, W = 26, X = 27,
    Y = 28, Z = 29, Digit1 = 30, Digit2 = 31,
    Digit3 = 32, Digit4 = 33, Digit5 = 34, Digit6 = 35,
    Digit7 = 36, Digit8 = 37, Digit9 = 38, Digit0 = 39,
    Return = 40, Escape = 41, Backspace = 42, Tab = 43,
    Space = 44, Minus = 45, Equals = 46, LeftBracket = 47,
    RightBracket = 48, Backslash = 49, NonUsHash = 50, Semicolon = 51,
    Apostrophe = 52, Grave = 53, Comma = 54, Period = 55,
    Slash = 56, CapsLock = 57, F1 = 58, F2 = 59,
    F3 = 60, F4 = 61, F5 = 62, F6 = 63,
    F7 = 64, F8 = 65, F9 = 66, F10 = 67,
    F11 = 68, F12 = 69, PrintScreen = 70, ScrollLock = 71,
    Pause = 72, Insert = 73, Home = 74, PageUp = 75,
    Delete = 76, End = 77, PageDown = 78, Right = 79,
    Left = 80, Down = 81, Up = 82, NumLockClear = 83,
    KpDivide = 84, KpMultiply = 85, KpMinus = 86, KpPlus = 87,
    KpEnter = 88, Kp1 = 89, Kp2 = 90, Kp3 = 91,
    Kp4 = 92, Kp5 = 93, Kp6 = 94, Kp7 = 95,
    Kp8 = 96, Kp9 = 97, Kp0 = 98, KpPeriod = 99,
    NonUsBackslash = 100, Application = 101, Power = 102, KpEquals = 103,
    F13 = 104, F14 = 105, F15 = 106, F16 = 107,
    F17 = 108, F18 = 109, F19 = 110, F20 = 111,
    F21 = 112, F22 = 113, F23 = 114, F24 = 115,
    Execute = 116, Help = 117, Menu = 118, Select = 119,
    Stop = 120, Again = 121, Undo = 122, Cut = 123,
    Copy = 124, Paste = 125, Find = 126, Mute = 127,
    VolumeUp = 128, VolumeDown = 129, KpComma = 133, KpEqualsAs400 = 134,
    International1 = 135, International2 = 136, International3 = 137, International4 = 138,
    International5 = 139, International6 = 140, International7 = 141, International8 = 142,
    International9 = 143, Lang1 = 144, Lang2 = 145, Lang3 = 146,
    Lang4 = 147, Lang5 = 148, Lang6 = 149, Lang7 = 150,
    Lang8 = 151, Lang9 = 152, AltErase = 153, SysReq = 154,
    Cancel = 155, Clear = 156, Prior = 157, Return2 = 158,
    Separator = 159, Out = 160, Oper = 161, ClearAgain = 162,
    CrSel = 163, ExSel = 164, Front = 165, Kp00 = 176,
    Kp000 = 177, ThousandsSeparator = 178, DecimalSeparator = 179, CurrencyUnit = 180,
    CurrencySubUnit = 181, KpLeftParen = 182, KpRightParen = 183, KpLeftBrace = 184,
    KpRightBrace = 185, KpTab = 186, KpBackspace = 187, KpA = 188,
    KpB = 189, KpC = 190, KpD = 191, KpE = 192,
    KpF = 193, KpXor = 194, KpPower = 195, KpPercent = 196,
    KpLess = 197, KpGreater = 198, KpAmpersand = 199, KpDblAmpersand = 200,
    KpVerticalBar = 201, KpDblVerticalBar = 202, KpColon = 203, KpHash = 204,
    KpSpace = 205, KpAt = 206, KpExclam = 207, KpMemStore = 208,
    KpMemRecall = 209, KpMemClear = 210, KpMemAdd = 211, KpMemSubtract = 212,
    KpMemMultiply = 213, KpMemDivide = 214, KpPlusMinus = 215, KpClear = 216,
    KpClearEntry = 217, KpBinary = 218, KpOctal = 219, KpDecimal = 220,
    KpHexadecimal = 221, LeftCtrl = 224, LeftShift = 225, LeftAlt = 226,
    LeftGui = 227, RightCtrl = 228, RightShift = 229, RightAlt = 230,
    RightGui = 231, Mode = 257, Sleep = 258, Wake = 259,
    ChannelIncrement = 260, ChannelDecrement = 261, MediaPlay = 262, MediaPause = 263,
    MediaRecord = 264, MediaFastForward = 265, MediaRewind = 266, MediaNextTrack = 267,
    MediaPreviousTrack = 268, MediaStop = 269, MediaEject = 270, MediaPlayPause = 271,
    MediaSelect = 272, AcNew = 273, AcOpen = 274, AcClose = 275,
    AcExit = 276, AcSave = 277, AcPrint = 278, AcProperties = 279,
    AcSearch = 280, AcHome = 281, AcBack = 282, AcForward = 283,
    AcStop = 284, AcRefresh = 285, AcBookmarks = 286, SoftLeft = 287,
    SoftRight = 288, Call = 289, EndCall = 290,
  MouseButton* {.pure.} = enum
    Left = 0, Middle = 1, Right = 2, X1 = 3, X2 = 4
  GamepadButton* {.pure.} = enum
    South = 0, East, West, North, Back, Guide, Start,
    L3, R3, L1, R1, Up, Down, Left, Right
  GamepadAxis* {.pure.} = enum
    LeftX = 0, LeftY, RightX, RightY, LeftTrigger, RightTrigger
  Gamepad* = object
    id*: int
  Touch* = object
    id*: int
    position*, delta*: Vec2  ## normalized 0..1; delta since last frame
    pressure*: float32
  Cursor* {.pure.} = enum
    ## SDL system cursors; ordinals equal SDL_SystemCursor, plus Hidden.
    Hidden = -1
    Default = 0
    Text = 1
    Wait = 2
    Crosshair = 3
    Progress = 4
    NwseResize = 5
    NeswResize = 6
    EwResize = 7
    NsResize = 8
    Move = 9
    NotAllowed = 10
    Pointer = 11
    NwResize = 12
    NResize = 13
    NeResize = 14
    EResize = 15
    SeResize = 16
    SResize = 17
    SwResize = 18
    WResize = 19

const
  MouseXSlot = 8
  MouseYSlot = 9
  MouseWheelSlot = 10
  SystemCursorCount = int(SDL_SYSTEM_CURSOR_COUNT)

var mouseLast: Cursor = Cursor.Default
var mouseCursors: array[SystemCursorCount, nil ptr SDL_Cursor] =
  default(array[SystemCursorCount, nil ptr SDL_Cursor])
var mouseCursorsCreated = false
var haptic: nil ptr SDL_Haptic = nil

# ---------------------------------------------------------------------------
# keyboard

proc keyDown*(k: Key): bool =
  result = stateDown(keyboardState(ord(k))[])

proc keyUp*(k: Key): bool =
  result = stateUp(keyboardState(ord(k))[])

proc keyHeld*(k: Key): bool =
  result = stateHeld(keyboardState(ord(k))[])

proc keyTapped*(k: Key): bool =
  result = stateTapped(keyboardState(ord(k))[])

proc keyRepeat*(k: Key; frames: int): bool =
  result = stateRepeat(keyboardState(ord(k))[], frames)

proc anyKey*(): bool =
  result = keyboardAny()

# ---------------------------------------------------------------------------
# mouse

proc mouseDown*(m: MouseButton): bool =
  result = stateDown(mouseState(ord(m))[])

proc mouseUp*(m: MouseButton): bool =
  result = stateUp(mouseState(ord(m))[])

proc mouseHeld*(m: MouseButton): bool =
  result = stateHeld(mouseState(ord(m))[])

proc mouseTapped*(m: MouseButton): bool =
  result = stateTapped(mouseState(ord(m))[])

proc mouseRepeat*(m: MouseButton; frames: int): bool =
  result = stateRepeat(mouseState(ord(m))[], frames)

proc anyMouse*(): bool =
  result = mouseAny()

proc mousePosition*(): Vec2 =
  result = vec2(stateRead(mouseState(MouseXSlot)[]),
    stateRead(mouseState(MouseYSlot)[]))

proc mouseDelta*(): Vec2 =
  result = vec2(stateDelta(mouseState(MouseXSlot)[]),
    stateDelta(mouseState(MouseYSlot)[]))

proc mouseWheel*(): float32 =
  result = stateRead(mouseState(MouseWheelSlot)[])

proc mouseCursor*(): Cursor =
  result = mouseLast

proc mouseCursor*(shape: Cursor) =
  if shape != mouseLast:
    if not mouseCursorsCreated:
      mouseCursorsCreated = true
      for i in 0 ..< SystemCursorCount:
        mouseCursors[i] = SDL_CreateSystemCursor(SDL_SystemCursor(i))
    if shape == Hidden:
      discard SDL_SetWindowRelativeMouseMode(windowHandle(), true)
      discard SDL_HideCursor()
    else:
      discard SDL_SetCursor(mouseCursors[int(ord(shape))])
      discard SDL_SetWindowRelativeMouseMode(windowHandle(), false)
      discard SDL_ShowCursor()
  mouseLast = shape

# ---------------------------------------------------------------------------
# gamepad

proc gamepad*(i: int): Gamepad {.inline.} =
  result = Gamepad(id: i)

proc gamepadButtonState(pad: Gamepad; b: GamepadButton): nil ptr InputState =
  result = gamepadState(pad.id, ord(b))

proc gamepadAxisState(pad: Gamepad; a: GamepadAxis): nil ptr InputState =
  result = gamepadState(pad.id, GamepadAxisOfs + ord(a))

proc connected*(pad: Gamepad): bool =
  result = gamepadIsConnected(pad.id)

proc down*(pad: Gamepad; b: GamepadButton): bool =
  let s = gamepadButtonState(pad, b)
  if s != nil:
    result = stateDown(s[])
  else:
    result = false

proc up*(pad: Gamepad; b: GamepadButton): bool =
  let s = gamepadButtonState(pad, b)
  if s != nil:
    result = stateUp(s[])
  else:
    result = false

proc held*(pad: Gamepad; b: GamepadButton): bool =
  let s = gamepadButtonState(pad, b)
  if s != nil:
    result = stateHeld(s[])
  else:
    result = false

proc tapped*(pad: Gamepad; b: GamepadButton): bool =
  let s = gamepadButtonState(pad, b)
  if s != nil:
    result = stateTapped(s[])
  else:
    result = false

proc repeat*(pad: Gamepad; b: GamepadButton; frames: int): bool =
  let s = gamepadButtonState(pad, b)
  if s != nil:
    result = stateRepeat(s[], frames)
  else:
    result = false

proc any*(pad: Gamepad): bool =
  result = gamepadAny(pad.id)

proc axis*(pad: Gamepad; a: GamepadAxis): float32 =
  let s = gamepadAxisState(pad, a)
  if s != nil:
    result = stateRead(s[])
  else:
    result = 0

proc axisDelta*(pad: Gamepad; a: GamepadAxis): float32 =
  let s = gamepadAxisState(pad, a)
  if s != nil:
    result = stateDelta(s[])
  else:
    result = 0

proc rumble*(pad: Gamepad; lo, hi: float32; duration: Duration): bool =
  let handler = gamepadHandler(pad.id)
  if handler == nil:
    result = false
  else:
    result = SDL_RumbleGamepad(handler,
      uint16(lo * 65535), uint16(hi * 65535),
      uint32(inMilliseconds(duration)))

proc rumbleTriggers*(pad: Gamepad; l, r: float32;
    duration: Duration): bool =
  let handler = gamepadHandler(pad.id)
  if handler == nil:
    result = false
  else:
    result = SDL_RumbleGamepadTriggers(handler,
      uint16(l * 65535), uint16(r * 65535),
      uint32(inMilliseconds(duration)))

# ---------------------------------------------------------------------------
# device rumble

proc hapticInit() =
  if haptic == nil:
    var count = cint(0)
    let ids = SDL_GetHaptics(addr count)
    if ids != nil and count > 0:
      let arr = cast[ptr UncheckedArray[SDL_HapticID]](ids)
      haptic = SDL_OpenHaptic(arr[0])
      if haptic != nil:
        discard SDL_InitHapticRumble(haptic)
      SDL_free(ids)

proc rumbleDevice*(amount: float32; duration: Duration): bool =
  hapticInit()
  let ms = inMilliseconds(duration)
  if haptic == nil:
    result = false
  elif amount <= 0 or ms == 0:
    result = SDL_StopHapticRumble(haptic)
  else:
    result = SDL_PlayHapticRumble(haptic, amount, uint32(ms))

# ---------------------------------------------------------------------------
# touch

proc touches*(): seq[Touch] =
  result = @[]
  for i in 0 ..< InputMaxFingers:
    let f = fingerAt(i)
    if f != nil and (f[].active or f[].wasActive or
        (f[].used and f[].downFrame == inputFrameNumber() and
         f[].upFrame == inputFrameNumber())):
      result.add Touch(id: i, position: vec2(f[].x, f[].y),
        delta: vec2(f[].x - f[].px, f[].y - f[].py), pressure: f[].pressure)

proc touchDown*(t: Touch): bool =
  let f = fingerAt(t.id)
  if f != nil and f[].active and not f[].wasActive:
    result = true
  else:
    result = false

proc touchUp*(t: Touch): bool =
  let f = fingerAt(t.id)
  if f != nil and not f[].active and f[].wasActive:
    result = true
  else:
    result = false

proc touchHeld*(t: Touch): bool =
  let f = fingerAt(t.id)
  if f != nil and f[].active and f[].wasActive:
    result = true
  else:
    result = false

proc touchTapped*(t: Touch): bool =
  let f = fingerAt(t.id)
  if f != nil and not f[].active and f[].wasActive and
      f[].upFrame == inputFrameNumber() and f[].downFrame >= 0:
    result = true
  else:
    result = false

proc pinchDelta*(): float32 =
  result = touchPinchDelta()

proc rotationDelta*(): float32 =
  result = touchRotateDelta()

# ---------------------------------------------------------------------------
# gestures

proc gestureRecord*(name: string): bool =
  # KIT ignores Gesture_RecordGesture's result and always reports success.
  if Gesture_RecordGesture(high(SDL_TouchID)) != 0:
    beginDollarRecord(name)
    result = true
  else:
    result = false

proc gestureSave*(file: Path) {.raises.} =
  ## Saves every recorded gesture template. Raises `IOError` when the file
  ## can't be written or there is nothing to save.
  var fileName = $file
  let rw = SDL_IOFromFile(toCString(fileName), "wb")
  if rw == nil:
    sdlFail(IOError, "gestureSave: " & $SDL_GetError())
  let ok = Gesture_SaveAllDollarTemplates(rw)
  discard SDL_CloseIO(rw)
  if ok == 0:
    sdlFail(IOError, "gestureSave: " & fileName & ": " & $SDL_GetError())

proc gestureOpen*(file: Path) {.raises.} =
  ## Loads gesture templates for every touch device. Raises `IOError` when
  ## the file can't be read or holds no valid templates.
  var fileName = $file
  # KIT's -1 for all touches becomes high(SDL_TouchID) with the unsigned
  # SDL3 touch id, so the vendored loader never finds a touch.
  var ids = gestureTouches()
  var count = cint(0)
  let devices = SDL_GetTouchDevices(addr count)
  if devices != nil:
    let arr = cast[ptr UncheckedArray[SDL_TouchID]](devices)
    for i in 0 ..< int(count):
      var seen = false
      for existing in ids:
        if existing == arr[i]:
          seen = true
      if not seen:
        ids.add arr[i]
    SDL_free(cast[nil pointer](devices))
  var loaded = 0
  for id in ids:
    let rw = SDL_IOFromFile(toCString(fileName), "rb")
    if rw == nil:
      sdlFail(IOError, "gestureOpen: " & $SDL_GetError())
    let n = Gesture_LoadDollarTemplates(id, rw)
    discard SDL_CloseIO(rw)
    if n > 0:
      loaded += int(n)
  if loaded == 0:
    sdlFail(IOError, "gestureOpen: " & fileName & ": no templates loaded")

proc gestureScore*(name: string): float32 =
  result = takeDollarScore(name)

proc swipeUp*(): bool =
  let g = inputGestureState()
  let v = g[].swipeUp
  g[].swipeUp = false
  result = v

proc swipeDown*(): bool =
  let g = inputGestureState()
  let v = g[].swipeDown
  g[].swipeDown = false
  result = v

proc swipeLeft*(): bool =
  let g = inputGestureState()
  let v = g[].swipeLeft
  g[].swipeLeft = false
  result = v

proc swipeRight*(): bool =
  let g = inputGestureState()
  let v = g[].swipeRight
  g[].swipeRight = false
  result = v

proc gestureTap*(fingers: int): bool =
  let g = inputGestureState()
  if (fingers == 1 and g[].tap1) or (fingers == 2 and g[].tap2):
    result = true
  else:
    result = false

proc gestureDoubleTap*(fingers: int): bool =
  let g = inputGestureState()
  if (fingers == 1 and g[].dtap1) or (fingers == 2 and g[].dtap2):
    result = true
  else:
    result = false
