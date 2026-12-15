import std/[assertions]
import std/syncio as io
import std/posix/posix as posix
import kit/app
import kit/sdl

{.feature: "assumeSync".}

var sawClose = false
var sawQuit = false
var ticksAfterClose = 0

proc entry(ev: Event) {.raises.} =
  case ev
  of Init:
    var quitEv = default(SDL_Event)
    quitEv.`type` = SDL_EVENT_QUIT
    assert SDL_PushEvent(addr quitEv)
  of Sdl(_, kind):
    if kind == EventKind.Quit:
      assert not sawClose
      sawClose = true
  of Tick:
    if sawClose:
      inc ticksAfterClose
  of Quit:
    # SDL's quit request reached the callback first; runApp then quit.
    assert sawClose
    sawQuit = true
  of Step:
    discard

proc main() {.raises.} =
  # The callback does not call quitApp: SDL's quit request ends the app with
  # QuitSuccess once the callback has seen it.
  # Send the ANSI reset exit handler to /dev/null so the test's only output
  # is its final "ok".
  io.flushFile(io.stdout)
  assert posix.dup2(1, 3) == 3
  let nullFd = posix.open("/dev/null", posix.O_WRONLY)
  assert nullFd >= 0
  assert posix.dup2(nullFd, 1) == 1
  discard posix.close(nullFd)
  let rc = runApp(entry, "close.c")
  io.flushFile(io.stdout)
  nimFlushStdStreams()
  assert posix.dup2(3, 1) == 1
  discard posix.close(3)
  assert rc == QuitSuccess
  assert sawClose and sawQuit
  assert ticksAfterClose == 0
  io.writeLine(io.stdout, "ok")

try:
  main()
except ErrorCode as e:
  discard e
  io.quit("FAILURE: tapp_close")
