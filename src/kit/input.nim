## Raw input state, name/index tables, event pumping and frame advance, ported
## from KIT's `kits/kit.io/kit.input.h` without its Lua parts. The sibling
## service modules (`keyboard`, `mouse`, `gamepad`, `rumble`, `touch`,
## `gesture`) read this state through the exported helpers below.

import std/[strutils]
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
  InputSwipeVel* = 0.15'f32
  InputDtapMs* = 300

type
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
var inputPinchDelta = 0.0'f32
var inputRotateDelta = 0.0'f32
var inputGest: GestureState = default(GestureState)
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

# ---------------------------------------------------------------------------
# index helpers

func sameName(n, key: string): bool =
  cmpIgnoreCase(n, key) == 0

proc inputKeyIndex*(n: string): int =
  result = -1
  if n.len > 0:
    var name = n
    let cs = name.toCString
    let sc = SDL_GetScancodeFromName(cs)
    if sc != SDL_SCANCODE_UNKNOWN:
      result = int(sc)
    elif n.len == 1:
      let kc = SDL_GetKeyFromName(cs)
      if kc != SDLK_UNKNOWN:
        let sc2 = SDL_GetScancodeFromKey(kc, nil)
        if sc2 != SDL_SCANCODE_UNKNOWN:
          result = int(sc2)

func gamepadIndex*(n: string): int =
  if sameName(n, "^"):
    result = int(SDL_GAMEPAD_BUTTON_DPAD_UP)
  elif sameName(n, "v"):
    result = int(SDL_GAMEPAD_BUTTON_DPAD_DOWN)
  elif sameName(n, "<"):
    result = int(SDL_GAMEPAD_BUTTON_DPAD_LEFT)
  elif sameName(n, ">"):
    result = int(SDL_GAMEPAD_BUTTON_DPAD_RIGHT)
  elif sameName(n, "A") or sameName(n, "south") or sameName(n, "cross"):
    result = int(SDL_GAMEPAD_BUTTON_SOUTH)
  elif sameName(n, "B") or sameName(n, "east") or sameName(n, "circle"):
    result = int(SDL_GAMEPAD_BUTTON_EAST)
  elif sameName(n, "X") or sameName(n, "west") or sameName(n, "square"):
    result = int(SDL_GAMEPAD_BUTTON_WEST)
  elif sameName(n, "Y") or sameName(n, "north") or sameName(n, "triangle"):
    result = int(SDL_GAMEPAD_BUTTON_NORTH)
  elif sameName(n, "lx"):
    result = GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFTX)
  elif sameName(n, "ly"):
    result = GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFTY)
  elif sameName(n, "rx"):
    result = GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHTX)
  elif sameName(n, "ry"):
    result = GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHTY)
  elif sameName(n, "L2"):
    result = GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFT_TRIGGER)
  elif sameName(n, "R2"):
    result = GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHT_TRIGGER)
  elif sameName(n, "L1"):
    result = int(SDL_GAMEPAD_BUTTON_LEFT_SHOULDER)
  elif sameName(n, "R1"):
    result = int(SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER)
  elif sameName(n, "L3"):
    result = int(SDL_GAMEPAD_BUTTON_LEFT_STICK)
  elif sameName(n, "R3"):
    result = int(SDL_GAMEPAD_BUTTON_RIGHT_STICK)
  elif sameName(n, "start"):
    result = int(SDL_GAMEPAD_BUTTON_START)
  elif sameName(n, "back"):
    result = int(SDL_GAMEPAD_BUTTON_BACK)
  elif sameName(n, "guide"):
    result = int(SDL_GAMEPAD_BUTTON_GUIDE)
  else:
    result = -1

func mouseIndex*(n: string): int =
  if sameName(n, "x"):
    result = 8
  elif sameName(n, "y"):
    result = 9
  elif sameName(n, "l") or sameName(n, "lmb") or sameName(n, "left"):
    result = 0
  elif sameName(n, "m") or sameName(n, "mmb") or sameName(n, "middle"):
    result = 1
  elif sameName(n, "r") or sameName(n, "rmb") or sameName(n, "right"):
    result = 2
  elif sameName(n, "w") or sameName(n, "wheel"):
    result = 10
  elif sameName(n, "1") or sameName(n, "x1"):
    result = 3
  elif sameName(n, "2") or sameName(n, "x2"):
    result = 4
  else:
    result = -1

# ---------------------------------------------------------------------------
# generic state accessors

func stateRead*(s: InputState): float32 =
  result = s.now

func stateDelta*(s: InputState): float32 =
  result = s.now - s.prev

func stateUp*(s: InputState): float32 =
  if s.now == 0.0'f32 and s.prev != 0.0'f32:
    result = 1.0'f32
  else:
    result = 0.0'f32

func stateDown*(s: InputState): float32 =
  if s.now != 0.0'f32 and s.prev == 0.0'f32:
    result = 1.0'f32
  else:
    result = 0.0'f32

func stateIdle*(s: InputState): float32 =
  if s.now == 0.0'f32 and s.prev == 0.0'f32:
    result = 1.0'f32
  else:
    result = 0.0'f32

func stateHeld*(s: InputState): float32 =
  if s.now != 0.0'f32:
    result = 1.0'f32
  else:
    result = 0.0'f32

func stateTapped*(s: InputState): float32 =
  if s.now == 0.0'f32 and s.prev != 0.0'f32 and s.downFrame >= 0 and
      s.upFrame >= s.downFrame:
    result = 1.0'f32
  else:
    result = 0.0'f32

proc stateRepeat*(s: InputState; delayFrames: int): float32 =
  if s.now == 0.0'f32:
    result = 0.0'f32
  else:
    let hf = frameNo - s.downFrame
    if hf >= delayFrames and hf mod 4 == 0:
      result = 1.0'f32
    else:
      result = 0.0'f32

# ---------------------------------------------------------------------------
# state access used by the sibling service modules

proc keyboardAny*(): float32 =
  result = 0.0'f32
  for i in 0 ..< InputMaxKeys:
    if keyboards[i].now != 0.0'f32:
      result = 1.0'f32
      break

proc mouseAny*(): float32 =
  result = 0.0'f32
  for i in 0 ..< 5:
    if mice[i].now != 0.0'f32:
      result = 1.0'f32
      break

proc gamepadAny*(gid: int): float32 =
  result = 0.0'f32
  if gid >= 0 and gid < InputMaxGamepads:
    for i in 0 ..< InputMaxGp:
      if gamepads[gid][i].now != 0.0'f32:
        result = 1.0'f32
        break

proc keyboardState*(vk: string): nil ptr InputState =
  let i = inputKeyIndex(vk)
  if i >= 0 and i < InputMaxKeys:
    result = addr keyboards[i]
  else:
    result = nil

proc mouseState*(vk: string): nil ptr InputState =
  let i = mouseIndex(vk)
  if i >= 0 and i < InputMaxMs:
    result = addr mice[i]
  else:
    result = nil

proc gamepadState*(gid: int; vk: string): nil ptr InputState =
  result = nil
  if gid >= 0 and gid < InputMaxGamepads:
    let i = gamepadIndex(vk)
    if i >= 0 and i < InputMaxGp:
      result = addr gamepads[gid][i]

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

func dollarName(s: string): string =
  result = ""
  var i = 0
  while i < s.len and i < 63:
    if s[i] == '\0':
      break
    result.add s[i]
    inc i

proc beginDollarRecord*(name: string) =
  dollarRecName = dollarName(name)
  dollarRecording = true

proc takeDollarScore*(name: string): float32 =
  result = 0.0'f32
  var i = 0
  var found = false
  while i < dollarCount and not found:
    if cmpIgnoreCase(dollars[i].name, name) == 0:
      result = dollars[i].score
      dollars[i].score = 0.0'f32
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
        keyboards[sc].now = 1.0'f32
        keyboards[sc].downFrame = frameNo
  of SDL_EVENT_KEY_UP:
    let sc = int(e.key.scancode)
    if sc >= 0 and sc < InputMaxKeys:
      keyboards[sc].now = 0.0'f32
      keyboards[sc].upFrame = frameNo
  of SDL_EVENT_MOUSE_BUTTON_DOWN:
    let idx = int(e.button.button) - 1
    if idx >= 0 and idx < 8:
      mice[idx].now = 1.0'f32
      mice[idx].downFrame = frameNo
  of SDL_EVENT_MOUSE_BUTTON_UP:
    let idx = int(e.button.button) - 1
    if idx >= 0 and idx < 8:
      mice[idx].now = 0.0'f32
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
          gamepads[g][btn].now = 1.0'f32
          gamepads[g][btn].downFrame = frameNo
        break
  of SDL_EVENT_GAMEPAD_BUTTON_UP:
    let btn = int(e.gbutton.button)
    for g in 0 ..< InputMaxGamepads:
      let handler = gamepadHandlers[g]
      if handler != nil and
          SDL_GetGamepadID(handler) == e.gbutton.which:
        if btn >= 0 and btn < GamepadAxisOfs:
          gamepads[g][btn].now = 0.0'f32
          gamepads[g][btn].upFrame = frameNo
        break
  of SDL_EVENT_GAMEPAD_AXIS_MOTION:
    let idx = GamepadAxisOfs + int(e.gaxis.axis)
    for g in 0 ..< InputMaxGamepads:
      let handler = gamepadHandlers[g]
      if handler != nil and
          SDL_GetGamepadID(handler) == e.gaxis.which:
        if idx >= GamepadAxisOfs and idx < InputMaxGp:
          gamepads[g][idx].now = float32(e.gaxis.value) / 32767.0'f32
        break
  of SDL_EVENT_GAMEPAD_ADDED, SDL_EVENT_GAMEPAD_REMOVED:
    inputOpenGamepads()
  of SDL_EVENT_FINGER_DOWN:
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
    let slot = findFinger(e.tfinger.fingerID)
    if slot >= 0:
      let f = addr fingers[slot]
      f[].x = e.tfinger.x
      f[].y = e.tfinger.y
      f[].pressure = 0.0'f32
      f[].upFrame = frameNo
      # swipe detection on lift
      let dx = f[].x - f[].px
      let dy = f[].y - f[].py
      if abs(dx) > InputSwipeVel and abs(dx) > abs(dy):
        if dx > 0.0'f32:
          inputGest.swipeRight = true
        else:
          inputGest.swipeLeft = true
      if abs(dy) > InputSwipeVel and abs(dy) > abs(dx):
        if dy > 0.0'f32:
          inputGest.swipeDown = true
        else:
          inputGest.swipeUp = true
      # KIT bug: tap finger count uses fingers_count from the previous
      # next_frame, so fingers lifted before the next frame use the old count.
      # tap detection
      let isTap = (frameNo - f[].downFrame) < 20
      if isTap:
        if fingersCount <= 1:
          inputGest.tap1 = true
        else:
          inputGest.tap2 = true
        let nowMs = float32(SDL_GetTicks())
        # KIT bug: last_tap_ms starts at 0, so the first tap within 300 ms of
        # startup counts as a double tap.
        if nowMs - inputGest.lastTapMs < float32(InputDtapMs):
          if fingersCount <= 1:
            inputGest.dtap1 = true
          else:
            inputGest.dtap2 = true
        inputGest.lastTapMs = nowMs
      f[].active = false
  of SDL_EVENT_FINGER_MOTION:
    let slot = findFinger(e.tfinger.fingerID)
    if slot >= 0:
      let f = addr fingers[slot]
      f[].px = f[].x
      f[].py = f[].y
      f[].x = e.tfinger.x
      f[].y = e.tfinger.y
      f[].pressure = e.tfinger.pressure
  of GESTURE_DOLLARRECORD:
    let ev = cast[ptr Gesture_DollarGestureEvent](e)
    if dollarRecording and dollarCount < InputMaxDollar:
      dollars[dollarCount].id = ev[].gestureId
      dollars[dollarCount].score = 0.0'f32
      dollars[dollarCount].name = dollarRecName
      inc dollarCount
      dollarRecording = false
  of GESTURE_DOLLARGESTURE:
    let ev = cast[ptr Gesture_DollarGestureEvent](e)
    for i in 0 ..< dollarCount:
      if dollars[i].id == ev[].gestureId:
        # KIT bug: the score is 1/error, which can exceed the documented
        # 0..1 match range when the error is small.
        if ev[].error > 0.0'f32:
          dollars[i].score = 1.0'f32 / ev[].error
        else:
          dollars[i].score = 1.0'f32
  of GESTURE_MULTIGESTURE:
    let ev = cast[ptr Gesture_MultiGestureEvent](e)
    inputPinchDelta += ev[].dDist
    inputRotateDelta += ev[].dTheta * (180.0'f32 / 3.14159265'f32)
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
  for i in 0 ..< InputMaxMs:
    mice[i].prev = mice[i].now
  # KIT bug: wheel is cleared after prev=now, so the next frame's delta is
  # the negation of the previous frame's wheel.
  mice[10].now = 0.0'f32

  fingersCount = 0
  for i in 0 ..< InputMaxFingers:
    fingers[i].wasActive = fingers[i].active
    if fingers[i].active:
      inc fingersCount

  inputPinchDelta = 0.0'f32
  inputRotateDelta = 0.0'f32
  inputGest.tap1 = false
  inputGest.tap2 = false
  inputGest.dtap1 = false
  inputGest.dtap2 = false
  for i in 0 ..< dollarCount:
    dollars[i].score = 0.0'f32

  inc frameNo
