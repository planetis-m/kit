## Raw input state, input identifier enums, event pumping and frame advance,
## ported from KIT's `kits/kit.io/kit.input.h` without its Lua parts. The
## sibling service modules (`keyboard`, `mouse`, `gamepad`, `rumble`, `touch`,
## `gesture`) read this state through the exported helpers below.

import std/[strutils, monotimes]
import kit/ffi/[sdl_core, sdl_input, sdl_gesture]

{.feature: "assumeSync".}

const
  InputMaxKeys* = 512
  InputMaxGp* = 128       # [0..31] buttons, [32+] axes
  InputMaxMs* = 16        # [0..7] buttons, [8]x [9]y [10]wheel
  InputMaxFingers* = 10
  GamepadAxisOfs* = 32
  InputMaxGamepads* = 4
  InputMaxDollar = 32
  InputSwipeVel*: float32 = 0.15
  InputDtapMs* = 300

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
  MouseInput* {.pure.} = enum
    Left = 0, Middle = 1, Right = 2, X1 = 3, X2 = 4, X = 8, Y = 9, Wheel = 10
  GamepadInput* {.pure.} = enum
    South = 0, East, West, North, Back, Guide, Start,
    L3, R3, L1, R1, Up, Down, Left, Right,
    LX = 32, LY, RX, RY, L2, R2

  InputState* = object
    now*, prev*: float32
    downFrame*, upFrame*: int

  Finger* = object
    x*, y*, px*, py*, pressure*: float32
    downFrame*, upFrame*: int
    active*, wasActive*: bool
    sdlId*: SDL_FingerID

  GestureState* = object
    lastTapMs*: float32
    swipeUp*, swipeDown*, swipeLeft*, swipeRight*: bool
    tap1*, tap2*, dtap1*, dtap2*: bool

  Dollar = object
    name: string
    id: Gesture_ID
    score: float32

# ---------------------------------------------------------------------------
# state storage

var keyboards: array[InputMaxKeys, InputState] =
  default(array[InputMaxKeys, InputState])
var gamepads: array[InputMaxGamepads, array[InputMaxGp, InputState]] =
  default(array[InputMaxGamepads, array[InputMaxGp, InputState]])
var mice: array[InputMaxMs, InputState] =
  default(array[InputMaxMs, InputState])
var fingers: array[InputMaxFingers, Finger] =
  default(array[InputMaxFingers, Finger])
var fingersCount = 0
var inputPinchDelta: float32 = 0
var inputRotateDelta: float32 = 0
# KIT starts last_tap_ms at 0, so its first tap within 300 ms counts as a
# double tap; -1 means no previous tap.
var inputGest: GestureState = GestureState(lastTapMs: -1)
var frameNo = 0
var gamepadConn: array[InputMaxGamepads, bool] =
  default(array[InputMaxGamepads, bool])
var gamepadHandlers: array[InputMaxGamepads, nil ptr SDL_Gamepad] =
  default(array[InputMaxGamepads, nil ptr SDL_Gamepad])

var dollars: array[InputMaxDollar, Dollar] =
  default(array[InputMaxDollar, Dollar])
var dollarCount = 0
var dollarRecording = false
var dollarRecName = ""

var inputInitialized = false
let inputStartNs = getMonoTime().ticks
var gestureTouchIds: seq[SDL_TouchID] = @[]

# ---------------------------------------------------------------------------
# generic state accessors

func stateRead*(s: InputState): float32 =
  result = s.now

func stateDelta*(s: InputState): float32 =
  result = s.now - s.prev

func stateUp*(s: InputState): float32 =
  if s.now == 0 and s.prev != 0:
    result = 1
  else:
    result = 0

func stateDown*(s: InputState): float32 =
  if s.now != 0 and s.prev == 0:
    result = 1
  else:
    result = 0

func stateIdle*(s: InputState): float32 =
  if s.now == 0 and s.prev == 0:
    result = 1
  else:
    result = 0

func stateHeld*(s: InputState): float32 =
  if s.now != 0:
    result = 1
  else:
    result = 0

func stateTapped*(s: InputState): float32 =
  if s.now == 0 and s.prev != 0 and s.downFrame >= 0 and
      s.upFrame >= s.downFrame:
    result = 1
  else:
    result = 0

proc stateRepeat*(s: InputState; delayFrames: int): float32 =
  if s.now == 0:
    result = 0
  else:
    let hf = frameNo - s.downFrame
    if hf >= delayFrames and hf mod 4 == 0:
      result = 1
    else:
      result = 0

# ---------------------------------------------------------------------------
# state access used by the sibling service modules

proc keyboardAny*(): float32 =
  result = 0
  for i in 0 ..< InputMaxKeys:
    if keyboards[i].now != 0:
      result = 1
      break

proc mouseAny*(): float32 =
  result = 0
  for i in 0 ..< 5:
    if mice[i].now != 0:
      result = 1
      break

proc gamepadAny*(gid: int): float32 =
  result = 0
  if gid >= 0 and gid < InputMaxGamepads:
    for i in 0 ..< InputMaxGp:
      if gamepads[gid][i].now != 0:
        result = 1
        break

proc keyboardState*(k: Key): ptr InputState =
  result = addr keyboards[int(k)]

proc mouseState*(m: MouseInput): ptr InputState =
  result = addr mice[int(m)]

proc gamepadState*(gid: int; b: GamepadInput): nil ptr InputState =
  result = nil
  if gid >= 0 and gid < InputMaxGamepads:
    result = addr gamepads[gid][int(b)]

proc fingerAt*(id: int): nil ptr Finger =
  if id >= 0 and id < InputMaxFingers:
    result = addr fingers[id]
  else:
    result = nil

proc fingerCount*(): int =
  result = fingersCount

proc touchPinchDelta*(): float32 =
  result = inputPinchDelta

proc touchRotateDelta*(): float32 =
  result = inputRotateDelta

proc inputGestureState*(): ptr GestureState =
  result = addr inputGest

proc inputFrameNumber*(): int =
  result = frameNo

proc gamepadHandler*(gid: int): nil ptr SDL_Gamepad =
  if gid >= 0 and gid < InputMaxGamepads:
    result = gamepadHandlers[gid]
  else:
    result = nil

proc gamepadIsConnected*(gid: int): bool =
  if gid >= 0 and gid < InputMaxGamepads:
    result = gamepadConn[gid]
  else:
    result = false

proc noteGestureTouch(id: SDL_TouchID) =
  var seen = false
  for existing in gestureTouchIds:
    if existing == id:
      seen = true
  if not seen:
    gestureTouchIds.add id

proc gestureTouches*(): seq[SDL_TouchID] =
  result = gestureTouchIds

proc beginDollarRecord*(name: string) =
  # KIT copies the name into a 63-byte char buffer.
  dollarRecName = name
  dollarRecording = true

proc takeDollarScore*(name: string): float32 =
  result = 0
  var i = 0
  var found = false
  while i < dollarCount and not found:
    if cmpIgnoreCase(dollars[i].name, name) == 0:
      result = dollars[i].score
      dollars[i].score = 0
      found = true
    inc i

# ---------------------------------------------------------------------------
# gamepad management

proc inputOpenGamepads() =
  for i in 0 ..< InputMaxGamepads:
    if gamepadHandlers[i] != nil:
      SDL_CloseGamepad(gamepadHandlers[i])
      gamepadHandlers[i] = nil
    gamepadConn[i] = false
  var count = cint(0)
  let ids = SDL_GetGamepads(addr count)
  if ids != nil:
    let arr = cast[ptr UncheckedArray[SDL_JoystickID]](ids)
    var i = 0
    while i < int(count) and i < InputMaxGamepads:
      gamepadHandlers[i] = SDL_OpenGamepad(arr[i])
      gamepadConn[i] = gamepadHandlers[i] != nil
      inc i
    SDL_free(ids)

# ---------------------------------------------------------------------------
# touch finger slot management

proc findFinger(fid: SDL_FingerID): int =
  result = -1
  var i = 0
  var found = false
  while i < InputMaxFingers and not found:
    if fingers[i].active and fingers[i].sdlId == fid:
      result = i
      found = true
    inc i

proc allocFinger(fid: SDL_FingerID): int =
  result = -1
  var i = 0
  var found = false
  while i < InputMaxFingers and not found:
    if not fingers[i].active:
      fingers[i].sdlId = fid
      result = i
      found = true
    inc i

# ---------------------------------------------------------------------------
# init

proc ensureInit() =
  if not inputInitialized:
    inputInitialized = true
    discard Gesture_Init()
    inputOpenGamepads()

# ---------------------------------------------------------------------------
# event pump

proc pumpEvent*(e: ptr SDL_Event) =
  ensureInit()

  case e.`type`
  of SDL_EVENT_KEY_DOWN:
    if not e.key.repeat:
      let sc = int(e.key.scancode)
      if sc >= 0 and sc < InputMaxKeys:
        keyboards[sc].now = 1
        keyboards[sc].downFrame = frameNo
  of SDL_EVENT_KEY_UP:
    let sc = int(e.key.scancode)
    if sc >= 0 and sc < InputMaxKeys:
      keyboards[sc].now = 0
      keyboards[sc].upFrame = frameNo
  of SDL_EVENT_MOUSE_BUTTON_DOWN:
    let idx = int(e.button.button) - 1
    if idx >= 0 and idx < 8:
      mice[idx].now = 1
      mice[idx].downFrame = frameNo
  of SDL_EVENT_MOUSE_BUTTON_UP:
    let idx = int(e.button.button) - 1
    if idx >= 0 and idx < 8:
      mice[idx].now = 0
      mice[idx].upFrame = frameNo
  of SDL_EVENT_MOUSE_MOTION:
    var w = cint(1)
    var h = cint(1)
    discard SDL_GetWindowSize(SDL_GetWindowFromEvent(e), addr w, addr h)
    mice[8].now = e.motion.x
    mice[9].now = e.motion.y
  of SDL_EVENT_MOUSE_WHEEL:
    mice[10].now += e.wheel.y
  of SDL_EVENT_GAMEPAD_BUTTON_DOWN:
    let btn = int(e.gbutton.button)
    for g in 0 ..< InputMaxGamepads:
      let handler = gamepadHandlers[g]
      if handler != nil and
          SDL_GetGamepadID(handler) == e.gbutton.which:
        if btn >= 0 and btn < GamepadAxisOfs:
          gamepads[g][btn].now = 1
          gamepads[g][btn].downFrame = frameNo
        break
  of SDL_EVENT_GAMEPAD_BUTTON_UP:
    let btn = int(e.gbutton.button)
    for g in 0 ..< InputMaxGamepads:
      let handler = gamepadHandlers[g]
      if handler != nil and
          SDL_GetGamepadID(handler) == e.gbutton.which:
        if btn >= 0 and btn < GamepadAxisOfs:
          gamepads[g][btn].now = 0
          gamepads[g][btn].upFrame = frameNo
        break
  of SDL_EVENT_GAMEPAD_AXIS_MOTION:
    let idx = GamepadAxisOfs + int(e.gaxis.axis)
    for g in 0 ..< InputMaxGamepads:
      let handler = gamepadHandlers[g]
      if handler != nil and
          SDL_GetGamepadID(handler) == e.gaxis.which:
        if idx >= GamepadAxisOfs and idx < InputMaxGp:
          gamepads[g][idx].now = float32(e.gaxis.value) / 32767
        break
  of SDL_EVENT_GAMEPAD_ADDED, SDL_EVENT_GAMEPAD_REMOVED:
    inputOpenGamepads()
  of SDL_EVENT_FINGER_DOWN:
    noteGestureTouch(e.tfinger.touchID)
    let slot = allocFinger(e.tfinger.fingerID)
    if slot >= 0:
      let f = addr fingers[slot]
      f[].active = true
      f[].wasActive = false
      f[].x = e.tfinger.x
      f[].px = e.tfinger.x
      f[].y = e.tfinger.y
      f[].py = e.tfinger.y
      f[].pressure = e.tfinger.pressure
      f[].downFrame = frameNo
      f[].upFrame = -1
  of SDL_EVENT_FINGER_UP:
    noteGestureTouch(e.tfinger.touchID)
    let slot = findFinger(e.tfinger.fingerID)
    if slot >= 0:
      let f = addr fingers[slot]
      f[].x = e.tfinger.x
      f[].y = e.tfinger.y
      f[].pressure = 0
      f[].upFrame = frameNo
      # swipe detection on lift
      let dx = f[].x - f[].px
      let dy = f[].y - f[].py
      if abs(dx) > InputSwipeVel and abs(dx) > abs(dy):
        if dx > 0:
          inputGest.swipeRight = true
        else:
          inputGest.swipeLeft = true
      if abs(dy) > InputSwipeVel and abs(dy) > abs(dx):
        if dy > 0:
          inputGest.swipeDown = true
        else:
          inputGest.swipeUp = true
      # tap detection
      let isTap = (frameNo - f[].downFrame) < 20
      if isTap:
        # KIT uses fingers_count from the previous next_frame.
        var tapFingers = 0
        for i in 0 ..< InputMaxFingers:
          if fingers[i].active or fingers[i].upFrame == frameNo:
            inc tapFingers
        if tapFingers <= 1:
          inputGest.tap1 = true
        else:
          inputGest.tap2 = true
        let nowMs = float32((getMonoTime().ticks - inputStartNs) div
          1_000_000)
        if inputGest.lastTapMs >= 0 and
            nowMs - inputGest.lastTapMs < float32(InputDtapMs):
          if tapFingers <= 1:
            inputGest.dtap1 = true
          else:
            inputGest.dtap2 = true
        inputGest.lastTapMs = nowMs
      f[].active = false
  of SDL_EVENT_FINGER_MOTION:
    noteGestureTouch(e.tfinger.touchID)
    let slot = findFinger(e.tfinger.fingerID)
    if slot >= 0:
      let f = addr fingers[slot]
      f[].x = e.tfinger.x
      f[].y = e.tfinger.y
      f[].pressure = e.tfinger.pressure
  of GESTURE_DOLLARRECORD:
    let ev = cast[ptr Gesture_DollarGestureEvent](e)
    noteGestureTouch(ev[].touchID)
    if dollarRecording and dollarCount < InputMaxDollar:
      dollars[dollarCount].id = ev[].gestureId
      dollars[dollarCount].score = 0
      dollars[dollarCount].name = dollarRecName
      inc dollarCount
      dollarRecording = false
  of GESTURE_DOLLARGESTURE:
    let ev = cast[ptr Gesture_DollarGestureEvent](e)
    noteGestureTouch(ev[].touchID)
    for i in 0 ..< dollarCount:
      if dollars[i].id == ev[].gestureId:
        # KIT computes 1/error unclamped; the match score is in 0..1.
        if ev[].error > 1:
          dollars[i].score = 1 / ev[].error
        else:
          dollars[i].score = 1
  of GESTURE_MULTIGESTURE:
    let ev = cast[ptr Gesture_MultiGestureEvent](e)
    inputPinchDelta += ev[].dDist
    inputRotateDelta += ev[].dTheta * (180 / 3.14159265'f32)
  else:
    Kit_GestureProcessEvent(e)

# ---------------------------------------------------------------------------
# frame advance — call LAST in the tick

proc nextFrame*() =
  for i in 0 ..< InputMaxKeys:
    keyboards[i].prev = keyboards[i].now
  for g in 0 ..< InputMaxGamepads:
    for i in 0 ..< InputMaxGp:
      gamepads[g][i].prev = gamepads[g][i].now
  # KIT copies the wheel to prev before clearing now, so the next frame's
  # delta is the negation of the previous frame's wheel.
  mice[10].now = 0
  for i in 0 ..< InputMaxMs:
    mice[i].prev = mice[i].now

  fingersCount = 0
  for i in 0 ..< InputMaxFingers:
    fingers[i].wasActive = fingers[i].active
    fingers[i].px = fingers[i].x
    fingers[i].py = fingers[i].y
    if fingers[i].active:
      inc fingersCount

  inputPinchDelta = 0
  inputRotateDelta = 0
  inputGest.tap1 = false
  inputGest.tap2 = false
  inputGest.dtap1 = false
  inputGest.dtap2 = false
  for i in 0 ..< dollarCount:
    dollars[i].score = 0

  inc frameNo
