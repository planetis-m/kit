import std/[assertions, paths, strutils, syncio]
import kit/ffi/[sdl_core, sdl_gpu, sdl_video]
import kit/[fx, render, types]

{.feature: "assumeSync".}

var logCount = 0
var logLast = ""

proc captureLog(userdata: nil pointer; category: cint; priority: SDL_LogPriority;
    message: SDL_ConstCString) {.cdecl.} =
  discard userdata
  discard category
  discard priority
  inc logCount
  logLast = if message == nil: "" else: $cast[cstring](message)

proc resetLog() =
  logCount = 0
  logLast = ""

func isZero(v: Vec4): bool =
  result = v.x == 0 and v.y == 0 and v.z == 0 and v.w == 0

template expectError(code: ErrorCode; msg: string; body: untyped) =
  # `body` raises `code` and leaves `msg` at the start of SDL's error string.
  try:
    body
    assert false, "no error raised"
  except ErrorCode as e:
    assert e == code
    assert ($SDL_GetError()).startsWith(msg)

# Before render/fx are opened, the service is closed and every member is safe.
block closed_initial:
  assert fxHandle() == nil
  assert beginFx() == nil
  let closedPass = Pass(0)
  closedPass.enabled = true
  assert not closedPass.enabled
  assert isZero(closedPass.uniform())
  let bad = Pass(-1)
  bad.enabled = true
  assert not bad.enabled
  assert isZero(bad.uniform(slot = -1))
  finishFx()
  closeFx()
  assert fxHandle() == nil

proc main() {.raises.} =
  openRender(64, 64, area = 0.5)
  SDL_SetLogOutputFunction(captureLog, nil)
  let passthrough = path("tests/data/passthrough.frag.spv")
  let missingPath = path("nimcache/w2-fx/tmp/no_such_shader.spv")

  resetLog()
  var opened = true
  try:
    openFx()
  except ErrorCode as e:
    assert e == Failure
    opened = false
  if opened:
    echo "path: real gpu chain"
    assert fxHandle() != nil
    assert logCount == 1
    assert logLast.startsWith("[kit.fx] init ok. renderer=")

    # Missing fragment with a device: the built-in vertex shader succeeds and
    # is released, then the fragment path raises, with nothing logged.
    resetLog()
    expectError(IOError, "addPass: " & $missingPath):
      discard addPass(missingPath)
    assert logCount == 0

    resetLog()
    let p = addPass(passthrough)
    assert int(p) == 0
    assert logLast == "[kit.fx] pass[0] '" & $passthrough & "' added"

    assert p.enabled
    p.enabled = false
    assert not p.enabled
    p.enabled = true
    assert p.enabled
    let badNeg = Pass(-1)
    badNeg.enabled = true
    assert not badNeg.enabled
    let badHigh = Pass(1)
    badHigh.enabled = true
    assert not badHigh.enabled

    let vals = vec4(1, 2, 3, 4)
    p.setUniform(vals)
    let p0 = p.uniform()
    assert p0.x == 1
    assert p0.y == 2
    assert p0.z == 3
    assert p0.w == 4
    var edited = p0
    edited.z = 9
    p.setUniform(edited)
    let q0 = p.uniform()
    assert q0.z == 9
    let slotVals = vec4(5, 6, 7, 8)
    p.setUniform(slotVals, slot = 7)
    let s7 = p.uniform(slot = 7)
    assert s7.x == 5 and s7.y == 6 and s7.z == 7 and s7.w == 8
    assert isZero(p.uniform(slot = 8))
    assert isZero(p.uniform(slot = -1))
    assert isZero(badNeg.uniform())
    assert isZero(badHigh.uniform())

    let rt = beginFx()
    assert rt != nil
    finishFx()
    p.enabled = false
    assert beginFx() == nil
    finishFx()
    p.enabled = true
    let rt2 = beginFx()
    assert rt2 != nil
    finishFx()

    # A disabled pass between enabled ones is skipped by the ping-pong chain.
    let p2 = addPass(passthrough)
    let p3 = addPass(passthrough)
    assert int(p2) == 1 and int(p3) == 2
    p2.enabled = false
    assert beginFx() != nil
    finishFx()
    p.enabled = false
    p3.enabled = false
    assert beginFx() == nil
    finishFx()
    p.enabled = true
    p2.enabled = true
    p3.enabled = true

    # The pass table holds 32 passes; the last slot is usable and then full.
    for idx in 3 ..< 32:
      assert int(addPass(passthrough)) == idx
    let last = Pass(31)
    last.setUniform(vec4(1, 1, 1, 1), slot = 7)
    assert last.uniform(slot = 7).x == 1
    last.enabled = false
    assert not last.enabled
    expectError(FullError, "addPass: too many passes"):
      discard addPass(passthrough)
    assert beginFx() != nil
    finishFx()

    closeFx()
    assert fxHandle() == nil
    assert beginFx() == nil
    let closedAfter = Pass(0)
    closedAfter.enabled = true
    assert not closedAfter.enabled
    assert isZero(closedAfter.uniform())
    expectError(Failure, "addPass: built-in: "):
      discard addPass(passthrough)
  else:
    echo "path: no gpu device"
    assert fxHandle() == nil
    assert logCount == 0
    assert ($SDL_GetError()).startsWith("openFx: ")

    # With no GPU device the built-in vertex shader, built first, fails for any
    # fragment file.
    expectError(Failure, "addPass: built-in: "):
      discard addPass(missingPath)
    expectError(Failure, "addPass: built-in: "):
      discard addPass(passthrough)
    assert logCount == 0

    let noPass = Pass(0)
    noPass.enabled = false
    assert not noPass.enabled
    let bad = Pass(-1)
    bad.enabled = true
    assert not bad.enabled
    assert not noPass.enabled
    assert isZero(noPass.uniform())
    assert isZero(noPass.uniform(slot = 8))
    assert isZero(noPass.uniform(slot = -1))
    assert beginFx() == nil
    finishFx()
    closeFx()
    assert fxHandle() == nil
    closeFx()
    assert fxHandle() == nil

  echo "ok"

try:
  main()
except ErrorCode as e:
  quit("FAILURE: tfx: " & $e)
