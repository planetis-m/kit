import std/[assertions, syncio]
import kit/[input, keyboard, mouse, gamepad, render, rumble, window]
import kit/ffi/[sdl_core, sdl_input]

func near(got, exp: float32): bool =
  got >= exp - 0.001 and got <= exp + 0.001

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
  assert keyboard.down("a") == 1
  assert keyboard.held("a") == 1
  assert keyboard.up("a") == 0
  assert keyboard.idle("a") == 0
  assert keyboard.any() == 1

  input.nextFrame()
  assert keyboard.down("a") == 0
  assert keyboard.held("a") == 1

  input.nextFrame()
  pumpKey("a", false)
  pumpKey("b", true)
  assert keyboard.up("a") == 1
  assert keyboard.down("b") == 1
  assert keyboard.tapped("a") == 1

  input.nextFrame()
  pumpKey("a", true)

# ---------------------------------------------------------------------------
# KIT self-test: gamepad state and delta (direct state, no device needed)

block gamepad_selftest:
  gpSet(0, "lx", 0.8, 0.3)
  gpSet(0, "ly", -0.5, -0.2)
  assert near(gamepad.get(0, "lx"), 0.8)
  assert gamepad.any(0) == 1
  assert near(gamepad.delta(0, "lx"), 0.5)
  assert near(gamepad.get(0, "ly"), -0.5)
  assert near(gamepad.delta(0, "ly"), -0.3)
  gpSet(0, "lx", 0, 0)
  gpSet(0, "ly", 0, 0)
  assert gamepad.get(0, "lx") == 0
  assert gamepad.any(0) == 0

# ---------------------------------------------------------------------------
# KIT self-test: rumble calls without a device return false

block rumble_no_device:
  assert rumble.device(0.8, 300) == false
  assert rumble.device(0, 0) == false
  assert rumble.motors(0, 1, 1, 500) == false
  assert rumble.motors(0, 0.3, 0.7, 200) == false
  assert rumble.motors(0, 0, 0, 0) == false
  assert rumble.triggers(0, 0.5, 0.5, 200) == false
  assert rumble.triggers(0, 0, 0, 0) == false
  assert rumble.motors(-1, 1, 1, 100) == false
  assert rumble.motors(4, 1, 1, 100) == false
  assert rumble.triggers(99, 1, 1, 100) == false

# cleanup the keys left down by the keyboard self-test
block cleanup_selftest_keys:
  pumpKey("a", false)
  pumpKey("b", false)
  input.nextFrame()

# ---------------------------------------------------------------------------
# keyboard: repeat, key-repeat events, invalid names

block keyboard_repeat:
  pumpKey("c", true)
  assert keyboard.down("c") == 1
  assert keyboard.held("c") == 1
  assert keyboard.repeat("c", 0) == 1   # hf = 0
  assert keyboard.repeat("c", 1) == 0
  input.nextFrame()                           # hf = 1
  assert keyboard.down("c") == 0
  assert keyboard.held("c") == 1
  assert keyboard.repeat("c", 0) == 0
  assert keyboard.repeat("c", 1) == 0
  input.nextFrame()                           # hf = 2
  assert keyboard.repeat("c", 0) == 0
  input.nextFrame()                           # hf = 3
  assert keyboard.repeat("c", 0) == 0
  input.nextFrame()                           # hf = 4
  assert keyboard.repeat("c", 0) == 1
  assert keyboard.repeat("c", 4) == 1
  assert keyboard.repeat("c", 5) == 0
  input.nextFrame()                           # hf = 5
  assert keyboard.repeat("c", 0) == 0
  pumpKey("c", false)
  input.nextFrame()
  assert keyboard.idle("c") == 1

block keyboard_repeat_event:
  pumpKey("d", true)
  input.nextFrame()
  assert keyboard.held("d") == 1
  pumpKey("d", true, repeat = true)
  assert keyboard.held("d") == 1
  assert keyboard.down("d") == 0
  pumpKey("d", false)
  assert keyboard.up("d") == 1
  input.nextFrame()
  assert keyboard.idle("d") == 1
  # a repeat key-down while released must not set the key
  pumpKey("d", true, repeat = true)
  assert keyboard.get("d") == 0
  assert keyboard.down("d") == 0
  assert keyboard.idle("d") == 1
  input.nextFrame()

block keyboard_names:
  pumpKey("escape", true)
  assert keyboard.down("escape") == 1
  assert keyboard.down("ESCAPE") == 1
  assert keyboard.down("") == 0
  assert keyboard.idle("") == 1
  pumpKey("escape", false)
  input.nextFrame()
  assert keyboard.get("not-a-key") == 0
  assert keyboard.up("not-a-key") == 0
  assert keyboard.down("not-a-key") == 0
  assert keyboard.idle("not-a-key") == 1
  assert keyboard.held("not-a-key") == 0
  assert keyboard.tapped("not-a-key") == 0
  assert keyboard.repeat("not-a-key", 0) == 0
  assert keyboard.any() == 0

# ---------------------------------------------------------------------------
# mouse: buttons, aliases, edges, motion, wheel

block mouse_buttons:
  var ev = buttonEvent(1, true)
  input.pumpEvent(addr ev)
  assert mouse.down("left") == 1
  assert mouse.down("lmb") == 1
  assert mouse.down("l") == 1
  assert mouse.down("LEFT") == 1
  assert mouse.held("left") == 1
  assert mouse.get("left") == 1
  assert mouse.up("left") == 0
  assert mouse.idle("left") == 0
  assert mouse.any() == 1
  assert near(mouse.delta("left"), 1)
  input.nextFrame()
  assert mouse.down("left") == 0
  assert mouse.held("left") == 1
  assert near(mouse.delta("left"), 0)
  ev = buttonEvent(1, false)
  input.pumpEvent(addr ev)
  assert mouse.up("left") == 1
  assert mouse.tapped("left") == 1
  assert mouse.held("left") == 0
  assert mouse.idle("left") == 0
  input.nextFrame()
  assert mouse.up("left") == 0
  assert mouse.tapped("left") == 0
  assert mouse.idle("left") == 1
  assert mouse.any() == 0

block mouse_aliases:
  # button index 2: middle
  var ev = buttonEvent(2, true)
  input.pumpEvent(addr ev)
  assert mouse.down("middle") == 1
  assert mouse.down("mmb") == 1
  assert mouse.down("m") == 1
  ev = buttonEvent(2, false)
  input.pumpEvent(addr ev)
  input.nextFrame()
  # button index 3: right
  ev = buttonEvent(3, true)
  input.pumpEvent(addr ev)
  assert mouse.down("right") == 1
  assert mouse.down("rmb") == 1
  assert mouse.down("r") == 1
  ev = buttonEvent(3, false)
  input.pumpEvent(addr ev)
  input.nextFrame()
  # button index 4: x1 / "1"
  ev = buttonEvent(4, true)
  input.pumpEvent(addr ev)
  assert mouse.down("x1") == 1
  assert mouse.down("1") == 1
  ev = buttonEvent(4, false)
  input.pumpEvent(addr ev)
  input.nextFrame()
  # button index 5: x2 / "2"
  ev = buttonEvent(5, true)
  input.pumpEvent(addr ev)
  assert mouse.down("x2") == 1
  assert mouse.down("2") == 1
  ev = buttonEvent(5, false)
  input.pumpEvent(addr ev)
  input.nextFrame()
  assert mouse.any() == 0
  assert mouse.get("not-a-button") == 0
  assert mouse.delta("not-a-button") == 0
  assert mouse.up("not-a-button") == 0
  assert mouse.down("not-a-button") == 0
  assert mouse.idle("not-a-button") == 1
  assert mouse.held("not-a-button") == 0
  assert mouse.tapped("not-a-button") == 0
  assert mouse.repeat("not-a-button", 0) == 0

block mouse_motion_wheel:
  var ev = motionEvent(120.5, 80.25)
  input.pumpEvent(addr ev)
  assert near(mouse.get("x"), 120.5)
  assert near(mouse.get("y"), 80.25)
  assert near(mouse.delta("x"), 120.5)
  assert near(mouse.delta("y"), 80.25)
  input.nextFrame()
  assert near(mouse.get("x"), 120.5)
  assert near(mouse.delta("x"), 0)
  ev = motionEvent(140, 70)
  input.pumpEvent(addr ev)
  assert near(mouse.get("x"), 140)
  assert near(mouse.delta("x"), 19.5)
  assert near(mouse.get("y"), 70)
  assert near(mouse.delta("y"), -10.25)
  input.nextFrame()

  ev = wheelEvent(1.5)
  input.pumpEvent(addr ev)
  ev = wheelEvent(0.25)
  input.pumpEvent(addr ev)
  assert near(mouse.get("wheel"), 1.75)
  assert near(mouse.get("w"), 1.75)
  assert near(mouse.delta("wheel"), 1.75)
  input.nextFrame()
  assert near(mouse.get("wheel"), 0)
  # KIT bug: wheel is cleared after prev=now, so the next delta is negated
  assert near(mouse.delta("wheel"), -1.75)
  input.nextFrame()
  assert near(mouse.delta("wheel"), 0)

# ---------------------------------------------------------------------------
# gamepad: not-connected values, ignored synthetic events, aliases

block gamepad_no_device:
  assert gamepad.connected(0) == 0
  assert gamepad.connected(-1) == 0
  assert gamepad.connected(4) == 0
  assert gamepad.get(0, "south") == 0
  assert gamepad.delta(0, "lx") == 0
  assert gamepad.up(0, "south") == 0
  assert gamepad.down(0, "south") == 0
  assert gamepad.idle(0, "south") == 1
  assert gamepad.held(0, "south") == 0
  assert gamepad.tapped(0, "south") == 0
  assert gamepad.repeat(0, "south", 0) == 0
  assert gamepad.any(0) == 0
  assert gamepad.get(99, "south") == 0
  assert gamepad.idle(99, "south") == 1
  assert gamepad.any(99) == 0
  assert gamepad.get(0, "not-a-button") == 0
  assert gamepad.idle(0, "not-a-button") == 1

  # synthetic gamepad events are ignored when no matching gamepad is open
  var ev = gpadButtonEvent(int(SDL_GAMEPAD_BUTTON_SOUTH), 1, true)
  input.pumpEvent(addr ev)
  assert gamepad.down(0, "south") == 0
  assert gamepad.any(0) == 0
  ev = gpadAxisEvent(int(SDL_GAMEPAD_AXIS_LEFTX), 20000, 1)
  input.pumpEvent(addr ev)
  assert near(gamepad.get(0, "lx"), 0)
  ev = gpadDeviceEvent(SDL_EVENT_GAMEPAD_ADDED, 1)
  input.pumpEvent(addr ev)
  ev = gpadDeviceEvent(SDL_EVENT_GAMEPAD_REMOVED, 1)
  input.pumpEvent(addr ev)
  assert gamepad.connected(0) == 0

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

  gpSetNow(0, "A", 1)
  assert gamepad.get(0, "A") == 1
  assert gamepad.get(0, "south") == 1
  assert gamepad.get(0, "cross") == 1
  assert gamepad.any(0) == 1
  gpSetNow(0, "A", 0)

  gpSetNow(0, "B", 1)
  assert gamepad.get(0, "east") == 1
  assert gamepad.get(0, "circle") == 1
  gpSetNow(0, "B", 0)

  gpSetNow(0, "X", 1)
  assert gamepad.get(0, "west") == 1
  assert gamepad.get(0, "square") == 1
  gpSetNow(0, "X", 0)

  gpSetNow(0, "Y", 1)
  assert gamepad.get(0, "north") == 1
  assert gamepad.get(0, "triangle") == 1
  gpSetNow(0, "Y", 0)

  gpSetNow(0, "L2", 0.5)
  assert gamepad.get(0, "l2") == 0.5
  assert gamepad.any(0) == 1
  gpSetNow(0, "L2", 0)

  assert gamepad.any(0) == 0
  assert gamepad.get(0, "") == 0

# ---------------------------------------------------------------------------
# SDL input constants and helpers

block sdl_input_constants:
  assert SDLK_EXTENDED_MASK == 0x20000000
  assert SDLK_SCANCODE_MASK == 0x40000000
  assert SDLK_UNKNOWN == 0x00000000
  assert SDLK_RETURN == 0x0000000d
  assert SDLK_ESCAPE == 0x0000001b
  assert SDLK_BACKSPACE == 0x00000008
  assert SDLK_TAB == 0x00000009
  assert SDLK_SPACE == 0x00000020
  assert SDLK_EXCLAIM == 0x00000021
  assert SDLK_DBLAPOSTROPHE == 0x00000022
  assert SDLK_HASH == 0x00000023
  assert SDLK_DOLLAR == 0x00000024
  assert SDLK_PERCENT == 0x00000025
  assert SDLK_AMPERSAND == 0x00000026
  assert SDLK_APOSTROPHE == 0x00000027
  assert SDLK_LEFTPAREN == 0x00000028
  assert SDLK_RIGHTPAREN == 0x00000029
  assert SDLK_ASTERISK == 0x0000002a
  assert SDLK_PLUS == 0x0000002b
  assert SDLK_COMMA == 0x0000002c
  assert SDLK_MINUS == 0x0000002d
  assert SDLK_PERIOD == 0x0000002e
  assert SDLK_SLASH == 0x0000002f
  assert SDLK_0 == 0x00000030
  assert SDLK_1 == 0x00000031
  assert SDLK_2 == 0x00000032
  assert SDLK_3 == 0x00000033
  assert SDLK_4 == 0x00000034
  assert SDLK_5 == 0x00000035
  assert SDLK_6 == 0x00000036
  assert SDLK_7 == 0x00000037
  assert SDLK_8 == 0x00000038
  assert SDLK_9 == 0x00000039
  assert SDLK_COLON == 0x0000003a
  assert SDLK_SEMICOLON == 0x0000003b
  assert SDLK_LESS == 0x0000003c
  assert SDLK_EQUALS == 0x0000003d
  assert SDLK_GREATER == 0x0000003e
  assert SDLK_QUESTION == 0x0000003f
  assert SDLK_AT == 0x00000040
  assert SDLK_LEFTBRACKET == 0x0000005b
  assert SDLK_BACKSLASH == 0x0000005c
  assert SDLK_RIGHTBRACKET == 0x0000005d
  assert SDLK_CARET == 0x0000005e
  assert SDLK_UNDERSCORE == 0x0000005f
  assert SDLK_GRAVE == 0x00000060
  assert SDLK_A == 0x00000061
  assert SDLK_B == 0x00000062
  assert SDLK_C == 0x00000063
  assert SDLK_D == 0x00000064
  assert SDLK_E == 0x00000065
  assert SDLK_F == 0x00000066
  assert SDLK_G == 0x00000067
  assert SDLK_H == 0x00000068
  assert SDLK_I == 0x00000069
  assert SDLK_J == 0x0000006a
  assert SDLK_K == 0x0000006b
  assert SDLK_L == 0x0000006c
  assert SDLK_M == 0x0000006d
  assert SDLK_N == 0x0000006e
  assert SDLK_O == 0x0000006f
  assert SDLK_P == 0x00000070
  assert SDLK_Q == 0x00000071
  assert SDLK_R == 0x00000072
  assert SDLK_S == 0x00000073
  assert SDLK_T == 0x00000074
  assert SDLK_U == 0x00000075
  assert SDLK_V == 0x00000076
  assert SDLK_W == 0x00000077
  assert SDLK_X == 0x00000078
  assert SDLK_Y == 0x00000079
  assert SDLK_Z == 0x0000007a
  assert SDLK_LEFTBRACE == 0x0000007b
  assert SDLK_PIPE == 0x0000007c
  assert SDLK_RIGHTBRACE == 0x0000007d
  assert SDLK_TILDE == 0x0000007e
  assert SDLK_DELETE == 0x0000007f
  assert SDLK_PLUSMINUS == 0x000000b1
  assert SDLK_CAPSLOCK == 0x40000039
  assert SDLK_F1 == 0x4000003a
  assert SDLK_F2 == 0x4000003b
  assert SDLK_F3 == 0x4000003c
  assert SDLK_F4 == 0x4000003d
  assert SDLK_F5 == 0x4000003e
  assert SDLK_F6 == 0x4000003f
  assert SDLK_F7 == 0x40000040
  assert SDLK_F8 == 0x40000041
  assert SDLK_F9 == 0x40000042
  assert SDLK_F10 == 0x40000043
  assert SDLK_F11 == 0x40000044
  assert SDLK_F12 == 0x40000045
  assert SDLK_PRINTSCREEN == 0x40000046
  assert SDLK_SCROLLLOCK == 0x40000047
  assert SDLK_PAUSE == 0x40000048
  assert SDLK_INSERT == 0x40000049
  assert SDLK_HOME == 0x4000004a
  assert SDLK_PAGEUP == 0x4000004b
  assert SDLK_END == 0x4000004d
  assert SDLK_PAGEDOWN == 0x4000004e
  assert SDLK_RIGHT == 0x4000004f
  assert SDLK_LEFT == 0x40000050
  assert SDLK_DOWN == 0x40000051
  assert SDLK_UP == 0x40000052
  assert SDLK_NUMLOCKCLEAR == 0x40000053
  assert SDLK_KP_DIVIDE == 0x40000054
  assert SDLK_KP_MULTIPLY == 0x40000055
  assert SDLK_KP_MINUS == 0x40000056
  assert SDLK_KP_PLUS == 0x40000057
  assert SDLK_KP_ENTER == 0x40000058
  assert SDLK_KP_1 == 0x40000059
  assert SDLK_KP_2 == 0x4000005a
  assert SDLK_KP_3 == 0x4000005b
  assert SDLK_KP_4 == 0x4000005c
  assert SDLK_KP_5 == 0x4000005d
  assert SDLK_KP_6 == 0x4000005e
  assert SDLK_KP_7 == 0x4000005f
  assert SDLK_KP_8 == 0x40000060
  assert SDLK_KP_9 == 0x40000061
  assert SDLK_KP_0 == 0x40000062
  assert SDLK_KP_PERIOD == 0x40000063
  assert SDLK_APPLICATION == 0x40000065
  assert SDLK_POWER == 0x40000066
  assert SDLK_KP_EQUALS == 0x40000067
  assert SDLK_F13 == 0x40000068
  assert SDLK_F14 == 0x40000069
  assert SDLK_F15 == 0x4000006a
  assert SDLK_F16 == 0x4000006b
  assert SDLK_F17 == 0x4000006c
  assert SDLK_F18 == 0x4000006d
  assert SDLK_F19 == 0x4000006e
  assert SDLK_F20 == 0x4000006f
  assert SDLK_F21 == 0x40000070
  assert SDLK_F22 == 0x40000071
  assert SDLK_F23 == 0x40000072
  assert SDLK_F24 == 0x40000073
  assert SDLK_EXECUTE == 0x40000074
  assert SDLK_HELP == 0x40000075
  assert SDLK_MENU == 0x40000076
  assert SDLK_SELECT == 0x40000077
  assert SDLK_STOP == 0x40000078
  assert SDLK_AGAIN == 0x40000079
  assert SDLK_UNDO == 0x4000007a
  assert SDLK_CUT == 0x4000007b
  assert SDLK_COPY == 0x4000007c
  assert SDLK_PASTE == 0x4000007d
  assert SDLK_FIND == 0x4000007e
  assert SDLK_MUTE == 0x4000007f
  assert SDLK_VOLUMEUP == 0x40000080
  assert SDLK_VOLUMEDOWN == 0x40000081
  assert SDLK_KP_COMMA == 0x40000085
  assert SDLK_KP_EQUALSAS400 == 0x40000086
  assert SDLK_ALTERASE == 0x40000099
  assert SDLK_SYSREQ == 0x4000009a
  assert SDLK_CANCEL == 0x4000009b
  assert SDLK_CLEAR == 0x4000009c
  assert SDLK_PRIOR == 0x4000009d
  assert SDLK_RETURN2 == 0x4000009e
  assert SDLK_SEPARATOR == 0x4000009f
  assert SDLK_OUT == 0x400000a0
  assert SDLK_OPER == 0x400000a1
  assert SDLK_CLEARAGAIN == 0x400000a2
  assert SDLK_CRSEL == 0x400000a3
  assert SDLK_EXSEL == 0x400000a4
  assert SDLK_FRONT == 0x400000a5
  assert SDLK_KP_00 == 0x400000b0
  assert SDLK_KP_000 == 0x400000b1
  assert SDLK_THOUSANDSSEPARATOR == 0x400000b2
  assert SDLK_DECIMALSEPARATOR == 0x400000b3
  assert SDLK_CURRENCYUNIT == 0x400000b4
  assert SDLK_CURRENCYSUBUNIT == 0x400000b5
  assert SDLK_KP_LEFTPAREN == 0x400000b6
  assert SDLK_KP_RIGHTPAREN == 0x400000b7
  assert SDLK_KP_LEFTBRACE == 0x400000b8
  assert SDLK_KP_RIGHTBRACE == 0x400000b9
  assert SDLK_KP_TAB == 0x400000ba
  assert SDLK_KP_BACKSPACE == 0x400000bb
  assert SDLK_KP_A == 0x400000bc
  assert SDLK_KP_B == 0x400000bd
  assert SDLK_KP_C == 0x400000be
  assert SDLK_KP_D == 0x400000bf
  assert SDLK_KP_E == 0x400000c0
  assert SDLK_KP_F == 0x400000c1
  assert SDLK_KP_XOR == 0x400000c2
  assert SDLK_KP_POWER == 0x400000c3
  assert SDLK_KP_PERCENT == 0x400000c4
  assert SDLK_KP_LESS == 0x400000c5
  assert SDLK_KP_GREATER == 0x400000c6
  assert SDLK_KP_AMPERSAND == 0x400000c7
  assert SDLK_KP_DBLAMPERSAND == 0x400000c8
  assert SDLK_KP_VERTICALBAR == 0x400000c9
  assert SDLK_KP_DBLVERTICALBAR == 0x400000ca
  assert SDLK_KP_COLON == 0x400000cb
  assert SDLK_KP_HASH == 0x400000cc
  assert SDLK_KP_SPACE == 0x400000cd
  assert SDLK_KP_AT == 0x400000ce
  assert SDLK_KP_EXCLAM == 0x400000cf
  assert SDLK_KP_MEMSTORE == 0x400000d0
  assert SDLK_KP_MEMRECALL == 0x400000d1
  assert SDLK_KP_MEMCLEAR == 0x400000d2
  assert SDLK_KP_MEMADD == 0x400000d3
  assert SDLK_KP_MEMSUBTRACT == 0x400000d4
  assert SDLK_KP_MEMMULTIPLY == 0x400000d5
  assert SDLK_KP_MEMDIVIDE == 0x400000d6
  assert SDLK_KP_PLUSMINUS == 0x400000d7
  assert SDLK_KP_CLEAR == 0x400000d8
  assert SDLK_KP_CLEARENTRY == 0x400000d9
  assert SDLK_KP_BINARY == 0x400000da
  assert SDLK_KP_OCTAL == 0x400000db
  assert SDLK_KP_DECIMAL == 0x400000dc
  assert SDLK_KP_HEXADECIMAL == 0x400000dd
  assert SDLK_LCTRL == 0x400000e0
  assert SDLK_LSHIFT == 0x400000e1
  assert SDLK_LALT == 0x400000e2
  assert SDLK_LGUI == 0x400000e3
  assert SDLK_RCTRL == 0x400000e4
  assert SDLK_RSHIFT == 0x400000e5
  assert SDLK_RALT == 0x400000e6
  assert SDLK_RGUI == 0x400000e7
  assert SDLK_MODE == 0x40000101
  assert SDLK_SLEEP == 0x40000102
  assert SDLK_WAKE == 0x40000103
  assert SDLK_CHANNEL_INCREMENT == 0x40000104
  assert SDLK_CHANNEL_DECREMENT == 0x40000105
  assert SDLK_MEDIA_PLAY == 0x40000106
  assert SDLK_MEDIA_PAUSE == 0x40000107
  assert SDLK_MEDIA_RECORD == 0x40000108
  assert SDLK_MEDIA_FAST_FORWARD == 0x40000109
  assert SDLK_MEDIA_REWIND == 0x4000010a
  assert SDLK_MEDIA_NEXT_TRACK == 0x4000010b
  assert SDLK_MEDIA_PREVIOUS_TRACK == 0x4000010c
  assert SDLK_MEDIA_STOP == 0x4000010d
  assert SDLK_MEDIA_EJECT == 0x4000010e
  assert SDLK_MEDIA_PLAY_PAUSE == 0x4000010f
  assert SDLK_MEDIA_SELECT == 0x40000110
  assert SDLK_AC_NEW == 0x40000111
  assert SDLK_AC_OPEN == 0x40000112
  assert SDLK_AC_CLOSE == 0x40000113
  assert SDLK_AC_EXIT == 0x40000114
  assert SDLK_AC_SAVE == 0x40000115
  assert SDLK_AC_PRINT == 0x40000116
  assert SDLK_AC_PROPERTIES == 0x40000117
  assert SDLK_AC_SEARCH == 0x40000118
  assert SDLK_AC_HOME == 0x40000119
  assert SDLK_AC_BACK == 0x4000011a
  assert SDLK_AC_FORWARD == 0x4000011b
  assert SDLK_AC_STOP == 0x4000011c
  assert SDLK_AC_REFRESH == 0x4000011d
  assert SDLK_AC_BOOKMARKS == 0x4000011e
  assert SDLK_SOFTLEFT == 0x4000011f
  assert SDLK_SOFTRIGHT == 0x40000120
  assert SDLK_CALL == 0x40000121
  assert SDLK_ENDCALL == 0x40000122
  assert SDLK_LEFT_TAB == 0x20000001
  assert SDLK_LEVEL5_SHIFT == 0x20000002
  assert SDLK_MULTI_KEY_COMPOSE == 0x20000003
  assert SDLK_LMETA == 0x20000004
  assert SDLK_RMETA == 0x20000005
  assert SDLK_LHYPER == 0x20000006
  assert SDLK_RHYPER == 0x20000007
  assert SDL_BUTTON_LEFT == 1
  assert SDL_BUTTON_MIDDLE == 2
  assert SDL_BUTTON_RIGHT == 3
  assert SDL_BUTTON_X1 == 4
  assert SDL_BUTTON_X2 == 5
  assert SDL_BUTTON_LMASK == 1
  assert SDL_BUTTON_MMASK == 2
  assert SDL_BUTTON_RMASK == 4
  assert SDL_BUTTON_X1MASK == 8
  assert SDL_BUTTON_X2MASK == 16
  assert SDL_BUTTON_MASK(SDL_BUTTON_LEFT) == SDL_BUTTON_LMASK
  assert SDL_BUTTON_MASK(SDL_BUTTON_MIDDLE) == SDL_BUTTON_MMASK
  assert SDL_BUTTON_MASK(SDL_BUTTON_RIGHT) == SDL_BUTTON_RMASK
  assert SDL_BUTTON_MASK(SDL_BUTTON_X1) == SDL_BUTTON_X1MASK
  assert SDL_BUTTON_MASK(SDL_BUTTON_X2) == SDL_BUTTON_X2MASK

# ---------------------------------------------------------------------------
# mouse cursor shapes after render.open; runs under the dummy video driver

block mouse_cursor:
  assert render.open(320, 240, 0.5, 0)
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
