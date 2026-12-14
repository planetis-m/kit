import std/[assertions, syncio, strutils, dirs, paths, files]
import std/posix/posix as posix
import kit/[os, trace, dialog, asserts, file, sleep]

proc main() {.raises.} =
  # arguments: the acceptance command passes none, so argc is 1 (argv[0])
  assert os.argc() == 1
  assert os.argv(0).len > 0
  assert os.argv(1) == os.argv(0)  # KIT's modulo wraps out-of-range indices
  assert os.argv(0) == os.argv(-1)
  assert os.arg("--main=-1") == "-1"
  assert os.arg("--key=default") == "default"
  assert os.arg("--flag") == "0"
  assert os.arg("--missing") == "0"
  assert os.arg("") == ""
  assert os.arg("=x") == "x"

  # platform queries
  assert os.name() == "Linux"
  assert os.memory() > 0
  assert os.storage() >= 0

  createDir(path("nimcache/w1-runtime/tmp"))
  let capPath = "nimcache/w1-runtime/tmp/tos_log.txt"
  discard tryRemoveFile(path(capPath))

  # beep on Linux spawns paplay asynchronously; silence the shell's stderr
  # while it starts so the test itself prints nothing but ok.
  flushFile(stdout)
  assert posix.dup2(2'i32, 4'i32) == 4'i32
  let nullFd = posix.open("/dev/null", posix.O_WRONLY)
  assert nullFd >= 0'i32
  assert posix.dup2(nullFd, 2'i32) == 2'i32
  discard posix.close(nullFd)
  os.beep()
  sleep.ms(20.0'f64)
  assert posix.dup2(4'i32, 2'i32) == 2'i32
  discard posix.close(4'i32)

  # logging: redirect stdout to a file and check the exact logger format
  assert posix.dup2(1'i32, 3'i32) == 3'i32
  var capC = capPath
  let capFd = posix.open(capC.toCString,
    posix.O_WRONLY or posix.O_CREAT or posix.O_TRUNC, posix.Mode(0o600))
  assert capFd >= 0'i32
  assert posix.dup2(capFd, 1'i32) == 1'i32
  discard posix.close(capFd)

  os.log("plain message")
  os.log("percent %s %d %")
  os.log("\1red\7 plain")
  os.log("!bang")
  flushFile(stdout)

  assert posix.dup2(3'i32, 1'i32) == 1'i32
  discard posix.close(3'i32)
  let captured = file.read(capPath)
  assert captured.startsWith("\e[0m")
  assert captured.find(" plain message\e[0m\n\n") >= 0
  assert captured.find(" percent %s %d %\e[0m\n\n") >= 0
  assert captured.find("\e[34m") >= 0
  assert captured.find(" red\e[0m plain\e[0m\n\n") >= 0
  assert captured.find("001: 0x") >= 0
  assert captured.find("\e[6m") >= 0
  assert captured.find(" bang\e[0m\n\n") >= 0
  discard tryRemoveFile(path(capPath))

  # trace
  assert trace.trace(0) == ""
  let tr = trace.trace(16)
  assert tr.len > 0
  assert tr.startsWith("001: 0x")
  assert tr[tr.len - 1] == '\n'
  assert trace.trace(-16).len > 0

  # dialog without showing a modal
  let slot = dialog.FileSlot(path: "", done: false)
  assert slot.path == ""
  assert not slot.done
  slot.path = "some/path"
  slot.done = true
  assert slot.path == "some/path" and slot.done

  # prompt rejects out-of-range button counts before showing anything
  assert dialog.prompt("Alert", "body", 0) == 0
  assert dialog.prompt("Alert", "body", 6) == 0
  assert dialog.prompt("Alert", "body", -6) == 0
  assert dialog.prompt("!Fatal", "!body", 0) == 0

  # sdlCheck accepts success in both build modes
  dialog.sdlCheck(true, "ok")
  assert asserts.debug(true)

  echo "ok"

try:
  main()
except:
  quit "FAILURE: tos"
