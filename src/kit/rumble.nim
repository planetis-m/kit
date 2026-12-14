## Rumble and haptic service from KIT's `kit.input.h`: device haptic rumble,
## gamepad body motors and gamepad trigger motors.

import kit/input
import kit/ffi/[sdl_core, sdl_input]

{.feature: "assumeSync".}

var haptic: nil ptr SDL_Haptic = nil

proc hapticInit() =
  if haptic == nil:
    var count = cint(0)
    let ids = SDL_GetHaptics(addr count)
    if ids != nil and count > 0:
      let arr = cast[ptr UncheckedArray[SDL_HapticID]](ids)
      haptic = SDL_OpenHaptic(arr[0])
      if haptic != nil:
        discard SDL_InitHapticRumble(haptic)
      SDL_free(ids)

proc device*(amount01: float32; ms: int): bool =
  hapticInit()
  if haptic == nil:
    result = false
  elif amount01 <= 0.0'f32 or ms == 0:
    result = SDL_StopHapticRumble(haptic)
  else:
    result = SDL_PlayHapticRumble(haptic, amount01, uint32(ms))

proc motors*(gid: int; lo01, hi01: float32; ms: int): bool =
  let handler = gamepadHandler(gid)
  if handler == nil:
    result = false
  else:
    result = SDL_RumbleGamepad(handler,
      uint16(lo01 * 65535.0'f32), uint16(hi01 * 65535.0'f32), uint32(ms))

proc triggers*(gid: int; left01, right01: float32; ms: int): bool =
  let handler = gamepadHandler(gid)
  if handler == nil:
    result = false
  else:
    result = SDL_RumbleGamepadTriggers(handler,
      uint16(left01 * 65535.0'f32), uint16(right01 * 65535.0'f32), uint32(ms))
