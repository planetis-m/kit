import std/[assertions, syncio, strutils, dirs, paths, files, times]
import std/posix/posix as posix
import kit/[os, trace, dialog, file, clock]
import kit/private/sdlcheck

proc main() {.raises.} =
  # platform queries
  assert os.name() == "Linux"
  assert os.memory() > 0
  assert os.storage() >= 0

  createDir(path("nimcache/w1-runtime/tmp"))
  let capPath = path("nimcache/w1-runtime/tmp/tos_log.txt")
  discard tryRemoveFile(capPath)

  # beep on Linux spawns paplay asynchronously; silence the shell's stderr
  # while it starts so the test itself prints nothing but ok.
  flushFile(stdout)
  assert posix.dup2(2, 4) == 4
  let nullFd = posix.open("/dev/null", posix.O_WRONLY)
  assert nullFd >= 0
  assert posix.dup2(nullFd, 2) == 2
  discard posix.close(nullFd)
  os.beep()
  clock.sleep(initDuration(milliseconds = 20))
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

  os.log("plain message")
  os.log("percent %s %d %")
  os.log("red", Critical)
  os.log("bang", Warn, trace = true)
  flushFile(stdout)

  assert posix.dup2(3, 1) == 1
  discard posix.close(3)
  let captured = file.read(capPath)
  assert captured.startsWith("\e[0m")
  assert captured.find(" plain message\e[0m\n") >= 0
  assert captured.find(" percent %s %d %\e[0m\n") >= 0
  assert captured.find("\e[31m") >= 0
  assert captured.find(" red\e[0m\n") >= 0
  assert captured.find("\e[33m") >= 0
  assert captured.find("001: 0x") >= 0
  assert captured.find(" bang\n001: 0x") >= 0
  assert captured.find("\n\n") < 0
  discard tryRemoveFile(capPath)

  # trace
  assert trace.trace(0) == ""
  let tr = trace.trace(16)
  assert tr.len > 0
  assert tr.startsWith("001: 0x")
  assert tr[tr.len - 1] == '\n'
  assert trace.trace(-16).len > 0

  # dialog without showing a modal
  let slot = dialog.FileSlot(path: path(""), done: false)
  assert slot.path == path("")
  assert not slot.done
  slot.path = path("some/path")
  slot.done = true
  assert slot.path == path("some/path") and slot.done

  # prompt rejects no labels or more than five before showing anything
  assert dialog.prompt("Alert", "body", []) == 0
  assert dialog.prompt("Alert", "body", ["1", "2", "3", "4", "5", "6"]) == 0
  assert dialog.prompt("Fatal", "body", [], Error, callstack = true) == 0

  # sdlCheck accepts success in both build modes
  sdlCheck(true, "ok")

  echo "ok"

try:
  main()
except:
  quit "FAILURE: tos"
