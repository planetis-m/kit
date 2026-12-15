## KIT's platform-flavoured os service: arguments, memory/storage, name,
## browse, beep, die and coloured logging.

{.feature: "assumeSync".}

import std/[syncio, cmdline, strutils]
import std/os as stdos
import kit/ffi/sdl_core
import kit/ffi/sdl_runtime
import kit/dialog
import kit/elapsed
import kit/strings
import kit/thread
import kit/trace

func fromIndex(s: string; start: int): string =
  if start >= 0 and start < s.len:
    result = substr(s, start, s.len - 1)
  else:
    result = ""

proc argc*(): int =
  result = paramCount() + 1

proc argv*(index: int): string =
  let n = argc()
  if n <= 0:
    result = ""
  else:
    var i = index mod n
    if i < 0:
      i += n
    result = paramStr(i)

proc arg*(keyValue: string): string =
  result = ""
  let eq = keyValue.find('=')
  let optlen = if eq >= 0: eq else: keyValue.len
  if optlen > 0:
    if eq < 0:
      let alt = keyValue & "=*"
      let n = argc()
      var found = false
      var i = 1
      while i < n and not found:
        let a = argv(i)
        if a == keyValue:
          result = "1"
          found = true
        elif strings.match(a, alt):
          let e2 = a.find('=')
          if e2 >= 0:
            result = fromIndex(a, e2 + 1)
          else:
            result = ""
          found = true
        inc i
      if not found:
        result = "0"
    else:
      let n = argc()
      let key = substr(keyValue, 0, optlen - 1)
      var found = false
      var i = 1
      while i < n and not found:
        let a = argv(i)
        # KIT bug: only the key prefix is compared to the argument, so an
        # argument like --foobar=1 matches --foo=default and is sliced at
        # optlen + 1 without checking for '=' there.
        if a.len > 0 and a[0] == '-' and a.len >= optlen and
            substr(a, 0, optlen - 1) == key:
          result = fromIndex(a, optlen + 1)
          found = true
        inc i
      if not found:
        result = fromIndex(keyValue, optlen + 1)
  else:
    result = fromIndex(keyValue, optlen + 1)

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
  let clk = elapsed.ss()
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

var loggerInstalled = false

proc log*(msg: string) =
  # KIT bug: the priority lookup forces priority[7] (INFO) for every line,
  # regardless of the leading colour byte.
  if not loggerInstalled:
    loggerInstalled = true
    SDL_SetLogOutputFunction(osLogger, nil)
  var m = msg
  let mc = toCString(m)
  SDL_LogMessage(0, SDL_LOG_PRIORITY_INFO, "%s", mc)
  # KIT bug: KIT calls puts(SDL_GetError()) after every log line.
  let err = SDL_GetError()
  if err == nil:
    writeLine(stdout, "")
  else:
    writeLine(stdout, $err)
