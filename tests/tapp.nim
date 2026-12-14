import std/[assertions, strutils, math, dirs, paths, files]
import std/syncio as io
import std/posix/posix as posix
import kit/[app, file, os, display]
import kit/ffi/sdl_core

{.feature: "assumeSync".}

var sawInit = false
var sawQuit = false
var sawUserEmit = false
var tickCount = 0
var stepCount = 0
var lastTickFrame = 0'u64
var quitting = false
var quitCount = 0
var quitCalledFromTick = false

func atoiPrefix(s: string): int =
  var i = 0
  while i < s.len and s[i] in {' ', '\t', '\n', '\r', '\v', '\f'}:
    inc i
  var negative = false
  if i < s.len and s[i] in {'+', '-'}:
    negative = s[i] == '-'
    inc i
  var value = 0
  var any = false
  while i < s.len and s[i] in {'0'..'9'}:
    any = true
    value = value * 10 + ord(s[i]) - ord('0')
    inc i
  if not any:
    result = 0
  elif negative:
    result = -value
  else:
    result = value

# Registration names sorted by name, then registration order:
# "a.c" (reg 1), "a.c" (reg 3), "m.c" (reg 2), "z.c" (reg 0).
const SortedIds = [1, 3, 2, 0]

proc expectedId(): int =
  let cnt = SortedIds.len
  let num = atoiPrefix(os.arg("--main=-1"))
  var idx = num mod cnt
  idx = (idx + cnt) mod cnt
  result = SortedIds[idx]

proc maybeQuit() =
  if not quitting and sawInit and tickCount >= 11 and stepCount >= 1 and
      sawUserEmit:
    quitting = true
    app.quit(0)

proc handleEvent(id: int; ev: Event) =
  assert expectedId() == id, "app.main sort or --main selection mismatch"
  if ev.init:
    assert not sawInit
    assert ev.frame == 0'u64
    assert not ev.quit
    assert ev.step == 0.0'f32
    assert ev.tick == 0.0'f32
    assert ev.emit == nil
    assert ev.kind == 0'u32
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
    userEv.user.code = 77'i32
    assert SDL_PushEvent(addr userEv)
  elif ev.quit:
    assert not sawQuit
    assert ev.frame == 0'u64
    assert not ev.init
    assert ev.step == 0.0'f32
    assert ev.tick == 0.0'f32
    assert ev.emit == nil
    assert ev.kind == 0'u32
    sawQuit = true
    inc quitCount
  else:
    var isTickEvent = false
    let emitPtr = ev.emit
    if emitPtr != nil:
      assert sawInit
      assert not ev.init and not ev.quit
      assert ev.step == 0.0'f32 and ev.tick == 0.0'f32
      assert ev.kind == emitPtr[].`type`
      if ev.kind == SDL_EVENT_USER:
        assert emitPtr[].user.code == 77'i32
        sawUserEmit = true
    elif ev.step != 0.0'f32:
      assert sawInit
      assert not ev.init and not ev.quit
      assert ev.emit == nil
      assert ev.tick == 0.0'f32
      assert ev.kind == 0'u32
      assert ev.frame == lastTickFrame
      inc stepCount
    else:
      assert sawInit
      assert not ev.init and not ev.quit
      assert ev.emit == nil
      assert ev.step == 0.0'f32
      assert ev.tick >= 0.0'f32 and ev.tick <= 1.0'f32
      assert ev.kind == 0'u32
      if tickCount == 0:
        assert ev.frame == 1'u64
      else:
        assert ev.frame == lastTickFrame + 1'u64
      lastTickFrame = ev.frame
      inc tickCount
      isTickEvent = true
    if isTickEvent:
      maybeQuit()
      if quitting:
        assert not ev.quit, "app.quit must not overwrite the dispatched event"
        quitCalledFromTick = true

proc entry0(ev: Event) = handleEvent(0, ev)
proc entry1(ev: Event) = handleEvent(1, ev)
proc entry2(ev: Event) = handleEvent(2, ev)
proc entry3(ev: Event) = handleEvent(3, ev)

proc main() {.raises.} =
  app.main(entry0, "z.c")
  app.main(entry1, "a.c")
  app.main(entry2, "m.c")
  app.main(entry3, "a.c")

  let rc = app.run(
    "SDL_HINT_NO_SIGNAL_HANDLERS=1\r\nSDL.app.metadata.name=TappMeta\n")
  assert rc == 0
  assert sawInit and sawQuit and sawUserEmit
  assert tickCount >= 11
  assert stepCount >= 1
  assert quitting
  assert quitCalledFromTick
  assert quitCount == 1
  let lastEvent = app.event()
  assert lastEvent.quit and not lastEvent.init
  assert lastEvent.emit == nil

  # app.run registered the ANSI reset exit handler. Run the exit handlers once
  # here while capturing stdout so the reset is asserted and the test's final
  # line remains "ok".
  io.flushFile(io.stdout)
  createDir(path("nimcache/w1-runtime/tmp"))
  let capPath = "nimcache/w1-runtime/tmp/tapp_reset.bin"
  discard tryRemoveFile(path(capPath))
  assert posix.dup2(1'i32, 3'i32) == 3'i32
  var capC = capPath
  let capFd = posix.open(capC.toCString,
    posix.O_WRONLY or posix.O_CREAT or posix.O_TRUNC, posix.Mode(0o600))
  assert capFd >= 0'i32
  assert posix.dup2(capFd, 1'i32) == 1'i32
  discard posix.close(capFd)
  nimFlushStdStreams()
  assert posix.dup2(3'i32, 1'i32) == 1'i32
  discard posix.close(3'i32)
  let captured = file.read(capPath)
  assert captured == "\e[0m"
  discard tryRemoveFile(path(capPath))

  io.writeLine(io.stdout, "ok")

try:
  main()
except ErrorCode as e:
  discard e
  io.quit("FAILURE: tapp")
