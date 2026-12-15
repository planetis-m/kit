import std/[assertions]
import std/syncio as io
import std/posix/posix as posix
import kit/app

{.feature: "assumeSync".}

var selected = ""

proc entryA(ev: Event) =
  if ev.init:
    selected = "a"
  elif ev.tick > 0:
    app.quit(7)

proc entryB(ev: Event) =
  if ev.init:
    selected = "b"
  elif ev.tick > 0:
    app.quit(7)

proc entryC(ev: Event) =
  if ev.init:
    selected = "c"
  elif ev.tick > 0:
    app.quit(7)

proc main() {.raises.} =
  # Sorted order is a.c, b.c, c.c; entry = -2 selects the middle one.
  app.main(entryC, "c.c")
  app.main(entryA, "a.c")
  app.main(entryB, "b.c")

  # app.quit(7) from a tick logs the (empty) SDL error; silence stdout while
  # running, then flush the ANSI reset exit handler to /dev/null too so the
  # test's only output is its final "ok".
  io.flushFile(io.stdout)
  assert posix.dup2(1, 3) == 3
  let nullFd = posix.open("/dev/null", posix.O_WRONLY)
  assert nullFd >= 0
  assert posix.dup2(nullFd, 1) == 1
  discard posix.close(nullFd)
  let rc = app.run(entry = -2)
  io.flushFile(io.stdout)
  nimFlushStdStreams()
  assert posix.dup2(3, 1) == 1
  discard posix.close(3)
  assert rc == 7
  assert selected == "b"

  io.writeLine(io.stdout, "ok")

try:
  main()
except ErrorCode as e:
  discard e
  io.quit("FAILURE: tapp_entry")
