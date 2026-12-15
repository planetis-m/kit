import std/[assertions]
import std/syncio as io
import std/posix/posix as posix
import kit/app

{.feature: "assumeSync".}

var selected = ""

proc entryA(ev: Event) {.raises.} =
  case ev
  of Init:
    selected = "a"
  of Tick(dt):
    if dt > 0:
      quitApp(QuitFailure)
  else:
    discard

proc entryB(ev: Event) {.raises.} =
  case ev
  of Init:
    selected = "b"
  of Tick(dt):
    if dt > 0:
      quitApp(QuitFailure)
  else:
    discard

proc entryC(ev: Event) {.raises.} =
  case ev
  of Init:
    selected = "c"
  of Tick(dt):
    if dt > 0:
      quitApp(QuitFailure)
  else:
    discard

proc main() {.raises.} =
  # Sorted order is a.c, b.c, c.c; entry = -2 selects the middle one.
  registerApp(entryC, "c.c")
  registerApp(entryA, "a.c")
  registerApp(entryB, "b.c")

  # quitApp(QuitFailure) from a tick logs the (empty) SDL error; silence stdout while
  # running, then flush the ANSI reset exit handler to /dev/null too so the
  # test's only output is its final "ok".
  io.flushFile(io.stdout)
  assert posix.dup2(1, 3) == 3
  let nullFd = posix.open("/dev/null", posix.O_WRONLY)
  assert nullFd >= 0
  assert posix.dup2(nullFd, 1) == 1
  discard posix.close(nullFd)
  let rc = runApp(entry = -2)
  io.flushFile(io.stdout)
  nimFlushStdStreams()
  assert posix.dup2(3, 1) == 1
  discard posix.close(3)
  assert rc == QuitFailure
  assert selected == "b"

  io.writeLine(io.stdout, "ok")

try:
  main()
except ErrorCode as e:
  discard e
  io.quit("FAILURE: tapp_entry")
