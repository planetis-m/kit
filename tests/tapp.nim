import std/[assertions, dirs, files, paths, strutils]
import std/syncio as io
import std/posix/posix as posix
import kit/app
import kit/sdl

{.feature: "assumeSync".}

var sawInit = false
var sawQuit = false
var sawUserEmit = false
var tickCount = 0
var stepCount = 0
var lastTickFrame: uint64 = 0
var quitting = false
var quitCount = 0
var quitCalledFromTick = false

# Registration names sorted by name, then registration order:
# "a.c" (reg 1), "a.c" (reg 3), "m.c" (reg 2), "z.c" (reg 0).
const SortedIds = [1, 3, 2, 0]

var logged = ""
proc captureLog(userdata: nil pointer; category: cint; priority: SDL_LogPriority;
    message: SDL_ConstCString) {.cdecl.} =
  discard userdata
  discard category
  discard priority
  if message != nil:
    logged.add $cast[cstring](message)

proc maybeQuit() =
  if not quitting and sawInit and tickCount >= 11 and stepCount >= 1 and
      sawUserEmit:
    quitting = true
    quitApp(QuitSuccess)

proc handleEvent(id: int; ev: Event) =
  assert SortedIds[SortedIds.len - 1] == id,
    "registerApp default selection mismatch"
  if ev.init:
    assert not sawInit
    assert ev.frame == 0
    assert not ev.quit
    assert ev.step == 0
    assert ev.tick == 0
    assert ev.emit == nil
    assert ev.kind == First
    let meta = SDL_GetAppMetadataProperty(SDL_PROP_APP_METADATA_NAME_STRING)
    assert meta != nil
    assert $meta == "TappMeta"
    let hint = SDL_GetHint(SDL_HINT_NO_SIGNAL_HANDLERS)
    assert hint != nil
    assert $hint == "1"
    sawInit = true
    var userEv = default(SDL_Event)
    userEv.`type` = SDL_EVENT_USER
    userEv.user.`type` = SDL_EVENT_USER
    userEv.user.code = 77
    assert SDL_PushEvent(addr userEv)
  elif ev.quit:
    assert not sawQuit
    assert ev.frame == 0
    assert not ev.init
    assert ev.step == 0
    assert ev.tick == 0
    assert ev.emit == nil
    assert ev.kind == First
    sawQuit = true
    inc quitCount
  else:
    var isTickEvent = false
    let emitPtr = ev.emit
    if emitPtr != nil:
      assert sawInit
      assert not ev.init and not ev.quit
      assert ev.step == 0 and ev.tick == 0
      assert ev.kind == EventKind(emitPtr[].`type`)
      if ev.kind == User:
        assert emitPtr[].user.code == 77
        sawUserEmit = true
    elif ev.step != 0:
      assert sawInit
      assert not ev.init and not ev.quit
      assert ev.emit == nil
      assert ev.tick == 0
      assert ev.kind == First
      assert ev.frame == lastTickFrame
      assert ev.step > 0 and ev.step < 1000
      inc stepCount
    else:
      assert sawInit
      assert not ev.init and not ev.quit
      assert ev.emit == nil
      assert ev.step == 0
      assert ev.tick >= 0 and ev.tick <= 1
      assert ev.kind == First
      if tickCount == 0:
        assert ev.frame == 1
      else:
        assert ev.frame == lastTickFrame + 1
      lastTickFrame = ev.frame
      inc tickCount
      isTickEvent = true
    if isTickEvent:
      maybeQuit()
      if quitting:
        assert not ev.quit, "quitApp must not overwrite the dispatched event"
        quitCalledFromTick = true

proc entry0(ev: Event) {.raises.} = handleEvent(0, ev)
proc entry1(ev: Event) {.raises.} = handleEvent(1, ev)
proc entry2(ev: Event) {.raises.} = handleEvent(2, ev)
proc entry3(ev: Event) {.raises.} = handleEvent(3, ev)

proc main() {.raises.} =
  # No entry point registered yet: runApp returns 0.
  assert runApp() == 0

  registerApp(entry0, "z.c")
  registerApp(entry1, "a.c")
  registerApp(entry2, "m.c")
  registerApp(entry3, "a.c")

  # Out-of-range entry indices log a message and return 1 without running.
  SDL_SetLogOutputFunction(captureLog, nil)
  assert runApp(entry = 4) == 1
  assert logged.find("entry index 4") >= 0 and
    logged.find("out of range") >= 0
  logged = ""
  assert runApp(entry = -5) == 1
  assert logged.find("entry index -5") >= 0 and
    logged.find("out of range") >= 0

  let rc = runApp(
    "SDL_HINT_NO_SIGNAL_HANDLERS=1\r\nSDL.app.metadata.name=TappMeta\n")
  assert rc == 0
  assert sawInit and sawQuit and sawUserEmit
  assert tickCount >= 11
  assert stepCount >= 1
  assert quitting
  assert quitCalledFromTick
  assert quitCount == 1
  let lastEvent = event
  assert lastEvent.quit and not lastEvent.init
  assert lastEvent.emit == nil

  # runApp registered the ANSI reset exit handler. Run the exit handlers once
  # here while capturing stdout so the reset is asserted and the test's final
  # line remains "ok".
  io.flushFile(io.stdout)
  createDir(path("nimcache/w1-runtime/tmp"))
  let capPath = path("nimcache/w1-runtime/tmp/tapp_reset.bin")
  discard tryRemoveFile(capPath)
  assert posix.dup2(1, 3) == 3
  var capC = $capPath
  let capFd = posix.open(capC.toCString,
    posix.O_WRONLY or posix.O_CREAT or posix.O_TRUNC, posix.Mode(0o600))
  assert capFd >= 0
  assert posix.dup2(capFd, 1) == 1
  discard posix.close(capFd)
  nimFlushStdStreams()
  assert posix.dup2(3, 1) == 1
  discard posix.close(3)
  let captured = io.readFile($capPath)
  assert captured == "\e[0m"
  discard tryRemoveFile(capPath)

  io.writeLine(io.stdout, "ok")

try:
  main()
except ErrorCode as e:
  discard e
  io.quit("FAILURE: tapp")
