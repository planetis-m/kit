## KIT's locale service: date and time strings in the locale's preferred
## date order and 12/24-hour time format.

{.feature: "assumeSync".}

import std/times
import kit/ffi/sdl_core
import kit/ffi/sdl_system
import kit/dialog

var dateFormat: SDL_DateFormat = SDL_DATE_FORMAT_YYYYMMDD
var timeFormat: SDL_TimeFormat = SDL_TIME_FORMAT_24HR
var formatLoaded = false

func twoDigits(v: int): string =
  result = ""
  if v < 10:
    result.add '0'
  result.addInt int64(v)

func fourDigits(v: int): string =
  result = ""
  if v < 1000:
    result.add '0'
  if v < 100:
    result.add '0'
  if v < 10:
    result.add '0'
  result.addInt int64(v)

proc datetime(): string =
  if not formatLoaded:
    let ok = SDL_GetDateTimeLocalePreferences(addr dateFormat,
      addr timeFormat)
    sdlCheck(ok, "ok")
    formatLoaded = true
  var ticks: SDL_Time = 0
  let ok = SDL_GetCurrentTime(addr ticks)
  sdlCheck(ok, "ok")
  let dt = local(fromUnix(ticks div 1_000_000_000'i64))
  let year = dt.year
  let month = int(dt.month)
  let day = int(dt.monthday)
  let hh = int(dt.hour)
  let mm = int(dt.minute)
  let ss = int(dt.second)

  var hour = ""
  if timeFormat == SDL_TIME_FORMAT_24HR:
    hour.add twoDigits(hh)
  else:
    # KIT bug: hh % 12 shows 00 at midnight and noon instead of 12.
    hour.add twoDigits(hh mod 12)
  hour.add ':'
  hour.add twoDigits(mm)
  hour.add ':'
  hour.add twoDigits(ss)
  if timeFormat != SDL_TIME_FORMAT_24HR:
    hour.add ' '
    if hh >= 12:
      hour.add "pm"
    else:
      hour.add "am"

  result = ""
  if dateFormat == SDL_DATE_FORMAT_DDMMYYYY:
    result.add twoDigits(day)
    result.add '/'
    result.add twoDigits(month)
    result.add '/'
    result.add fourDigits(year)
  elif dateFormat == SDL_DATE_FORMAT_MMDDYYYY:
    result.add twoDigits(month)
    result.add '/'
    result.add twoDigits(day)
    result.add '/'
    result.add fourDigits(year)
  else:
    result.add fourDigits(year)
    result.add '/'
    result.add twoDigits(month)
    result.add '/'
    result.add twoDigits(day)
  result.add ' '
  result.add hour

proc date*(): string =
  let full = datetime()
  if full.len >= 10:
    result = substr(full, 0, 9)
  else:
    result = full

proc time*(): string =
  let full = datetime()
  if full.len > 11:
    result = substr(full, 11, full.len - 1)
  else:
    result = ""
