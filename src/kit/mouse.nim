## Mouse service: per-frame button/axis/wheel state and system cursor shapes
## from KIT's `kit.input.h`.

import kit/ffi/[sdl_core, sdl_input]
import kit/input
import kit/private/inputstate
import kit/window

{.feature: "assumeSync".}

type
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

const SystemCursorCount = int(SDL_SYSTEM_CURSOR_COUNT)

var mouseLast: Cursor = Cursor.Default
var mouseCursors: array[SystemCursorCount, nil ptr SDL_Cursor] =
  default(array[SystemCursorCount, nil ptr SDL_Cursor])
var mouseCursorsCreated = false

proc get*(m: MouseInput): float32 =
  result = stateRead(mouseState(m)[])

proc delta*(m: MouseInput): float32 =
  result = stateDelta(mouseState(m)[])

proc up*(m: MouseInput): bool =
  result = stateUp(mouseState(m)[])

proc down*(m: MouseInput): bool =
  result = stateDown(mouseState(m)[])

proc idle*(m: MouseInput): bool =
  result = stateIdle(mouseState(m)[])

proc held*(m: MouseInput): bool =
  result = stateHeld(mouseState(m)[])

proc tapped*(m: MouseInput): bool =
  result = stateTapped(mouseState(m)[])

proc repeat*(m: MouseInput; delayFrames: int): bool =
  result = stateRepeat(mouseState(m)[], delayFrames)

proc any*(): bool =
  result = mouseAny()

proc cursor*(): Cursor =
  result = mouseLast

proc cursor*(shape: Cursor): Cursor =
  if shape != mouseLast:
    if not mouseCursorsCreated:
      mouseCursorsCreated = true
      for i in 0 ..< SystemCursorCount:
        mouseCursors[i] = SDL_CreateSystemCursor(SDL_SystemCursor(i))
    if shape == Hidden:
      discard SDL_SetWindowRelativeMouseMode(window.handle(), true)
      discard SDL_HideCursor()
    else:
      discard SDL_SetCursor(mouseCursors[int(ord(shape))])
      discard SDL_SetWindowRelativeMouseMode(window.handle(), false)
      discard SDL_ShowCursor()
  mouseLast = shape
  result = mouseLast
