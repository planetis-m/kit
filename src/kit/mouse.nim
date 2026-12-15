## Mouse service: per-frame button/axis/wheel state and system cursor shapes
## from KIT's `kit.input.h`.

import kit/ffi/[sdl_core, sdl_input]
import kit/input
import kit/private/inputstate
import kit/window

{.feature: "assumeSync".}

const
  CursorKindCount = 9
  CursorKinds: array[CursorKindCount, uint32] = [
    SDL_SYSTEM_CURSOR_DEFAULT,
    SDL_SYSTEM_CURSOR_DEFAULT,
    SDL_SYSTEM_CURSOR_CROSSHAIR,
    SDL_SYSTEM_CURSOR_POINTER,
    SDL_SYSTEM_CURSOR_TEXT,
    SDL_SYSTEM_CURSOR_MOVE,
    SDL_SYSTEM_CURSOR_PROGRESS,
    SDL_SYSTEM_CURSOR_WAIT,
    SDL_SYSTEM_CURSOR_NOT_ALLOWED,
  ]
  SystemCursorCount = int(SDL_SYSTEM_CURSOR_COUNT)

var mouseLast = 1
var mouseCursors: array[SystemCursorCount, nil ptr SDL_Cursor] =
  default(array[SystemCursorCount, nil ptr SDL_Cursor])
var mouseCursorsCreated = false

proc get*(m: MouseInput): float32 =
  result = stateRead(mouseState(m)[])

proc delta*(m: MouseInput): float32 =
  result = stateDelta(mouseState(m)[])

proc up*(m: MouseInput): float32 =
  result = stateUp(mouseState(m)[])

proc down*(m: MouseInput): float32 =
  result = stateDown(mouseState(m)[])

proc idle*(m: MouseInput): float32 =
  result = stateIdle(mouseState(m)[])

proc held*(m: MouseInput): float32 =
  result = stateHeld(mouseState(m)[])

proc tapped*(m: MouseInput): float32 =
  result = stateTapped(mouseState(m)[])

proc repeat*(m: MouseInput; delayFrames: int): float32 =
  result = stateRepeat(mouseState(m)[], delayFrames)

proc any*(): float32 =
  result = mouseAny()

proc cursor*(shape = -1): int =
  if shape < 0:
    result = mouseLast
  else:
    let normalized = shape mod CursorKindCount
    if normalized != mouseLast:
      if not mouseCursorsCreated:
        mouseCursorsCreated = true
        for i in 0 ..< SystemCursorCount:
          mouseCursors[i] = SDL_CreateSystemCursor(SDL_SystemCursor(i))
      if normalized == 0:
        discard SDL_SetWindowRelativeMouseMode(window.handle(), true)
        discard SDL_HideCursor()
      else:
        discard SDL_SetCursor(mouseCursors[int(CursorKinds[normalized])])
        discard SDL_SetWindowRelativeMouseMode(window.handle(), false)
        discard SDL_ShowCursor()
    mouseLast = normalized
    result = normalized
