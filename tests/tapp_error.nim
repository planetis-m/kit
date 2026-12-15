import std/[assertions, dirs, files, paths, strutils]
import std/syncio as io
import std/posix/posix as posix
import kit/app
import kit/sdl

{.feature: "assumeSync".}

var ticks = 0

proc failing(ev: Event) {.raises.} =
  case ev
  of Tick(dt):
    if dt > 0:
      inc ticks
      discard SDL_SetError("%s", cstring"openSound: missing.ogg")
      raise IOError
  else:
    discard

proc main() {.raises.} =
  # Capture stdout, where kit's logger writes, so the test's only output is
  # its final "ok".
  createDir(path("nimcache/tapp_error/tmp"))
  let capPath = path("nimcache/tapp_error/tmp/tapp_error.log")
  discard tryRemoveFile(capPath)
  io.flushFile(io.stdout)
  assert posix.dup2(1, 3) == 3
  var capC = $capPath
  let capFd = posix.open(capC.toCString,
    posix.O_WRONLY or posix.O_CREAT or posix.O_TRUNC, posix.Mode(0o600))
  assert capFd >= 0
  assert posix.dup2(capFd, 1) == 1
  discard posix.close(capFd)
  let rc = runApp(failing, "failing.c")
  io.flushFile(io.stdout)
  nimFlushStdStreams()
  assert posix.dup2(3, 1) == 1
  discard posix.close(3)

  # An error the callback lets escape ends the app after that event: runApp
  # logs the entry name, the code and SDL's error string, and returns 1.
  assert rc == 1
  assert ticks == 1
  let captured = io.readFile($capPath)
  assert captured.find("failing.c: IOError: openSound: missing.ogg") >= 0
  discard tryRemoveFile(capPath)

  io.writeLine(io.stdout, "ok")

try:
  main()
except ErrorCode as e:
  discard e
  io.quit("FAILURE: tapp_error")
