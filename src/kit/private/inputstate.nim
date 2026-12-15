## Raw input engine state: event pumping, frame advance and the state tables
## behind the input service. Ported from KIT's `kits/kit.io/kit.input.h`
## without its Lua parts; `kit/input` exports the public API.

import std/[monotimes, strutils]
import kit/ffi/[sdl_core, sdl_gesture, sdl_input]

{.feature: "assumeSync".}
{.feature: "staticContracts".}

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
  InputState* = object
    now*, prev*: float32
    downFrame*, upFrame*: int

  Finger* = object
    x*, y*, px*, py*, pressure*: float32
    downFrame*, upFrame*: int
    active*, wasActive*: bool
    used*: bool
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
var dollarCount: range[0..InputMaxDollar] = 0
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

func stateUp*(s: InputState): bool =
  if s.now == 0 and s.prev != 0:
    result = true
  else:
    result = false

func stateDown*(s: InputState): bool =
  if s.now != 0 and s.prev == 0:
    result = true
  else:
    result = false

func stateIdle*(s: InputState): bool =
  if s.now == 0 and s.prev == 0:
    result = true
  else:
    result = false

func stateHeld*(s: InputState): bool =
  if s.now != 0:
    result = true
  else:
    result = false

func stateTapped*(s: InputState): bool =
  if s.now == 0 and s.prev != 0 and s.downFrame >= 0 and
      s.upFrame >= s.downFrame:
    result = true
  else:
    result = false

proc stateRepeat*(s: InputState; delayFrames: int): bool =
  if s.now == 0:
    result = false
  else:
    let hf = frameNo - s.downFrame
    if hf >= delayFrames and hf mod 4 == 0:
      result = true
    else:
      result = false

# ---------------------------------------------------------------------------
# state access used by the input service

proc keyboardAny*(): bool =
  result = false
  for i in 0 ..< InputMaxKeys:
    if keyboards[i].now != 0:
      result = true
      break

proc mouseAny*(): bool =
  result = false
  for i in 0 ..< 5:
    if mice[i].now != 0:
      result = true
      break

proc gamepadAny*(gid: int): bool =
  result = false
  if gid >= 0 and gid < InputMaxGamepads:
    for i in 0 ..< InputMaxGp:
      if gamepads[gid][i].now != 0:
        result = true
        break

proc keyboardState*(slot: int): ptr InputState
    {.requires: 0 <= slot and slot < InputMaxKeys.} =
  result = addr keyboards[slot]

proc mouseState*(slot: int): ptr InputState
    {.requires: 0 <= slot and slot < InputMaxMs.} =
  result = addr mice[slot]

proc gamepadState*(gid, slot: int): nil ptr InputState
    {.requires: 0 <= slot and slot < InputMaxGp.} =
  ## nil for a gamepad id outside `0 ..< InputMaxGamepads`.
  result = nil
  if gid >= 0 and gid < InputMaxGamepads:
    result = addr gamepads[gid][slot]

proc fingerAt*(id: int): nil ptr Finger =
  if id >= 0 and id < InputMaxFingers:
    result = addr fingers[id]
  else:
    result = nil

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
  for i in 0 ..< dollarCount:
    if cmpIgnoreCase(dollars[i].name, name) == 0:
      result = dollars[i].score
      dollars[i].score = 0
      return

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
    for i in 0 ..< min(int(count), InputMaxGamepads):
      gamepadHandlers[i] = SDL_OpenGamepad(arr[i])
      gamepadConn[i] = gamepadHandlers[i] != nil
    SDL_free(ids)

# ---------------------------------------------------------------------------
# touch finger slot management

proc findFinger(fid: SDL_FingerID): int {.ensures: result < InputMaxFingers.} =
  ## Slot of the active finger `fid`, or -1.
  for i in 0 ..< InputMaxFingers:
    if fingers[i].active and fingers[i].sdlId == fid:
      return i
  result = -1

proc allocFinger(fid: SDL_FingerID): int {.ensures: result < InputMaxFingers.} =
  ## First free slot, now holding `fid`, or -1 when all are active.
  for i in 0 ..< InputMaxFingers:
    if not fingers[i].active:
      fingers[i].sdlId = fid
      return i
  result = -1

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
      f[].used = true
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
    let slot = dollarCount
    if dollarRecording and slot < InputMaxDollar:
      dollars[slot] = Dollar(name: dollarRecName, id: ev[].gestureId, score: 0)
      dollarCount = slot + 1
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

  for i in 0 ..< InputMaxFingers:
    fingers[i].wasActive = fingers[i].active
    fingers[i].px = fingers[i].x
    fingers[i].py = fingers[i].y

  inputPinchDelta = 0
  inputRotateDelta = 0
  inputGest.tap1 = false
  inputGest.tap2 = false
  inputGest.dtap1 = false
  inputGest.dtap2 = false
  for i in 0 ..< dollarCount:
    dollars[i].score = 0

  inc frameNo
