import std/[assertions, syncio]
import kit/[input, keyboard, mouse, gamepad, rumble]
import kit/ffi/[sdl_core, sdl_input]

func near(got, exp: float32): bool =
  got >= exp - 0.001'f32 and got <= exp + 0.001'f32

proc scancode(name: string): SDL_Scancode =
  var n = name
  result = SDL_GetScancodeFromName(n.toCString)

proc keyEvent(sc: SDL_Scancode; down: bool; repeat = false): SDL_Event =
  var ev = default(SDL_Event)
  var kind = SDL_EVENT_KEY_UP
  if down:
    kind = SDL_EVENT_KEY_DOWN
  ev.`type` = kind
  ev.key.`type` = kind
  ev.key.scancode = sc
  ev.key.down = down
  ev.key.repeat = repeat
  result = ev

proc buttonEvent(button: int; down: bool): SDL_Event =
  var ev = default(SDL_Event)
  var kind = SDL_EVENT_MOUSE_BUTTON_UP
  if down:
    kind = SDL_EVENT_MOUSE_BUTTON_DOWN
  ev.`type` = kind
  ev.button.`type` = kind
  ev.button.button = uint8(button)
  ev.button.down = down
  result = ev

proc motionEvent(x, y: float32): SDL_Event =
  var ev = default(SDL_Event)
  ev.`type` = SDL_EVENT_MOUSE_MOTION
  ev.motion.`type` = SDL_EVENT_MOUSE_MOTION
  ev.motion.x = x
  ev.motion.y = y
  result = ev

proc wheelEvent(y: float32): SDL_Event =
  var ev = default(SDL_Event)
  ev.`type` = SDL_EVENT_MOUSE_WHEEL
  ev.wheel.`type` = SDL_EVENT_MOUSE_WHEEL
  ev.wheel.y = y
  result = ev

proc gpadButtonEvent(button: int; which: SDL_JoystickID;
    down: bool): SDL_Event =
  var ev = default(SDL_Event)
  var kind = SDL_EVENT_GAMEPAD_BUTTON_UP
  if down:
    kind = SDL_EVENT_GAMEPAD_BUTTON_DOWN
  ev.`type` = kind
  ev.gbutton.`type` = kind
  ev.gbutton.button = uint8(button)
  ev.gbutton.which = which
  ev.gbutton.down = down
  result = ev

proc gpadAxisEvent(axis: int; value: int16; which: SDL_JoystickID): SDL_Event =
  var ev = default(SDL_Event)
  ev.`type` = SDL_EVENT_GAMEPAD_AXIS_MOTION
  ev.gaxis.`type` = SDL_EVENT_GAMEPAD_AXIS_MOTION
  ev.gaxis.axis = uint8(axis)
  ev.gaxis.value = value
  ev.gaxis.which = which
  result = ev

proc gpadDeviceEvent(kind: uint32; which: SDL_JoystickID): SDL_Event =
  var ev = default(SDL_Event)
  ev.`type` = kind
  ev.gdevice.`type` = kind
  ev.gdevice.which = which
  result = ev

proc clearGamepad(gid: int) =
  let gp = gamepadStates(gid)
  for i in 0 ..< InputMaxGp:
    gp[i] = default(InputState)

proc pumpKey(name: string; down: bool; repeat = false) =
  var ev = keyEvent(scancode(name), down, repeat)
  input.pumpEvent(addr ev)

# ---------------------------------------------------------------------------
# KIT self-test: keyboard (frames 0..3 of kit.input.h AUTOTEST)

block keyboard_selftest:
  pumpKey("a", true)
  assert keyboard.down("a") == 1.0'f32
  assert keyboard.held("a") == 1.0'f32
  assert keyboard.up("a") == 0.0'f32
  assert keyboard.idle("a") == 0.0'f32
  assert keyboard.any() == 1.0'f32

  input.nextFrame()
  assert keyboard.down("a") == 0.0'f32
  assert keyboard.held("a") == 1.0'f32

  input.nextFrame()
  pumpKey("a", false)
  pumpKey("b", true)
  assert keyboard.up("a") == 1.0'f32
  assert keyboard.down("b") == 1.0'f32
  assert keyboard.tapped("a") == 1.0'f32

  input.nextFrame()
  pumpKey("a", true)

# ---------------------------------------------------------------------------
# KIT self-test: gamepad state and delta (direct state, no device needed)

block gamepad_selftest:
  let gp = gamepadStates(0)
  let lx = GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFTX)
  let ly = GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFTY)
  gp[lx].now = 0.8'f32
  gp[lx].prev = 0.3'f32
  gp[ly].now = -0.5'f32
  gp[ly].prev = -0.2'f32
  assert near(gamepad.get(0, "lx"), 0.8'f32)
  assert gamepad.any(0) == 1.0'f32
  assert near(gamepad.delta(0, "lx"), 0.5'f32)
  assert near(gamepad.get(0, "ly"), -0.5'f32)
  assert near(gamepad.delta(0, "ly"), -0.3'f32)
  clearGamepad(0)
  assert gamepad.get(0, "lx") == 0.0'f32
  assert gamepad.any(0) == 0.0'f32

# ---------------------------------------------------------------------------
# KIT self-test: rumble calls without a device return false

block rumble_no_device:
  assert rumble.device(0.8'f32, 300) == false
  assert rumble.device(0.0'f32, 0) == false
  assert rumble.motors(0, 1.0'f32, 1.0'f32, 500) == false
  assert rumble.motors(0, 0.3'f32, 0.7'f32, 200) == false
  assert rumble.motors(0, 0.0'f32, 0.0'f32, 0) == false
  assert rumble.triggers(0, 0.5'f32, 0.5'f32, 200) == false
  assert rumble.triggers(0, 0.0'f32, 0.0'f32, 0) == false
  assert rumble.motors(-1, 1.0'f32, 1.0'f32, 100) == false
  assert rumble.motors(4, 1.0'f32, 1.0'f32, 100) == false
  assert rumble.triggers(99, 1.0'f32, 1.0'f32, 100) == false

# cleanup the keys left down by the keyboard self-test
block cleanup_selftest_keys:
  pumpKey("a", false)
  pumpKey("b", false)
  input.nextFrame()

# ---------------------------------------------------------------------------
# keyboard: repeat, key-repeat events, invalid names

block keyboard_repeat:
  pumpKey("c", true)
  assert keyboard.down("c") == 1.0'f32
  assert keyboard.held("c") == 1.0'f32
  assert keyboard.repeat("c", 0) == 1.0'f32   # hf = 0
  assert keyboard.repeat("c", 1) == 0.0'f32
  input.nextFrame()                           # hf = 1
  assert keyboard.down("c") == 0.0'f32
  assert keyboard.held("c") == 1.0'f32
  assert keyboard.repeat("c", 0) == 0.0'f32
  assert keyboard.repeat("c", 1) == 0.0'f32
  input.nextFrame()                           # hf = 2
  assert keyboard.repeat("c", 0) == 0.0'f32
  input.nextFrame()                           # hf = 3
  assert keyboard.repeat("c", 0) == 0.0'f32
  input.nextFrame()                           # hf = 4
  assert keyboard.repeat("c", 0) == 1.0'f32
  assert keyboard.repeat("c", 4) == 1.0'f32
  assert keyboard.repeat("c", 5) == 0.0'f32
  input.nextFrame()                           # hf = 5
  assert keyboard.repeat("c", 0) == 0.0'f32
  pumpKey("c", false)
  input.nextFrame()
  assert keyboard.idle("c") == 1.0'f32

block keyboard_repeat_event:
  pumpKey("d", true)
  input.nextFrame()
  assert keyboard.held("d") == 1.0'f32
  pumpKey("d", true, repeat = true)
  assert keyboard.held("d") == 1.0'f32
  assert keyboard.down("d") == 0.0'f32
  pumpKey("d", false)
  assert keyboard.up("d") == 1.0'f32
  input.nextFrame()
  assert keyboard.idle("d") == 1.0'f32
  # a repeat key-down while released must not set the key
  pumpKey("d", true, repeat = true)
  assert keyboard.get("d") == 0.0'f32
  assert keyboard.down("d") == 0.0'f32
  assert keyboard.idle("d") == 1.0'f32
  input.nextFrame()

block keyboard_names:
  pumpKey("escape", true)
  assert keyboard.down("escape") == 1.0'f32
  assert keyboard.down("ESCAPE") == 1.0'f32
  assert keyboard.down("") == 0.0'f32
  assert keyboard.idle("") == 1.0'f32
  pumpKey("escape", false)
  input.nextFrame()
  assert keyboard.get("not-a-key") == 0.0'f32
  assert keyboard.up("not-a-key") == 0.0'f32
  assert keyboard.down("not-a-key") == 0.0'f32
  assert keyboard.idle("not-a-key") == 1.0'f32
  assert keyboard.held("not-a-key") == 0.0'f32
  assert keyboard.tapped("not-a-key") == 0.0'f32
  assert keyboard.repeat("not-a-key", 0) == 0.0'f32
  assert keyboard.any() == 0.0'f32

# ---------------------------------------------------------------------------
# mouse: buttons, aliases, edges, motion, wheel

block mouse_buttons:
  var ev = buttonEvent(1, true)
  input.pumpEvent(addr ev)
  assert mouse.down("left") == 1.0'f32
  assert mouse.down("lmb") == 1.0'f32
  assert mouse.down("l") == 1.0'f32
  assert mouse.down("LEFT") == 1.0'f32
  assert mouse.held("left") == 1.0'f32
  assert mouse.get("left") == 1.0'f32
  assert mouse.up("left") == 0.0'f32
  assert mouse.idle("left") == 0.0'f32
  assert mouse.any() == 1.0'f32
  assert near(mouse.delta("left"), 1.0'f32)
  input.nextFrame()
  assert mouse.down("left") == 0.0'f32
  assert mouse.held("left") == 1.0'f32
  assert near(mouse.delta("left"), 0.0'f32)
  ev = buttonEvent(1, false)
  input.pumpEvent(addr ev)
  assert mouse.up("left") == 1.0'f32
  assert mouse.tapped("left") == 1.0'f32
  assert mouse.held("left") == 0.0'f32
  assert mouse.idle("left") == 0.0'f32
  input.nextFrame()
  assert mouse.up("left") == 0.0'f32
  assert mouse.tapped("left") == 0.0'f32
  assert mouse.idle("left") == 1.0'f32
  assert mouse.any() == 0.0'f32

block mouse_aliases:
  # button index 2: middle
  var ev = buttonEvent(2, true)
  input.pumpEvent(addr ev)
  assert mouse.down("middle") == 1.0'f32
  assert mouse.down("mmb") == 1.0'f32
  assert mouse.down("m") == 1.0'f32
  ev = buttonEvent(2, false)
  input.pumpEvent(addr ev)
  input.nextFrame()
  # button index 3: right
  ev = buttonEvent(3, true)
  input.pumpEvent(addr ev)
  assert mouse.down("right") == 1.0'f32
  assert mouse.down("rmb") == 1.0'f32
  assert mouse.down("r") == 1.0'f32
  ev = buttonEvent(3, false)
  input.pumpEvent(addr ev)
  input.nextFrame()
  # button index 4: x1 / "1"
  ev = buttonEvent(4, true)
  input.pumpEvent(addr ev)
  assert mouse.down("x1") == 1.0'f32
  assert mouse.down("1") == 1.0'f32
  ev = buttonEvent(4, false)
  input.pumpEvent(addr ev)
  input.nextFrame()
  # button index 5: x2 / "2"
  ev = buttonEvent(5, true)
  input.pumpEvent(addr ev)
  assert mouse.down("x2") == 1.0'f32
  assert mouse.down("2") == 1.0'f32
  ev = buttonEvent(5, false)
  input.pumpEvent(addr ev)
  input.nextFrame()
  assert mouse.any() == 0.0'f32
  assert mouse.get("not-a-button") == 0.0'f32
  assert mouse.delta("not-a-button") == 0.0'f32
  assert mouse.up("not-a-button") == 0.0'f32
  assert mouse.down("not-a-button") == 0.0'f32
  assert mouse.idle("not-a-button") == 1.0'f32
  assert mouse.held("not-a-button") == 0.0'f32
  assert mouse.tapped("not-a-button") == 0.0'f32
  assert mouse.repeat("not-a-button", 0) == 0.0'f32

block mouse_motion_wheel:
  var ev = motionEvent(120.5'f32, 80.25'f32)
  input.pumpEvent(addr ev)
  assert near(mouse.get("x"), 120.5'f32)
  assert near(mouse.get("y"), 80.25'f32)
  assert near(mouse.delta("x"), 120.5'f32)
  assert near(mouse.delta("y"), 80.25'f32)
  input.nextFrame()
  assert near(mouse.get("x"), 120.5'f32)
  assert near(mouse.delta("x"), 0.0'f32)
  ev = motionEvent(140.0'f32, 70.0'f32)
  input.pumpEvent(addr ev)
  assert near(mouse.get("x"), 140.0'f32)
  assert near(mouse.delta("x"), 19.5'f32)
  assert near(mouse.get("y"), 70.0'f32)
  assert near(mouse.delta("y"), -10.25'f32)
  input.nextFrame()

  ev = wheelEvent(1.5'f32)
  input.pumpEvent(addr ev)
  ev = wheelEvent(0.25'f32)
  input.pumpEvent(addr ev)
  assert near(mouse.get("wheel"), 1.75'f32)
  assert near(mouse.get("w"), 1.75'f32)
  assert near(mouse.delta("wheel"), 1.75'f32)
  input.nextFrame()
  assert near(mouse.get("wheel"), 0.0'f32)
  # KIT bug: wheel is cleared after prev=now, so the next delta is negated
  assert near(mouse.delta("wheel"), -1.75'f32)
  input.nextFrame()
  assert near(mouse.delta("wheel"), 0.0'f32)

# ---------------------------------------------------------------------------
# gamepad: not-connected values, ignored synthetic events, aliases

block gamepad_no_device:
  assert gamepad.connected(0) == 0.0'f32
  assert gamepad.connected(-1) == 0.0'f32
  assert gamepad.connected(4) == 0.0'f32
  assert gamepad.get(0, "south") == 0.0'f32
  assert gamepad.delta(0, "lx") == 0.0'f32
  assert gamepad.up(0, "south") == 0.0'f32
  assert gamepad.down(0, "south") == 0.0'f32
  assert gamepad.idle(0, "south") == 1.0'f32
  assert gamepad.held(0, "south") == 0.0'f32
  assert gamepad.tapped(0, "south") == 0.0'f32
  assert gamepad.repeat(0, "south", 0) == 0.0'f32
  assert gamepad.any(0) == 0.0'f32
  assert gamepad.get(99, "south") == 0.0'f32
  assert gamepad.idle(99, "south") == 1.0'f32
  assert gamepad.any(99) == 0.0'f32
  assert gamepad.get(0, "not-a-button") == 0.0'f32
  assert gamepad.idle(0, "not-a-button") == 1.0'f32

  # synthetic gamepad events are ignored when no matching gamepad is open
  var ev = gpadButtonEvent(int(SDL_GAMEPAD_BUTTON_SOUTH), 1'u32, true)
  input.pumpEvent(addr ev)
  assert gamepad.down(0, "south") == 0.0'f32
  assert gamepad.any(0) == 0.0'f32
  ev = gpadAxisEvent(int(SDL_GAMEPAD_AXIS_LEFTX), 20000'i16, 1'u32)
  input.pumpEvent(addr ev)
  assert near(gamepad.get(0, "lx"), 0.0'f32)
  ev = gpadDeviceEvent(SDL_EVENT_GAMEPAD_ADDED, 1'u32)
  input.pumpEvent(addr ev)
  ev = gpadDeviceEvent(SDL_EVENT_GAMEPAD_REMOVED, 1'u32)
  input.pumpEvent(addr ev)
  assert gamepad.connected(0) == 0.0'f32

block gamepad_aliases:
  let gp = gamepadStates(0)
  gp[int(SDL_GAMEPAD_BUTTON_SOUTH)].now = 1.0'f32
  assert gamepad.get(0, "A") == 1.0'f32
  assert gamepad.get(0, "south") == 1.0'f32
  assert gamepad.get(0, "cross") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_SOUTH)].now = 0.0'f32

  gp[int(SDL_GAMEPAD_BUTTON_EAST)].now = 1.0'f32
  assert gamepad.get(0, "B") == 1.0'f32
  assert gamepad.get(0, "east") == 1.0'f32
  assert gamepad.get(0, "circle") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_EAST)].now = 0.0'f32

  gp[int(SDL_GAMEPAD_BUTTON_WEST)].now = 1.0'f32
  assert gamepad.get(0, "X") == 1.0'f32
  assert gamepad.get(0, "west") == 1.0'f32
  assert gamepad.get(0, "square") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_WEST)].now = 0.0'f32

  gp[int(SDL_GAMEPAD_BUTTON_NORTH)].now = 1.0'f32
  assert gamepad.get(0, "Y") == 1.0'f32
  assert gamepad.get(0, "north") == 1.0'f32
  assert gamepad.get(0, "triangle") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_NORTH)].now = 0.0'f32

  gp[int(SDL_GAMEPAD_BUTTON_DPAD_UP)].now = 1.0'f32
  assert gamepad.get(0, "^") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_DPAD_UP)].now = 0.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_DPAD_DOWN)].now = 1.0'f32
  assert gamepad.get(0, "v") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_DPAD_DOWN)].now = 0.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_DPAD_LEFT)].now = 1.0'f32
  assert gamepad.get(0, "<") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_DPAD_LEFT)].now = 0.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_DPAD_RIGHT)].now = 1.0'f32
  assert gamepad.get(0, ">") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_DPAD_RIGHT)].now = 0.0'f32

  gp[int(SDL_GAMEPAD_BUTTON_LEFT_SHOULDER)].now = 1.0'f32
  assert gamepad.get(0, "L1") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_LEFT_SHOULDER)].now = 0.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER)].now = 1.0'f32
  assert gamepad.get(0, "R1") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER)].now = 0.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_LEFT_STICK)].now = 1.0'f32
  assert gamepad.get(0, "L3") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_LEFT_STICK)].now = 0.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_RIGHT_STICK)].now = 1.0'f32
  assert gamepad.get(0, "R3") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_RIGHT_STICK)].now = 0.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_START)].now = 1.0'f32
  assert gamepad.get(0, "start") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_START)].now = 0.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_BACK)].now = 1.0'f32
  assert gamepad.get(0, "back") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_BACK)].now = 0.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_GUIDE)].now = 1.0'f32
  assert gamepad.get(0, "guide") == 1.0'f32
  gp[int(SDL_GAMEPAD_BUTTON_GUIDE)].now = 0.0'f32

  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFTX)].now = 1.0'f32
  assert gamepad.get(0, "lx") == 1.0'f32
  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFTX)].now = 0.0'f32
  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFTY)].now = 1.0'f32
  assert gamepad.get(0, "ly") == 1.0'f32
  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFTY)].now = 0.0'f32
  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHTX)].now = 1.0'f32
  assert gamepad.get(0, "rx") == 1.0'f32
  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHTX)].now = 0.0'f32
  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHTY)].now = 1.0'f32
  assert gamepad.get(0, "ry") == 1.0'f32
  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHTY)].now = 0.0'f32
  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFT_TRIGGER)].now = 1.0'f32
  assert gamepad.get(0, "L2") == 1.0'f32
  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFT_TRIGGER)].now = 0.0'f32
  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHT_TRIGGER)].now = 1.0'f32
  assert gamepad.get(0, "R2") == 1.0'f32
  gp[GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHT_TRIGGER)].now = 0.0'f32

  assert gamepad.any(0) == 0.0'f32
  assert gamepad.get(0, "") == 0.0'f32

echo "ok"
