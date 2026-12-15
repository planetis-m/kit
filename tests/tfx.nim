import std/[assertions, strutils, syncio]
import kit/ffi/[sdl_core, sdl_gpu, sdl_video, vendor]
import kit/[fx, render]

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

# Before render/fx are opened, the service is closed and every member is safe.
block closed_initial:
  assert fx.handle() == nil
  assert fx.begin() == nil
  assert not fx.enable(0, 1)
  assert fx.uniform(0, 0, nil) == nil
  assert fx.uniform(-1, -1, nil) == nil
  fx.finish()
  fx.close()
  assert fx.handle() == nil

assert render.open(64, 64, 0.5'f32, 0'u64)
SDL_SetLogOutputFunction(captureLog, nil)
let passthrough = KitDir & "/demos/art/fx/passthrough.frag.spv"
let missingPath = "nimcache/w2-fx/tmp/no_such_shader.spv"

resetLog()
let opened = fx.open()
if opened:
  echo "path: real gpu chain"
  assert fx.handle() != nil
  assert logCount == 1
  assert logLast.startsWith("[kit.fx] init ok. renderer=")

  # Missing fragment with a device: the built-in vertex shader succeeds and
  # is released, then the fragment path is reported missing.
  resetLog()
  assert fx.add(missingPath) == -1
  assert logCount == 1
  assert logLast == "[kit.fx] missing shader: " & missingPath

  resetLog()
  let idx = fx.add(passthrough)
  assert idx == 0
  assert logLast == "[kit.fx] pass[0] '" & passthrough & "' added"

  assert fx.enable(idx, -1)
  assert not fx.enable(idx, 0)
  assert not fx.enable(idx, -1)
  assert fx.enable(idx, 1)
  assert fx.enable(idx, -1)
  assert not fx.enable(-1, 1)
  assert not fx.enable(1, 1)

  var vals: array[4, float32] = [1.0'f32, 2.0'f32, 3.0'f32, 4.0'f32]
  let p0 = fx.uniform(idx, 0, addr vals)
  assert p0 != nil
  if p0 != nil:
    assert p0[][0] == 1.0'f32
    assert p0[][1] == 2.0'f32
    assert p0[][2] == 3.0'f32
    assert p0[][3] == 4.0'f32
    p0[][2] = 9.0'f32
  let q0 = fx.uniform(idx, 0)
  assert q0 != nil
  if q0 != nil:
    assert q0[][2] == 9.0'f32
  var slotVals: array[4, float32] = [5.0'f32, 6.0'f32, 7.0'f32, 8.0'f32]
  assert fx.uniform(idx, 7, addr slotVals) != nil
  assert fx.uniform(idx, 8, nil) == nil
  assert fx.uniform(idx, -1, nil) == nil
  assert fx.uniform(-1, 0, nil) == nil
  assert fx.uniform(1, 0, nil) == nil

  let rt = fx.begin()
  assert rt != nil
  fx.finish()
  assert not fx.enable(idx, 0)
  assert fx.begin() == nil
  fx.finish()
  assert fx.enable(idx, 1)
  let rt2 = fx.begin()
  assert rt2 != nil
  fx.finish()

  fx.close()
  assert fx.handle() == nil
  assert fx.begin() == nil
  assert not fx.enable(0, 1)
  assert fx.uniform(0, 0, nil) == nil
  resetLog()
  assert fx.add(passthrough) == -1
else:
  echo "path: no gpu device"
  assert fx.handle() == nil
  assert logCount == 1
  assert logLast.startsWith("[kit.fx] SDL_CreateGPUDevice failed: ")

  # Missing fragment: the built-in vertex shader is tried first, then the
  # fragment path is reported missing.
  resetLog()
  assert fx.add(missingPath) == -1
  assert logCount == 2
  assert logLast == "[kit.fx] missing shader: " & missingPath

  # A real fragment file reaches SDL_CreateGPUShader for both built-in vertex
  # and fragment stages; both fail with no GPU device.
  resetLog()
  assert fx.add(passthrough) == -1
  assert logCount == 2
  assert logLast.startsWith(
    "[kit.fx] SDL_CreateGPUShader failed (" & passthrough & "): ")

  assert not fx.enable(0, 0)
  assert not fx.enable(-1, 1)
  assert not fx.enable(0, -1)
  assert fx.uniform(0, 0, nil) == nil
  assert fx.uniform(0, 8, nil) == nil
  assert fx.uniform(0, -1, nil) == nil
  assert fx.begin() == nil
  fx.finish()
  fx.close()
  assert fx.handle() == nil
  fx.close()
  assert fx.handle() == nil

echo "ok"
