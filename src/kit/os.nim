## KIT's platform-flavoured os service: memory/storage, name,
## browse, beep and coloured logging.

{.feature: "assumeSync".}

import std/[syncio, strutils]
import std/os as stdos
import kit/ffi/sdl_core
import kit/ffi/sdl_runtime
import kit/clock
import std/rawthreads
import kit/trace as stacktrace
import kit/private/sdlcheck

proc memory*(): int =
  result = int(SDL_GetSystemRAM())

proc storage*(): int =
  var bytes: uint64 = 0
  let path = SDL_GetPrefPath("org", "app")
  if path != nil:
    var st {.noinit.}: Statvfs
    if statvfs(cast[cstring](path), addr st) == 0:
      bytes = uint64(st.f_bavail) * uint64(st.f_frsize)
    SDL_free(path)
  result = int((bytes div 1024) div 1024)

proc name*(): string =
  # GAP: Nimony does not expose `hostOS`, so the platform name stays on SDL.
  result = $SDL_GetPlatform()

proc browse*(url: string) =
  var url = url
  let ok = SDL_OpenURL(toCString(url))
  sdlCheck(ok, "ok")

proc beep*() =
  var beeped = false
  when defined(linux):
    if stdos.execShellCmd("paplay /usr/share/sounds/freedesktop/stereo/message.oga &") == 0:
      beeped = true
  if not beeped:
    write(stdout, '\x7')

type
  LogLevel* {.pure.} = enum  ## ordinals = SDL_LogPriority
    Trace = 1, Verbose, Debug, Info, Warn, Error, Critical

const
  HexDigits = "0123456789abcdef"
  # KIT's colour for each priority (kit.c os_log/os_logger).
  LevelColors: array[LogLevel, int] = [
    Trace: 32, Verbose: 34, Debug: 36, Info: 0, Warn: 33, Error: 35,
    Critical: 31]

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
  line.add formatTimestamp(clock.seconds())
  line.add ' '
  line.add $cast[cstring](message)
  line.add ansiEscape(LevelColors[Info])
  line.add '\n'
  write(stdout, line)

var loggerInstalled = false

proc log*(msg: string; level = LogLevel.Info; trace = false) =
  ## Prints `msg` on KIT's console log: thread id, seconds since start, and
  ## the text in `level`'s colour. `trace` adds the call stack below it.
  if not loggerInstalled:
    loggerInstalled = true
    SDL_SetLogOutputFunction(osLogger, nil)
  var text = msg
  if trace:
    text.add '\n'
    text.add stacktrace.trace(16)
    text.setLen text.len - 1
  SDL_LogMessage(0, SDL_LogPriority(ord(level)), "%s", toCString(text))
  # KIT prints SDL_GetError() after every line, which adds a blank line.

