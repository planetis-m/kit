## KIT's platform service: displays, battery, user locale, date/time strings,
## clipboard, memory/storage, platform name, URL opening, beep and logging.

{.feature: "assumeSync".}
{.feature: "staticContracts".}

import std/[monotimes, opt, rawthreads, strutils, syncio, times]
export opt
import std/os as stdos
import kit/ffi/[sdl_core, sdl_runtime, sdl_system, sdl_video]
import kit/types
import kit/errors
import kit/private/sdlcheck
import kit/private/trace as stacktrace

type
  Display* = object
    name*: string
    width*, height*, bpp*: int
    hz*, scale*, dpi*: float32
    workarea*: Rect

  Battery* = object
    time*, power*: int
    inuse*: bool

  Locale* = object
    language*, country*: string

proc displays*(): seq[Display] =
  result = @[]
  var count = cint(0)
  let ids = SDL_GetDisplays(addr count)
  if ids != nil:
    let list = cast[ptr UncheckedArray[SDL_DisplayID]](ids)
    var order: seq[SDL_DisplayID] = @[]
    let primary = SDL_GetPrimaryDisplay()
    if primary != 0:
      order.add primary
    for i in 0 ..< int(count):
      if list[i] != primary:
        order.add list[i]
    for id in order:
      var width = 0
      var height = 0
      var bpp = 0
      var hz: float32 = 0
      let mode = SDL_GetDesktopDisplayMode(id)
      if mode != nil:
        width = int(mode.w)
        height = int(mode.h)
        hz = mode.refresh_rate
        let fourcc = mode.format != 0 and
          ((mode.format shr 28) and 0x0F) != 1
        if not fourcc:
          bpp = int((mode.format shr 8) and 0xFF)
      let contentScale = SDL_GetDisplayContentScale(id)
      var workarea = rect(0, 0, 0, 0)
      var bounds {.noinit.}: SDL_Rect
      if SDL_GetDisplayUsableBounds(id, addr bounds):
        workarea = rect(float32(bounds.x), float32(bounds.y),
          float32(bounds.w), float32(bounds.h))
      result.add Display(name: $SDL_GetDisplayName(id), width: width,
        height: height, bpp: bpp, hz: hz, scale: contentScale,
        dpi: contentScale * 160, workarea: workarea)
    SDL_free(cast[nil pointer](ids))

proc battery*(): Opt[Battery] =
  ## The battery's state; none when the machine has no battery or SDL can't
  ## tell.
  var secs: cint = 0
  var pct: cint = 0
  let state = SDL_GetPowerInfo(addr secs, addr pct)
  sdlCheck(state != SDL_POWERSTATE_ERROR, "state != SDL_POWERSTATE_ERROR")
  if state == SDL_POWERSTATE_NO_BATTERY or state == SDL_POWERSTATE_UNKNOWN or
      state == SDL_POWERSTATE_ERROR:
    result = none[Battery]()
  else:
    let remaining = if secs <= cint(0): 0 else: int(secs)
    let charge = if pct <= cint(0): 0 else: int(pct)
    result = some(Battery(time: remaining, power: charge,
      inuse: state == SDL_POWERSTATE_ON_BATTERY))

proc userLocale*(): Opt[Locale] =
  ## The user's preferred locale; none when the user has set none.
  result = none[Locale]()
  let list = SDL_GetPreferredLocales(nil)
  sdlCheck(list != nil, "list")
  if list != nil:
    let first = list[0]
    if first != nil:
      result = some(Locale(language: $first.language,
        country: $first.country))
    SDL_free(cast[nil pointer](list))

proc clipboardText*(contents: string) =
  var contents = contents
  let ok = SDL_SetClipboardText(toCString(contents))
  sdlCheck(ok, "ok")

proc clipboardText*(): string =
  let raw = SDL_GetClipboardText()
  result = $raw
  SDL_free(cast[nil pointer](raw))

proc hasClipboardText*(): bool =
  result = SDL_HasClipboardText()

proc osMemory*(): int =
  result = int(SDL_GetSystemRAM())

proc osStorage*(): int =
  var bytes: uint64 = 0
  let path = SDL_GetPrefPath("org", "app")
  if path != nil:
    var st {.noinit.}: Statvfs
    if statvfs(cast[cstring](path), addr st) == 0:
      bytes = uint64(st.f_bavail) * uint64(st.f_frsize)
    SDL_free(path)
  result = int((bytes div 1024) div 1024)

proc osName*(): string =
  # GAP: Nimony does not expose `hostOS`, so the platform name stays on SDL.
  result = $SDL_GetPlatform()

proc browseUrl*(url: string) {.raises.} =
  ## Opens `url` in the user's browser. Raises `Failure` when SDL can't.
  var url = url
  if not SDL_OpenURL(toCString(url)):
    fail(Failure, "browseUrl: " & $SDL_GetError())

proc osBeep*() =
  var beeped = false
  when defined(linux):
    if stdos.execShellCmd("paplay /usr/share/sounds/freedesktop/stereo/message.oga &") == 0:
      beeped = true
  if not beeped:
    write(stdout, '\x7')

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
  let dt = local(getTime())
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
    # KIT uses hh % 12, showing 00 at midnight and noon.
    let h12 = if hh mod 12 == 0: 12 else: hh mod 12
    hour.add twoDigits(h12)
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

proc localeDate*(): string =
  let full = datetime()
  if full.len >= 10:
    result = substr(full, 0, 9)
  else:
    result = full

proc localeTime*(): string =
  let full = datetime()
  if full.len > 11:
    result = substr(full, 11, full.len - 1)
  else:
    result = ""

type
  LogLevel* {.pure.} = enum  ## ordinals = SDL_LogPriority
    Trace = 1, Verbose, Debug, Info, Warn, Error, Critical

const
  HexDigits = "0123456789abcdef"
  # KIT's colour for each priority (kit.c os_log/os_logger).
  LevelColors: array[LogLevel, int] = [
    Trace: 32, Verbose: 34, Debug: 36, Info: 0, Warn: 33, Error: 35,
    Critical: 31]

let startMono = getMonoTime()

func ansiEscape(code: int): string =
  result = "\e["
  result.addInt int64(code)
  result.add 'm'

func hex4(v: uint64): string =
  result = ""
  result.add HexDigits[int((v shr 12) and 0xF)]
  result.add HexDigits[int((v shr 8) and 0xF)]
  result.add HexDigits[int((v shr 4) and 0xF)]
  result.add HexDigits[int(v and 0xF)]

func formatTimestamp(clk: float64): string =
  let s = formatFloat(clk, ffDecimal, 2)
  if s.len >= 6:
    result = s
  else:
    let neg = s.len > 0 and s[0] == '-'
    let pad = 6 - s.len
    result = ""
    if neg:
      result.add '-'
    for i in 0 ..< pad:
      result.add '0'
    if neg:
      result.add substr(s, 1, s.len - 1)
    else:
      result.add s

proc osLogger(userdata: nil pointer; category: cint; priority: SDL_LogPriority;
    message: SDL_ConstCString) {.cdecl.} =
  # Installed as SDL's log output by the first `log` call, as KIT does, so
  # every SDL log line from then on is printed this way.
  discard userdata
  discard category
  let level =
    if priority >= uint32(ord(LogLevel.Trace)) and
        priority <= uint32(ord(LogLevel.Critical)):
      LogLevel(priority)
    else:
      LogLevel.Info
  var line = ansiEscape(LevelColors[level])
  line.add hex4(uint64(getThreadId() and 0xFFFF))
  line.add ' '
  let clk = float64(inNanoseconds(getMonoTime() - startMono)) / 1e9
  line.add formatTimestamp(clk)
  line.add ' '
  line.add $cast[cstring](message)
  line.add ansiEscape(LevelColors[Info])
  line.add '\n'
  write(stdout, line)

var loggerInstalled = false

proc emit(level: LogLevel; args: openArray[string]; trace: bool) =
  if not loggerInstalled:
    loggerInstalled = true
    SDL_SetLogOutputFunction(osLogger, nil)
  var text = ""
  for a in args:
    text.add a
  if trace:
    text.add '\n'
    text.add stacktrace.trace(16)
    text.setLen text.len - 1
  SDL_LogMessage(0, SDL_LogPriority(ord(level)), "%s", toCString(text))
  # KIT prints SDL_GetError() after every line, which adds a blank line.

proc log*(level: LogLevel; args: varargs[string, `$`]) =
  ## Prints the arguments on KIT's console log: thread id, seconds since
  ## start, and the text in `level`'s colour. Shaped like `std/logging`'s
  ## `log(level, args)`; `info`, `warn` … are the per-level forms.
  emit(level, args, trace = false)

proc logWithStack*(level: LogLevel; args: varargs[string, `$`]) =
  ## `log` followed by the call stack.
  emit(level, args, trace = true)

# GAP: each template passes only its first argument to `log`, because a
# template's `varargs` parameter binds to the first argument alone; see
# https://github.com/planetis-m/nimony-bugs-llms/issues/462.
template verbose*(args: varargs[string, `$`]) = log(LogLevel.Verbose, args)
template debug*(args: varargs[string, `$`]) = log(LogLevel.Debug, args)
template info*(args: varargs[string, `$`]) = log(LogLevel.Info, args)
template warn*(args: varargs[string, `$`]) = log(LogLevel.Warn, args)
template error*(args: varargs[string, `$`]) = log(LogLevel.Error, args)
template critical*(args: varargs[string, `$`]) = log(LogLevel.Critical, args)
