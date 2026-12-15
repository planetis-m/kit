## KIT's battery service on SDL_GetPowerInfo.

import kit/ffi/sdl_system
import kit/private/sdlcheck

proc powerInfo(): tuple[state: SDL_PowerState; secs, pct: cint] =
  var secs: cint = 0
  var pct: cint = 0
  let state = SDL_GetPowerInfo(addr secs, addr pct)
  sdlCheck(state != SDL_POWERSTATE_ERROR, "state != SDL_POWERSTATE_ERROR")
  result = (state, secs, pct)

proc time*(): int =
  let (state, secs, pct) = powerInfo()
  discard state
  discard pct
  result = if secs <= cint(0): 0 else: int(secs)

proc power*(): int =
  let (state, secs, pct) = powerInfo()
  discard state
  discard secs
  result = if pct <= cint(0): 0 else: int(pct)

proc inuse*(): bool =
  let (state, secs, pct) = powerInfo()
  discard secs
  discard pct
  result = state == SDL_POWERSTATE_ON_BATTERY
