import std/[assertions, dirs, syncio]
import kit/[touch, gesture]
import kit/private/inputstate
import kit/sdl

func near(got, exp: float32): bool =
  got >= exp - 0.001 and got <= exp + 0.001

proc fingerEvent(kind: uint32; fid: SDL_FingerID; x, y, dx, dy,
    pressure: float32): SDL_Event =
  var ev = default(SDL_Event)
  ev.`type` = kind
  ev.tfinger.`type` = kind
  ev.tfinger.touchID = 1
  ev.tfinger.fingerID = fid
  ev.tfinger.x = x
  ev.tfinger.y = y
  ev.tfinger.dx = dx
  ev.tfinger.dy = dy
  ev.tfinger.pressure = pressure
  ev.tfinger.windowID = 0
  result = ev

proc vendorFingerEvent(kind: uint32; fid: SDL_FingerID;
    tid: SDL_TouchID; x, y, dx, dy, pressure: float32): SDL_Event =
  var ev = fingerEvent(kind, fid, x, y, dx, dy, pressure)
  ev.tfinger.touchID = tid
  result = ev

proc pumpDown(fid: SDL_FingerID; x, y, pressure: float32) =
  var ev = fingerEvent(SDL_EVENT_FINGER_DOWN, fid, x, y, 0, 0,
    pressure)
  inputstate.pumpEvent(addr ev)

proc pumpMotion(fid: SDL_FingerID; x, y, dx, dy, pressure: float32) =
  var ev = fingerEvent(SDL_EVENT_FINGER_MOTION, fid, x, y, dx, dy, pressure)
  inputstate.pumpEvent(addr ev)

proc pumpUp(fid: SDL_FingerID; x, y: float32) =
  var ev = fingerEvent(SDL_EVENT_FINGER_UP, fid, x, y, 0, 0,
    0)
  inputstate.pumpEvent(addr ev)

proc pumpMulti(dDist, dTheta: float32) =
  var mg = default(Gesture_MultiGestureEvent)
  mg.`type` = GESTURE_MULTIGESTURE
  mg.dDist = dDist
  mg.dTheta = dTheta
  inputstate.pumpEvent(cast[ptr SDL_Event](addr mg))

proc pumpDollar(kind: uint32; id: int64; error: float32) =
  var ev = default(Gesture_DollarGestureEvent)
  ev.`type` = kind
  ev.gestureId = id
  ev.error = error
  inputstate.pumpEvent(cast[ptr SDL_Event](addr ev))

block event_layouts:
  assert sizeof(Gesture_DollarGestureEvent) == 48
  assert sizeof(Gesture_MultiGestureEvent) == 48

# ---------------------------------------------------------------------------
# invalid ids and empty state

block touch_empty:
  assert touch.count() == 0
  assert touch.any() == 0
  assert touch.x(-1) == 0
  assert touch.y(-1) == 0
  assert touch.pressure(-1) == 0
  assert touch.deltaX(-1) == 0
  assert touch.deltaY(-1) == 0
  assert touch.down(-1) == 0
  assert touch.up(-1) == 0
  assert touch.held(-1) == 0
  assert touch.tapped(-1) == 0
  assert touch.swipeX(-1) == 0
  assert touch.swipeY(-1) == 0
  assert touch.x(10) == 0
  assert touch.pinch() == 0
  assert touch.rotate() == 0

# ---------------------------------------------------------------------------
# single finger lifecycle: down, held, motion deltas, up, tapped

block touch_lifecycle:
  pumpDown(100, 0.2, 0.3, 0.5)
  # before nextFrame: fingers_count is still the previous frame's count
  assert touch.count() == 0
  assert touch.any() == 0
  assert touch.down(0) == 1
  assert touch.held(0) == 0
  assert touch.up(0) == 0
  assert touch.tapped(0) == 0
  assert near(touch.x(0), 0.2)
  assert near(touch.y(0), 0.3)
  assert near(touch.pressure(0), 0.5)
  assert near(touch.deltaX(0), 0)
  assert near(touch.deltaY(0), 0)

  inputstate.nextFrame()
  assert touch.count() == 1
  assert touch.any() == 1
  assert touch.down(0) == 0
  assert touch.held(0) == 1
  assert touch.up(0) == 0
  assert touch.tapped(0) == 0

  pumpMotion(100, 0.5, 0.35, 0.3, 0.05, 0.6)
  assert near(touch.x(0), 0.5)
  assert near(touch.y(0), 0.35)
  assert near(touch.pressure(0), 0.6)
  assert near(touch.deltaX(0), 0.3)
  assert near(touch.deltaY(0), 0.05)
  assert near(touch.swipeX(0), 0.3)
  assert near(touch.swipeY(0), 0.05)
  assert touch.held(0) == 1

  inputstate.nextFrame()
  assert touch.count() == 1
  assert touch.held(0) == 1
  assert touch.deltaX(0) == 0
  assert touch.deltaY(0) == 0

  pumpMotion(100, 0.55, 0.4, 0.05, 0.05, 0.7)
  assert near(touch.x(0), 0.55)
  assert near(touch.y(0), 0.4)
  assert near(touch.pressure(0), 0.7)
  assert near(touch.deltaX(0), 0.05)
  assert near(touch.deltaY(0), 0.05)
  inputstate.nextFrame()
  assert touch.deltaX(0) == 0
  assert touch.deltaY(0) == 0

  pumpUp(100, 0.6, 0.4)
  # immediately after the up event, before nextFrame: up and tapped fire
  assert touch.up(0) == 1
  assert touch.tapped(0) == 1
  assert touch.down(0) == 0
  assert touch.held(0) == 0
  assert touch.count() == 1
  assert touch.any() == 1
  assert near(touch.x(0), 0.6)
  assert near(touch.y(0), 0.4)
  assert touch.pressure(0) == 0
  assert near(touch.deltaX(0), 0.05)
  assert near(touch.deltaY(0), 0.0)
  assert gesture.tap(1) == 1
  assert gesture.tap(1) == 1  # tap flags are not consumed on read
  assert gesture.doubleTap(1) == 0

  inputstate.nextFrame()
  assert touch.count() == 0
  assert touch.any() == 0
  assert touch.up(0) == 0
  assert touch.tapped(0) == 0
  assert touch.held(0) == 0
  assert touch.down(0) == 0
  assert gesture.tap(1) == 0
  assert near(touch.x(0), 0.6)  # KIT leaves finger fields in the slot

# ---------------------------------------------------------------------------
# per-frame deltas accumulate motion events in one frame and reset on nextFrame

block touch_frame_delta:
  inputstate.nextFrame()
  pumpDown(150, 0.1, 0.1, 1)
  inputstate.nextFrame()
  pumpMotion(150, 0.2, 0.1, 0, 0, 1)
  pumpMotion(150, 0.35, 0.2, 0, 0, 1)
  assert near(touch.deltaX(0), 0.25)
  assert near(touch.deltaY(0), 0.1)
  assert near(touch.swipeX(0), 0.25)
  assert near(touch.swipeY(0), 0.1)
  inputstate.nextFrame()
  assert touch.deltaX(0) == 0
  assert touch.deltaY(0) == 0
  pumpUp(150, 0.35, 0.2)
  inputstate.nextFrame()

# ---------------------------------------------------------------------------
# long press: touch.tapped still fires, gesture.tap does not

block touch_long_press:
  pumpDown(200, 0.4, 0.4, 1)
  inputstate.nextFrame()
  for i in 0 ..< 19:
    inputstate.nextFrame()
  pumpUp(200, 0.4, 0.4)
  assert touch.up(0) == 1
  assert touch.tapped(0) == 1
  assert gesture.tap(1) == 0
  assert gesture.doubleTap(1) == 0
  inputstate.nextFrame()
  assert touch.count() == 0

# ---------------------------------------------------------------------------
# two fingers: count, tap(2), doubleTap(2), slot reuse

block touch_two_fingers:
  pumpDown(300, 0.1, 0.1, 1)
  pumpDown(301, 0.2, 0.2, 1)
  assert touch.count() == 0
  assert touch.down(0) == 1
  assert touch.down(1) == 1
  inputstate.nextFrame()
  assert touch.count() == 2
  assert touch.any() == 1
  assert touch.held(0) == 1
  assert touch.held(1) == 1
  pumpUp(300, 0.1, 0.1)
  assert touch.up(0) == 1
  assert touch.tapped(0) == 1
  assert touch.held(1) == 1
  assert gesture.tap(2) == 1
  pumpUp(301, 0.2, 0.2)
  assert touch.up(1) == 1
  assert touch.tapped(1) == 1
  assert gesture.tap(2) == 1
  assert gesture.doubleTap(2) == 1
  inputstate.nextFrame()
  assert touch.count() == 0
  assert touch.any() == 0
  assert gesture.tap(2) == 0
  assert gesture.doubleTap(2) == 0

  # freed slot 0 is reused by the next finger
  pumpDown(302, 0.3, 0.3, 1)
  assert touch.down(0) == 1
  assert touch.down(1) == 0
  inputstate.nextFrame()
  assert touch.count() == 1
  pumpUp(302, 0.3, 0.3)
  inputstate.nextFrame()
  assert touch.count() == 0

# ---------------------------------------------------------------------------
# two-finger taps lifted before nextFrame still count both fingers

block touch_tap_before_frame:
  inputstate.nextFrame()
  pumpDown(310, 0.1, 0.1, 1)
  pumpDown(311, 0.2, 0.2, 1)
  assert touch.count() == 0
  pumpUp(310, 0.1, 0.1)
  assert gesture.tap(2) == 1
  assert gesture.tap(1) == 0
  pumpUp(311, 0.2, 0.2)
  assert gesture.tap(2) == 1
  assert gesture.tap(1) == 0
  inputstate.nextFrame()
  assert gesture.tap(2) == 0
  assert gesture.tap(1) == 0

# ---------------------------------------------------------------------------
# directional swipes (fire once, consume on read) and threshold

block touch_swipes:
  # right
  pumpDown(400, 0.2, 0.2, 1)
  inputstate.nextFrame()
  pumpUp(400, 0.5, 0.2)
  assert gesture.swipeRight() == 1
  assert gesture.swipeRight() == 0
  assert gesture.swipeLeft() == 0
  assert gesture.swipeUp() == 0
  assert gesture.swipeDown() == 0
  inputstate.nextFrame()

  # left
  pumpDown(401, 0.6, 0.5, 1)
  inputstate.nextFrame()
  pumpUp(401, 0.2, 0.5)
  assert gesture.swipeLeft() == 1
  assert gesture.swipeLeft() == 0
  assert gesture.swipeRight() == 0
  inputstate.nextFrame()

  # down (y grows downwards)
  pumpDown(402, 0.5, 0.2, 1)
  inputstate.nextFrame()
  pumpUp(402, 0.5, 0.5)
  assert gesture.swipeDown() == 1
  assert gesture.swipeDown() == 0
  assert gesture.swipeUp() == 0
  inputstate.nextFrame()

  # up
  pumpDown(403, 0.5, 0.6, 1)
  inputstate.nextFrame()
  pumpUp(403, 0.5, 0.2)
  assert gesture.swipeUp() == 1
  assert gesture.swipeUp() == 0
  assert gesture.swipeDown() == 0
  inputstate.nextFrame()

  # exact threshold (0.15) does not count
  pumpDown(404, 0.2, 0.5, 1)
  inputstate.nextFrame()
  pumpUp(404, 0.35, 0.5)
  assert gesture.swipeRight() == 0
  assert gesture.swipeLeft() == 0
  assert gesture.swipeUp() == 0
  assert gesture.swipeDown() == 0
  inputstate.nextFrame()

# ---------------------------------------------------------------------------
# pinch and rotation from vendored multi-gesture events

block touch_pinch_rotate:
  pumpMulti(0.25, 0.5)
  assert near(touch.pinch(), 0.25)
  assert near(touch.rotate(), 0.5 * (180'f32 / 3.14159265))
  pumpMulti(0.1, 0)
  assert near(touch.pinch(), 0.35)
  assert near(touch.rotate(), 0.5 * (180'f32 / 3.14159265))
  inputstate.nextFrame()
  assert touch.pinch() == 0
  assert touch.rotate() == 0

# ---------------------------------------------------------------------------
# double tap: one tap, then a second within 300 ms

block gesture_double_tap:
  SDL_Delay(400)
  pumpDown(500, 0.3, 0.3, 1)
  inputstate.nextFrame()
  pumpUp(500, 0.3, 0.3)
  assert gesture.tap(1) == 1
  assert gesture.doubleTap(1) == 0
  inputstate.nextFrame()
  assert gesture.tap(1) == 0
  assert gesture.doubleTap(1) == 0

  pumpDown(501, 0.3, 0.3, 1)
  inputstate.nextFrame()
  pumpUp(501, 0.3, 0.3)
  assert gesture.tap(1) == 1
  assert gesture.doubleTap(1) == 1
  inputstate.nextFrame()
  assert gesture.tap(1) == 0
  assert gesture.doubleTap(1) == 0

# ---------------------------------------------------------------------------
# dollar gestures: record/inject events, score and consume, save/load files

block gesture_dollar:
  assert gesture.recognized("square") == 0
  assert gesture.record("square") == true
  pumpDollar(GESTURE_DOLLARRECORD, 12345, 0)
  pumpDollar(GESTURE_DOLLARGESTURE, 12345, 2)
  assert near(gesture.recognized("square"), 0.5)
  assert gesture.recognized("square") == 0  # consumed on read
  assert gesture.recognized("SQUARE") == 0

  pumpDollar(GESTURE_DOLLARGESTURE, 12345, 0)
  assert gesture.recognized("SQUARE") == 1  # error <= 0 gives score 1
  assert gesture.recognized("other") == 0

  pumpDollar(GESTURE_DOLLARGESTURE, 12345, 0.5)
  assert gesture.recognized("square") == 1  # small errors clamp to 1

  pumpDollar(GESTURE_DOLLARGESTURE, 12345, 4)
  inputstate.nextFrame()
  assert gesture.recognized("square") == 0  # nextFrame clears scores

  try:
    createDir(path("nimcache/w1-input/tmp"))
  except ErrorCode as e:
    quit("create temp dir: " & $e)
  let missing = "nimcache/w1-input/tmp/missing_dollar.bin"
  assert gesture.load(missing) == false
  let emptyFile = "nimcache/w1-input/tmp/empty_dollar.bin"
  assert gesture.save(emptyFile) == false
  assert gesture.load(emptyFile) == false

# ---------------------------------------------------------------------------
# vendored gesture library: record a template, save and load it.

block vendored_gesture:
  assert SDL_Init(SDL_INIT_EVENTS)
  let tid: SDL_TouchID = 700
  var ev = vendorFingerEvent(SDL_EVENT_FINGER_DOWN, 600, tid, 0.1,
    0.1, 0, 0, 1)
  Kit_GestureProcessEvent(addr ev)
  assert gesture.record("vendored") == true
  var x: float32 = 0.1
  var y: float32 = 0.1
  for i in 0 ..< 30:
    x += 0.02
    y += 0.015
    ev = vendorFingerEvent(SDL_EVENT_FINGER_MOTION, 600, tid, x, y,
      0.02, 0.015, 1)
    Kit_GestureProcessEvent(addr ev)
  ev = vendorFingerEvent(SDL_EVENT_FINGER_UP, 600, tid, x, y,
    0, 0, 0)
  Kit_GestureProcessEvent(addr ev)

  var polled {.noinit.}: SDL_Event
  var gotRecord = false
  while SDL_PollEvent(addr polled):
    if polled.`type` == GESTURE_DOLLARRECORD:
      inputstate.pumpEvent(addr polled)
      gotRecord = true
  assert gotRecord

  # recognize the same stroke again
  ev = vendorFingerEvent(SDL_EVENT_FINGER_DOWN, 601, tid, 0.1,
    0.1, 0, 0, 1)
  Kit_GestureProcessEvent(addr ev)
  x = 0.1
  y = 0.1
  for i in 0 ..< 30:
    x += 0.02
    y += 0.015
    ev = vendorFingerEvent(SDL_EVENT_FINGER_MOTION, 601, tid, x, y,
      0.02, 0.015, 1)
    Kit_GestureProcessEvent(addr ev)
  ev = vendorFingerEvent(SDL_EVENT_FINGER_UP, 601, tid, x, y,
    0, 0, 0)
  Kit_GestureProcessEvent(addr ev)

  var gotMatch = false
  while SDL_PollEvent(addr polled):
    if polled.`type` == GESTURE_DOLLARGESTURE:
      inputstate.pumpEvent(addr polled)
      gotMatch = true
  assert gotMatch
  assert gesture.recognized("vendored") > 0
  assert gesture.recognized("vendored") == 0

  let templateFile = "nimcache/w1-input/tmp/vendor_dollar.bin"
  assert gesture.save(templateFile) == true
  assert gesture.load(templateFile) == true

echo "ok"
