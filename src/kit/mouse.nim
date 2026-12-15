## Mouse service: per-frame button/axis/wheel state and system cursor shapes
## from KIT's `kit.input.h`.

import kit/ffi/[sdl_core, sdl_input]
import kit/input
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

proc get*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateRead(s[])
  else:
    result = 0.0'f32

proc delta*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateDelta(s[])
  else:
    result = 0.0'f32

proc up*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateUp(s[])
  else:
    result = 0.0'f32

proc down*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateDown(s[])
  else:
    result = 0.0'f32

proc idle*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateIdle(s[])
  else:
    result = 1.0'f32

proc held*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateHeld(s[])
  else:
    result = 0.0'f32

proc tapped*(vk: string): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateTapped(s[])
  else:
    result = 0.0'f32

proc repeat*(vk: string; delayFrames: int): float32 =
  let s = mouseState(vk)
  if s != nil:
    result = stateRepeat(s[], delayFrames)
  else:
    result = 0.0'f32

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
