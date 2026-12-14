import std/[assertions, dirs, syncio]
import kit/[input, touch, gesture]
import kit/ffi/[sdl_core, sdl_gesture]

func near(got, exp: float32): bool =
  got >= exp - 0.001'f32 and got <= exp + 0.001'f32

proc fingerEvent(kind: uint32; fid: SDL_FingerID; x, y, dx, dy,
    pressure: float32): SDL_Event =
  var ev = default(SDL_Event)
  ev.`type` = kind
  ev.tfinger.`type` = kind
  ev.tfinger.touchID = 1'u64
  ev.tfinger.fingerID = fid
  ev.tfinger.x = x
  ev.tfinger.y = y
  ev.tfinger.dx = dx
  ev.tfinger.dy = dy
  ev.tfinger.pressure = pressure
  ev.tfinger.windowID = 0'u32
  result = ev

proc vendorFingerEvent(kind: uint32; fid: SDL_FingerID;
    tid: SDL_TouchID; x, y, dx, dy, pressure: float32): SDL_Event =
  var ev = fingerEvent(kind, fid, x, y, dx, dy, pressure)
  ev.tfinger.touchID = tid
  result = ev

proc pumpDown(fid: SDL_FingerID; x, y, pressure: float32) =
  var ev = fingerEvent(SDL_EVENT_FINGER_DOWN, fid, x, y, 0.0'f32, 0.0'f32,
    pressure)
  input.pumpEvent(addr ev)

proc pumpMotion(fid: SDL_FingerID; x, y, dx, dy, pressure: float32) =
  var ev = fingerEvent(SDL_EVENT_FINGER_MOTION, fid, x, y, dx, dy, pressure)
  input.pumpEvent(addr ev)

proc pumpUp(fid: SDL_FingerID; x, y: float32) =
  var ev = fingerEvent(SDL_EVENT_FINGER_UP, fid, x, y, 0.0'f32, 0.0'f32,
    0.0'f32)
  input.pumpEvent(addr ev)

proc pumpMulti(dDist, dTheta: float32) =
  var mg = default(Gesture_MultiGestureEvent)
  mg.`type` = GESTURE_MULTIGESTURE
  mg.dDist = dDist
  mg.dTheta = dTheta
  input.pumpEvent(cast[ptr SDL_Event](addr mg))

proc pumpDollar(kind: uint32; id: int64; error: float32) =
  var ev = default(Gesture_DollarGestureEvent)
  ev.`type` = kind
  ev.gestureId = id
  ev.error = error
  input.pumpEvent(cast[ptr SDL_Event](addr ev))

block event_layouts:
  assert sizeof(Gesture_DollarGestureEvent) == 48
  assert sizeof(Gesture_MultiGestureEvent) == 48

# ---------------------------------------------------------------------------
# invalid ids and empty state

block touch_empty:
  assert touch.count() == 0
  assert touch.any() == 0.0'f32
  assert touch.x(-1) == 0.0'f32
  assert touch.y(-1) == 0.0'f32
  assert touch.pressure(-1) == 0.0'f32
  assert touch.deltaX(-1) == 0.0'f32
  assert touch.deltaY(-1) == 0.0'f32
  assert touch.down(-1) == 0.0'f32
  assert touch.up(-1) == 0.0'f32
  assert touch.held(-1) == 0.0'f32
  assert touch.tapped(-1) == 0.0'f32
  assert touch.swipeX(-1) == 0.0'f32
  assert touch.swipeY(-1) == 0.0'f32
  assert touch.x(10) == 0.0'f32
  assert touch.pinch() == 0.0'f32
  assert touch.rotate() == 0.0'f32

# ---------------------------------------------------------------------------
# single finger lifecycle: down, held, motion deltas, up, tapped

block touch_lifecycle:
  pumpDown(100'u64, 0.2'f32, 0.3'f32, 0.5'f32)
  # before nextFrame: fingers_count is still the previous frame's count
  assert touch.count() == 0
  assert touch.any() == 0.0'f32
  assert touch.down(0) == 1.0'f32
  assert touch.held(0) == 0.0'f32
  assert touch.up(0) == 0.0'f32
  assert touch.tapped(0) == 0.0'f32
  assert near(touch.x(0), 0.2'f32)
  assert near(touch.y(0), 0.3'f32)
  assert near(touch.pressure(0), 0.5'f32)
  assert near(touch.deltaX(0), 0.0'f32)
  assert near(touch.deltaY(0), 0.0'f32)

  input.nextFrame()
  assert touch.count() == 1
  assert touch.any() == 1.0'f32
  assert touch.down(0) == 0.0'f32
  assert touch.held(0) == 1.0'f32
  assert touch.up(0) == 0.0'f32
  assert touch.tapped(0) == 0.0'f32

  pumpMotion(100'u64, 0.5'f32, 0.35'f32, 0.3'f32, 0.05'f32, 0.6'f32)
  assert near(touch.x(0), 0.5'f32)
  assert near(touch.y(0), 0.35'f32)
  assert near(touch.pressure(0), 0.6'f32)
  assert near(touch.deltaX(0), 0.3'f32)
  assert near(touch.deltaY(0), 0.05'f32)
  assert near(touch.swipeX(0), 0.3'f32)
  assert near(touch.swipeY(0), 0.05'f32)
  assert touch.held(0) == 1.0'f32

  input.nextFrame()
  assert touch.count() == 1
  assert touch.held(0) == 1.0'f32
  # KIT keeps px/py until the next motion event
  assert near(touch.deltaX(0), 0.3'f32)

  pumpMotion(100'u64, 0.55'f32, 0.4'f32, 0.05'f32, 0.05'f32, 0.7'f32)
  assert near(touch.x(0), 0.55'f32)
  assert near(touch.y(0), 0.4'f32)
  assert near(touch.pressure(0), 0.7'f32)
  assert near(touch.deltaX(0), 0.05'f32)
  assert near(touch.deltaY(0), 0.05'f32)
  input.nextFrame()
  assert near(touch.deltaX(0), 0.05'f32)

  pumpUp(100'u64, 0.6'f32, 0.4'f32)
  # immediately after the up event, before nextFrame: up and tapped fire
  assert touch.up(0) == 1.0'f32
  assert touch.tapped(0) == 1.0'f32
  assert touch.down(0) == 0.0'f32
  assert touch.held(0) == 0.0'f32
  assert touch.count() == 1
  assert touch.any() == 1.0'f32
  assert near(touch.x(0), 0.6'f32)
  assert near(touch.y(0), 0.4'f32)
  assert touch.pressure(0) == 0.0'f32
  assert near(touch.deltaX(0), 0.1'f32)
  assert near(touch.deltaY(0), 0.05'f32)
  assert gesture.tap(1) == 1.0'f32
  assert gesture.tap(1) == 1.0'f32  # tap flags are not consumed on read

  input.nextFrame()
  assert touch.count() == 0
  assert touch.any() == 0.0'f32
  assert touch.up(0) == 0.0'f32
  assert touch.tapped(0) == 0.0'f32
  assert touch.held(0) == 0.0'f32
  assert touch.down(0) == 0.0'f32
  assert gesture.tap(1) == 0.0'f32
  assert near(touch.x(0), 0.6'f32)  # KIT leaves finger fields in the slot

# ---------------------------------------------------------------------------
# long press: touch.tapped still fires, gesture.tap does not

block touch_long_press:
  pumpDown(200'u64, 0.4'f32, 0.4'f32, 1.0'f32)
  input.nextFrame()
  for i in 0 ..< 19:
    input.nextFrame()
  pumpUp(200'u64, 0.4'f32, 0.4'f32)
  assert touch.up(0) == 1.0'f32
  assert touch.tapped(0) == 1.0'f32
  assert gesture.tap(1) == 0.0'f32
  assert gesture.doubleTap(1) == 0.0'f32
  input.nextFrame()
  assert touch.count() == 0

# ---------------------------------------------------------------------------
# two fingers: count, tap(2), doubleTap(2), slot reuse

block touch_two_fingers:
  pumpDown(300'u64, 0.1'f32, 0.1'f32, 1.0'f32)
  pumpDown(301'u64, 0.2'f32, 0.2'f32, 1.0'f32)
  assert touch.count() == 0
  assert touch.down(0) == 1.0'f32
  assert touch.down(1) == 1.0'f32
  input.nextFrame()
  assert touch.count() == 2
  assert touch.any() == 1.0'f32
  assert touch.held(0) == 1.0'f32
  assert touch.held(1) == 1.0'f32
  pumpUp(300'u64, 0.1'f32, 0.1'f32)
  assert touch.up(0) == 1.0'f32
  assert touch.tapped(0) == 1.0'f32
  assert touch.held(1) == 1.0'f32
  assert gesture.tap(2) == 1.0'f32
  pumpUp(301'u64, 0.2'f32, 0.2'f32)
  assert touch.up(1) == 1.0'f32
  assert touch.tapped(1) == 1.0'f32
  assert gesture.tap(2) == 1.0'f32
  assert gesture.doubleTap(2) == 1.0'f32
  input.nextFrame()
  assert touch.count() == 0
  assert touch.any() == 0.0'f32
  assert gesture.tap(2) == 0.0'f32
  assert gesture.doubleTap(2) == 0.0'f32

  # freed slot 0 is reused by the next finger
  pumpDown(302'u64, 0.3'f32, 0.3'f32, 1.0'f32)
  assert touch.down(0) == 1.0'f32
  assert touch.down(1) == 0.0'f32
  input.nextFrame()
  assert touch.count() == 1
  pumpUp(302'u64, 0.3'f32, 0.3'f32)
  input.nextFrame()
  assert touch.count() == 0

# ---------------------------------------------------------------------------
# directional swipes (fire once, consume on read) and threshold

block touch_swipes:
  # right
  pumpDown(400'u64, 0.2'f32, 0.2'f32, 1.0'f32)
  input.nextFrame()
  pumpUp(400'u64, 0.5'f32, 0.2'f32)
  assert gesture.swipeRight() == 1.0'f32
  assert gesture.swipeRight() == 0.0'f32
  assert gesture.swipeLeft() == 0.0'f32
  assert gesture.swipeUp() == 0.0'f32
  assert gesture.swipeDown() == 0.0'f32
  input.nextFrame()

  # left
  pumpDown(401'u64, 0.6'f32, 0.5'f32, 1.0'f32)
  input.nextFrame()
  pumpUp(401'u64, 0.2'f32, 0.5'f32)
  assert gesture.swipeLeft() == 1.0'f32
  assert gesture.swipeLeft() == 0.0'f32
  assert gesture.swipeRight() == 0.0'f32
  input.nextFrame()

  # down (y grows downwards)
  pumpDown(402'u64, 0.5'f32, 0.2'f32, 1.0'f32)
  input.nextFrame()
  pumpUp(402'u64, 0.5'f32, 0.5'f32)
  assert gesture.swipeDown() == 1.0'f32
  assert gesture.swipeDown() == 0.0'f32
  assert gesture.swipeUp() == 0.0'f32
  input.nextFrame()

  # up
  pumpDown(403'u64, 0.5'f32, 0.6'f32, 1.0'f32)
  input.nextFrame()
  pumpUp(403'u64, 0.5'f32, 0.2'f32)
  assert gesture.swipeUp() == 1.0'f32
  assert gesture.swipeUp() == 0.0'f32
  assert gesture.swipeDown() == 0.0'f32
  input.nextFrame()

  # exact threshold (0.15) does not count
  pumpDown(404'u64, 0.2'f32, 0.5'f32, 1.0'f32)
  input.nextFrame()
  pumpUp(404'u64, 0.35'f32, 0.5'f32)
  assert gesture.swipeRight() == 0.0'f32
  assert gesture.swipeLeft() == 0.0'f32
  assert gesture.swipeUp() == 0.0'f32
  assert gesture.swipeDown() == 0.0'f32
  input.nextFrame()

# ---------------------------------------------------------------------------
# pinch and rotation from vendored multi-gesture events

block touch_pinch_rotate:
  pumpMulti(0.25'f32, 0.5'f32)
  assert near(touch.pinch(), 0.25'f32)
  assert near(touch.rotate(), 0.5'f32 * (180.0'f32 / 3.14159265'f32))
  pumpMulti(0.1'f32, 0.0'f32)
  assert near(touch.pinch(), 0.35'f32)
  assert near(touch.rotate(), 0.5'f32 * (180.0'f32 / 3.14159265'f32))
  input.nextFrame()
  assert touch.pinch() == 0.0'f32
  assert touch.rotate() == 0.0'f32

# ---------------------------------------------------------------------------
# double tap: one tap, then a second within 300 ms

block gesture_double_tap:
  SDL_Delay(400'u32)
  pumpDown(500'u64, 0.3'f32, 0.3'f32, 1.0'f32)
  input.nextFrame()
  pumpUp(500'u64, 0.3'f32, 0.3'f32)
  assert gesture.tap(1) == 1.0'f32
  assert gesture.doubleTap(1) == 0.0'f32
  input.nextFrame()
  assert gesture.tap(1) == 0.0'f32
  assert gesture.doubleTap(1) == 0.0'f32

  pumpDown(501'u64, 0.3'f32, 0.3'f32, 1.0'f32)
  input.nextFrame()
  pumpUp(501'u64, 0.3'f32, 0.3'f32)
  assert gesture.tap(1) == 1.0'f32
  assert gesture.doubleTap(1) == 1.0'f32
  input.nextFrame()
  assert gesture.tap(1) == 0.0'f32
  assert gesture.doubleTap(1) == 0.0'f32

# ---------------------------------------------------------------------------
# dollar gestures: record/inject events, score and consume, save/load files

block gesture_dollar:
  assert gesture.recognized("square") == 0.0'f32
  assert gesture.record("square") == true
  pumpDollar(GESTURE_DOLLARRECORD, 12345'i64, 0.0'f32)
  pumpDollar(GESTURE_DOLLARGESTURE, 12345'i64, 2.0'f32)
  assert near(gesture.recognized("square"), 0.5'f32)
  assert gesture.recognized("square") == 0.0'f32  # consumed on read
  assert gesture.recognized("SQUARE") == 0.0'f32

  pumpDollar(GESTURE_DOLLARGESTURE, 12345'i64, 0.0'f32)
  assert gesture.recognized("SQUARE") == 1.0'f32  # error <= 0 gives score 1
  assert gesture.recognized("other") == 0.0'f32

  pumpDollar(GESTURE_DOLLARGESTURE, 12345'i64, 4.0'f32)
  input.nextFrame()
  assert gesture.recognized("square") == 0.0'f32  # nextFrame clears scores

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
# vendored gesture library: record a template, save and load it. The touch id
# is high(SDL_TouchID) because KIT's -1 ("all touches") matches only that id
# with the vendored SDL3 header; see the KIT bug comment in gesture.nim.

block vendored_gesture:
  assert SDL_Init(SDL_INIT_EVENTS)
  let tid = high(SDL_TouchID)
  var ev = vendorFingerEvent(SDL_EVENT_FINGER_DOWN, 600'u64, tid, 0.1'f32,
    0.1'f32, 0.0'f32, 0.0'f32, 1.0'f32)
  Kit_GestureProcessEvent(addr ev)
  assert gesture.record("vendored") == true
  var x = 0.1'f32
  var y = 0.1'f32
  for i in 0 ..< 30:
    x += 0.02'f32
    y += 0.015'f32
    ev = vendorFingerEvent(SDL_EVENT_FINGER_MOTION, 600'u64, tid, x, y,
      0.02'f32, 0.015'f32, 1.0'f32)
    Kit_GestureProcessEvent(addr ev)
  ev = vendorFingerEvent(SDL_EVENT_FINGER_UP, 600'u64, tid, x, y,
    0.0'f32, 0.0'f32, 0.0'f32)
  Kit_GestureProcessEvent(addr ev)

  var polled {.noinit.}: SDL_Event
  var gotRecord = false
  while SDL_PollEvent(addr polled):
    if polled.`type` == GESTURE_DOLLARRECORD:
      input.pumpEvent(addr polled)
      gotRecord = true
  assert gotRecord

  # recognize the same stroke again
  ev = vendorFingerEvent(SDL_EVENT_FINGER_DOWN, 601'u64, tid, 0.1'f32,
    0.1'f32, 0.0'f32, 0.0'f32, 1.0'f32)
  Kit_GestureProcessEvent(addr ev)
  x = 0.1'f32
  y = 0.1'f32
  for i in 0 ..< 30:
    x += 0.02'f32
    y += 0.015'f32
    ev = vendorFingerEvent(SDL_EVENT_FINGER_MOTION, 601'u64, tid, x, y,
      0.02'f32, 0.015'f32, 1.0'f32)
    Kit_GestureProcessEvent(addr ev)
  ev = vendorFingerEvent(SDL_EVENT_FINGER_UP, 601'u64, tid, x, y,
    0.0'f32, 0.0'f32, 0.0'f32)
  Kit_GestureProcessEvent(addr ev)

  var gotMatch = false
  while SDL_PollEvent(addr polled):
    if polled.`type` == GESTURE_DOLLARGESTURE:
      input.pumpEvent(addr polled)
      gotMatch = true
  assert gotMatch
  assert gesture.recognized("vendored") > 0.0'f32
  assert gesture.recognized("vendored") == 0.0'f32

  let templateFile = "nimcache/w1-input/tmp/vendor_dollar.bin"
  assert gesture.save(templateFile) == true
  assert gesture.load(templateFile) == true

echo "ok"
