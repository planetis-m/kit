import std/[assertions, paths, strutils, syncio]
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

func isZero(v: array[4, float32]): bool =
  result = v[0] == 0 and v[1] == 0 and v[2] == 0 and v[3] == 0

# Before render/fx are opened, the service is closed and every member is safe.
block closed_initial:
  assert fx.handle() == nil
  assert fx.begin() == nil
  assert not fx.enable(0, true)
  assert isZero(fx.uniform(0))
  assert isZero(fx.uniform(-1, slot = -1))
  fx.finish()
  fx.close()
  assert fx.handle() == nil

assert render.open(64, 64, area = 0.5)
SDL_SetLogOutputFunction(captureLog, nil)
let passthrough = path(KitDir) / path("demos/art/fx/passthrough.frag.spv")
let missingPath = path("nimcache/w2-fx/tmp/no_such_shader.spv")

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
  assert fx.addPass(missingPath) == -1
  assert logCount == 1
  assert logLast == "[kit.fx] missing shader: " & $missingPath

  resetLog()
  let idx = fx.addPass(passthrough)
  assert idx == 0
  assert logLast == "[kit.fx] pass[0] '" & $passthrough & "' added"

  assert fx.enable(idx)
  assert not fx.enable(idx, false)
  assert not fx.enable(idx)
  assert fx.enable(idx, true)
  assert fx.enable(idx)
  assert not fx.enable(-1, true)
  assert not fx.enable(1, true)

  let vals: array[4, float32] = [1, 2, 3, 4]
  fx.setUniform(idx, vals)
  let p0 = fx.uniform(idx)
  assert p0[0] == 1
  assert p0[1] == 2
  assert p0[2] == 3
  assert p0[3] == 4
  var edited = p0
  edited[2] = 9
  fx.setUniform(idx, edited)
  let q0 = fx.uniform(idx)
  assert q0[2] == 9
  let slotVals: array[4, float32] = [5, 6, 7, 8]
  fx.setUniform(idx, slotVals, slot = 7)
  let s7 = fx.uniform(idx, slot = 7)
  assert s7[0] == 5 and s7[1] == 6 and s7[2] == 7 and s7[3] == 8
  assert isZero(fx.uniform(idx, slot = 8))
  assert isZero(fx.uniform(idx, slot = -1))
  assert isZero(fx.uniform(-1))
  assert isZero(fx.uniform(1))

  let rt = fx.begin()
  assert rt != nil
  fx.finish()
  assert not fx.enable(idx, false)
  assert fx.begin() == nil
  fx.finish()
  assert fx.enable(idx, true)
  let rt2 = fx.begin()
  assert rt2 != nil
  fx.finish()

  fx.close()
  assert fx.handle() == nil
  assert fx.begin() == nil
  assert not fx.enable(0, true)
  assert isZero(fx.uniform(0))
  resetLog()
  assert fx.addPass(passthrough) == -1
else:
  echo "path: no gpu device"
  assert fx.handle() == nil
  assert logCount == 1
  assert logLast.startsWith("[kit.fx] SDL_CreateGPUDevice failed: ")

  # Missing fragment: the built-in vertex shader is tried first, then the
  # fragment path is reported missing.
  resetLog()
  assert fx.addPass(missingPath) == -1
  assert logCount == 2
  assert logLast == "[kit.fx] missing shader: " & $missingPath

  # A real fragment file reaches SDL_CreateGPUShader for both built-in vertex
  # and fragment stages; both fail with no GPU device.
  resetLog()
  assert fx.addPass(passthrough) == -1
  assert logCount == 2
  assert logLast.startsWith(
    "[kit.fx] SDL_CreateGPUShader failed (" & $passthrough & "): ")

  assert not fx.enable(0, false)
  assert not fx.enable(-1, true)
  assert not fx.enable(0)
  assert isZero(fx.uniform(0))
  assert isZero(fx.uniform(0, slot = 8))
  assert isZero(fx.uniform(0, slot = -1))
  assert fx.begin() == nil
  fx.finish()
  fx.close()
  assert fx.handle() == nil
  fx.close()
  assert fx.handle() == nil

echo "ok"
