import std/[assertions, syncio]
import kit/[input, keyboard, mouse, gamepad, render, rumble, window]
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

proc gpSet(gid: int; vk: string; now, prev: float32) =
  let s = gamepadState(gid, vk)
  assert s != nil
  s[].now = now
  s[].prev = prev

proc gpSetNow(gid: int; vk: string; value: float32) =
  let s = gamepadState(gid, vk)
  assert s != nil
  s[].now = value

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
  gpSet(0, "lx", 0.8'f32, 0.3'f32)
  gpSet(0, "ly", -0.5'f32, -0.2'f32)
  assert near(gamepad.get(0, "lx"), 0.8'f32)
  assert gamepad.any(0) == 1.0'f32
  assert near(gamepad.delta(0, "lx"), 0.5'f32)
  assert near(gamepad.get(0, "ly"), -0.5'f32)
  assert near(gamepad.delta(0, "ly"), -0.3'f32)
  gpSet(0, "lx", 0.0'f32, 0.0'f32)
  gpSet(0, "ly", 0.0'f32, 0.0'f32)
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
  assert gamepadIndex("^") == int(SDL_GAMEPAD_BUTTON_DPAD_UP)
  assert gamepadIndex("v") == int(SDL_GAMEPAD_BUTTON_DPAD_DOWN)
  assert gamepadIndex("<") == int(SDL_GAMEPAD_BUTTON_DPAD_LEFT)
  assert gamepadIndex(">") == int(SDL_GAMEPAD_BUTTON_DPAD_RIGHT)
  assert gamepadIndex("A") == int(SDL_GAMEPAD_BUTTON_SOUTH)
  assert gamepadIndex("south") == int(SDL_GAMEPAD_BUTTON_SOUTH)
  assert gamepadIndex("cross") == int(SDL_GAMEPAD_BUTTON_SOUTH)
  assert gamepadIndex("B") == int(SDL_GAMEPAD_BUTTON_EAST)
  assert gamepadIndex("east") == int(SDL_GAMEPAD_BUTTON_EAST)
  assert gamepadIndex("circle") == int(SDL_GAMEPAD_BUTTON_EAST)
  assert gamepadIndex("X") == int(SDL_GAMEPAD_BUTTON_WEST)
  assert gamepadIndex("west") == int(SDL_GAMEPAD_BUTTON_WEST)
  assert gamepadIndex("square") == int(SDL_GAMEPAD_BUTTON_WEST)
  assert gamepadIndex("Y") == int(SDL_GAMEPAD_BUTTON_NORTH)
  assert gamepadIndex("north") == int(SDL_GAMEPAD_BUTTON_NORTH)
  assert gamepadIndex("triangle") == int(SDL_GAMEPAD_BUTTON_NORTH)
  assert gamepadIndex("lx") == GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFTX)
  assert gamepadIndex("LY") == GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFTY)
  assert gamepadIndex("rx") == GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHTX)
  assert gamepadIndex("ry") == GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHTY)
  assert gamepadIndex("L2") == GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_LEFT_TRIGGER)
  assert gamepadIndex("R2") == GamepadAxisOfs + int(SDL_GAMEPAD_AXIS_RIGHT_TRIGGER)
  assert gamepadIndex("l1") == int(SDL_GAMEPAD_BUTTON_LEFT_SHOULDER)
  assert gamepadIndex("R1") == int(SDL_GAMEPAD_BUTTON_RIGHT_SHOULDER)
  assert gamepadIndex("l3") == int(SDL_GAMEPAD_BUTTON_LEFT_STICK)
  assert gamepadIndex("R3") == int(SDL_GAMEPAD_BUTTON_RIGHT_STICK)
  assert gamepadIndex("start") == int(SDL_GAMEPAD_BUTTON_START)
  assert gamepadIndex("BACK") == int(SDL_GAMEPAD_BUTTON_BACK)
  assert gamepadIndex("guide") == int(SDL_GAMEPAD_BUTTON_GUIDE)
  assert gamepadIndex("not-a-button") == -1
  assert gamepadIndex("") == -1

  gpSetNow(0, "A", 1.0'f32)
  assert gamepad.get(0, "A") == 1.0'f32
  assert gamepad.get(0, "south") == 1.0'f32
  assert gamepad.get(0, "cross") == 1.0'f32
  assert gamepad.any(0) == 1.0'f32
  gpSetNow(0, "A", 0.0'f32)

  gpSetNow(0, "B", 1.0'f32)
  assert gamepad.get(0, "east") == 1.0'f32
  assert gamepad.get(0, "circle") == 1.0'f32
  gpSetNow(0, "B", 0.0'f32)

  gpSetNow(0, "X", 1.0'f32)
  assert gamepad.get(0, "west") == 1.0'f32
  assert gamepad.get(0, "square") == 1.0'f32
  gpSetNow(0, "X", 0.0'f32)

  gpSetNow(0, "Y", 1.0'f32)
  assert gamepad.get(0, "north") == 1.0'f32
  assert gamepad.get(0, "triangle") == 1.0'f32
  gpSetNow(0, "Y", 0.0'f32)

  gpSetNow(0, "L2", 0.5'f32)
  assert gamepad.get(0, "l2") == 0.5'f32
  assert gamepad.any(0) == 1.0'f32
  gpSetNow(0, "L2", 0.0'f32)

  assert gamepad.any(0) == 0.0'f32
  assert gamepad.get(0, "") == 0.0'f32

# ---------------------------------------------------------------------------
# mouse cursor shapes after render.open; runs under the dummy video driver

block mouse_cursor:
  assert render.open(320, 240, 0.5'f32, 0'u64)
  assert window.handle() != nil
  assert mouse.cursor() == 1
  assert mouse.cursor(-1) == 1
  assert mouse.cursor(0) == 0
  assert mouse.cursor() == 0
  assert SDL_GetWindowRelativeMouseMode(window.handle())
  assert not SDL_CursorVisible()
  assert mouse.cursor(2) == 2
  assert mouse.cursor() == 2
  assert not SDL_GetWindowRelativeMouseMode(window.handle())
  assert SDL_CursorVisible()
  assert mouse.cursor(3) == 3
  assert mouse.cursor(4) == 4
  assert mouse.cursor(5) == 5
  assert mouse.cursor(6) == 6
  assert mouse.cursor(7) == 7
  assert mouse.cursor(8) == 8
  assert mouse.cursor(9) == 0
  assert SDL_GetWindowRelativeMouseMode(window.handle())
  assert mouse.cursor(-7) == 0
  assert mouse.cursor(10) == 1
  assert not SDL_GetWindowRelativeMouseMode(window.handle())
  assert mouse.cursor(1) == 1

echo "ok"
