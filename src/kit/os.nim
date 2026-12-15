## KIT's platform-flavoured os service: memory/storage, name,
## browse, beep, die and coloured logging.

{.feature: "assumeSync".}

import std/[syncio, strutils]
import std/os as stdos
import kit/ffi/sdl_core
import kit/ffi/sdl_runtime
import kit/dialog
import kit/clock
import kit/thread
import kit/trace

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
  let p = SDL_GetPlatform()
  result = if p == nil: "" else: $p

proc browse*(url: string) =
  var u = url
  let ok = SDL_OpenURL(toCString(u))
  sdlCheck(ok, "ok")

proc beep*() =
  var beeped = false
  when defined(linux):
    if stdos.execShellCmd("paplay /usr/share/sounds/freedesktop/stereo/message.oga &") == 0:
      beeped = true
  if not beeped:
    write(stdout, '\x7')

proc die*(msg: string) {.noreturn.} =
  writeLine(stderr, msg)
  fatal(msg)
  quit(-1)

const AnsiColors: array[8, int] = [0, 34, 31, 35, 32, 36, 33, 0]
const HexDigits = "0123456789abcdef"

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
  discard userdata
  discard category
  discard priority
  let raw = if message == nil: "" else: $cast[cstring](message)
  # KIT calls elapsed.ss() from the SDL log callback thread.
  let clk = clock.seconds()
  var span = 0
  while span < raw.len and raw[span] >= '\1' and raw[span] <= '\7':
    inc span
  var def = 7
  if span > 0:
    def = ord(raw[span - 1])
  var line = ""
  line.add ansiEscape(AnsiColors[def])
  var pos = span
  if pos < raw.len and raw[pos] == '!':
    line.add trace(16)
    line.add "\e[6m"
    inc pos
  line.add hex4(thread.self() and 0xFFFF)
  line.add ' '
  line.add formatTimestamp(clk)
  line.add ' '
  var i = pos
  while i < raw.len:
    let c = raw[i]
    if c >= '\1' and c <= '\7':
      line.add ansiEscape(AnsiColors[ord(c)])
    else:
      line.add c
    inc i
  line.add ansiEscape(AnsiColors[7])
  line.add '\n'
  write(stdout, line)

const LogPriorities: array[8, SDL_LogPriority] = [
  SDL_LOG_PRIORITY_INVALID,
  SDL_LOG_PRIORITY_VERBOSE,
  SDL_LOG_PRIORITY_CRITICAL,
  SDL_LOG_PRIORITY_ERROR,
  SDL_LOG_PRIORITY_TRACE,
  SDL_LOG_PRIORITY_DEBUG,
  SDL_LOG_PRIORITY_WARN,
  SDL_LOG_PRIORITY_INFO
]

func logPriority(msg: string): SDL_LogPriority =
  let i = if msg.len > 0 and msg[0] == '!': 1 else: 0
  if i < msg.len and msg[i] >= '\1' and msg[i] <= '\7':
    result = LogPriorities[ord(msg[i])]
  else:
    result = SDL_LOG_PRIORITY_INFO

var loggerInstalled = false

proc log*(msg: string) =
  if not loggerInstalled:
    loggerInstalled = true
    SDL_SetLogOutputFunction(osLogger, nil)
  var m = msg
  let mc = toCString(m)
  SDL_LogMessage(0, logPriority(msg), "%s", mc)
  # KIT prints SDL_GetError() after every line, which adds a blank line.

