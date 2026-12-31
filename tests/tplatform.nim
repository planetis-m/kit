import std/[assertions, dirs, files, paths, strutils, syncio, times]
from std/os import sleep
import std/posix/posix as posix
import kit/[platform]
import kit/ffi/[sdl_core, sdl_system, sdl_video]
import kit/private/sdlcheck

proc isDate(d: string): bool =
  result = d.len == 10
  if result:
    for i in 0 ..< d.len:
      if d[i] == '/':
        discard
      elif d[i] < '0' or d[i] > '9':
        result = false

proc main() {.raises.} =
  assert SDL_Init(SDL_INIT_VIDEO)

  # displays: entry 0 is the primary display; the fields describe the monitor
  let screens = displays()
  assert screens.len >= 1
  let primary = screens[0]
  assert primary.name == $SDL_GetDisplayName(SDL_GetPrimaryDisplay())
  assert primary.name.len >= 0
  assert primary.width > 0
  assert primary.height > 0
  assert primary.bpp > 0
  assert primary.hz >= 0
  assert primary.scale > 0
  assert primary.dpi == primary.scale * 160
  assert primary.workarea.w >= 0 and primary.workarea.h >= 0
  for i in 0 ..< screens.len:
    assert screens[i].name.len >= 0

  # battery: none without one; otherwise values are non-negative and the
  # percentage is in range
  case battery()
  of Some(bat):
    assert bat.time >= 0
    assert bat.power >= 0 and bat.power <= 100
    discard bat.inuse
  of None():
    discard

  # clipboard: hasClipboardText() reports whether the clipboard has text
  clipboardText("kit platform clipboard test")
  var clipboardOk = clipboardText() == "kit platform clipboard test"
  if clipboardOk:
    assert hasClipboardText()
    clipboardText("")
    assert clipboardText() == ""
    assert not hasClipboardText()

  # locale: date is 10 chars in one of KIT's three date orders; time is
  # 24-hour HH:MM:SS or 12-hour 01..12:MM:SS am/pm
  let date = localeDate()
  assert isDate(date)
  var slashCount = 0
  var slashFirst = -1
  var slashSecond = -1
  for i in 0 ..< date.len:
    if date[i] == '/':
      inc slashCount
      if slashFirst < 0:
        slashFirst = i
      else:
        slashSecond = i
  assert slashCount == 2
  assert (slashFirst == 2 and slashSecond == 5) or
    (slashFirst == 4 and slashSecond == 7)

  let time = localeTime()
  assert time.len == 8 or time.len == 11
  assert time[2] == ':' and time[5] == ':'
  for i in [0, 1, 3, 4, 6, 7]:
    assert time[i] >= '0' and time[i] <= '9'
  let timeHour = (ord(time[0]) - ord('0')) * 10 + (ord(time[1]) - ord('0'))
  if time.len == 11:
    assert timeHour >= 1 and timeHour <= 12
    assert time[8] == ' '
    assert time[10] == 'm' and (time[9] == 'a' or time[9] == 'p')
  else:
    assert timeHour >= 0 and timeHour <= 23

  # user: first preferred locale (skip when the environment provides none)
  let rawList = SDL_GetPreferredLocales(nil)
  if rawList != nil:
    SDL_free(cast[nil pointer](rawList))
    case userLocale()
    of Some(loc):
      assert loc.language.len > 0
      assert loc.language.find('_') < 0 and loc.language.find('.') < 0
      assert loc.country.find('_') < 0 and loc.country.find('.') < 0
    of None():
      discard

  # os: platform name, memory and storage
  assert osName() == "Linux"
  assert osMemory() > 0
  assert osStorage() >= 0

  createDir(path("nimcache/w20c-platform/tmp"))
  let capPath = path("nimcache/w20c-platform/tmp/tplatform_log.txt")
  discard tryRemoveFile(capPath)

  # beep on Linux spawns paplay asynchronously; silence the shell's stderr
  # while it starts so the test itself prints nothing but ok.
  flushFile(stdout)
  assert posix.dup2(2, 4) == 4
  let nullFd = posix.open("/dev/null", posix.O_WRONLY)
  assert nullFd >= 0
  assert posix.dup2(nullFd, 2) == 2
  discard posix.close(nullFd)
  osBeep()
  sleep(20)
  assert posix.dup2(4, 2) == 2
  discard posix.close(4)

  # logging: redirect stdout to a file and check the exact logger format
  assert posix.dup2(1, 3) == 3
  var capC = $capPath
  let capFd = posix.open(capC.toCString,
    posix.O_WRONLY or posix.O_CREAT or posix.O_TRUNC, posix.Mode(0o600))
  assert capFd >= 0
  assert posix.dup2(capFd, 1) == 1
  discard posix.close(capFd)

  info("plain message")
  info("percent %s %d %")
  critical("red")
  logWithStack(Warn, "bang")
  flushFile(stdout)

  assert posix.dup2(3, 1) == 1
  discard posix.close(3)
  let captured = readFile(capPath)
  assert captured.startsWith("\e[0m")
  assert captured.find(" plain message\e[0m\n") >= 0
  assert captured.find(" percent %s %d %\e[0m\n") >= 0
  assert captured.find("\e[31m") >= 0
  assert captured.find(" red\e[0m\n") >= 0
  assert captured.find("\e[33m") >= 0
  # GAP: native traces are empty, because the objects have no unwind tables;
  # not filed.
  when defined(nimNativeBackend):
    assert captured.find(" bang\e[0m\n") >= 0
  else:
    assert captured.find(" bang\n001: 0x") >= 0
  assert captured.find("\n\n") < 0
  discard tryRemoveFile(capPath)

  # sdlCheck accepts success in both build modes
  sdlCheck(true, "ok")

  SDL_Quit()
  if clipboardOk:
    echo "ok"
  else:
    echo "skip: dummy video driver has no clipboard"

try:
  main()
except:
  quit "FAILURE: tplatform"
