# kit.fx demo
# Build: cl kit.fx\demo.c
#
# Assumes shaders were pre-compiled beforehand:
#   glslc -fshader-stage=frag vhs.glsl      -o vhs.frag.spv
#   glslc -fshader-stage=frag vignette.glsl -o vignette.frag.spv
#   glslc -fshader-stage=frag fxaa.glsl     -o fxaa.frag.spv

import std/[paths, syncio]
import kit
import kit/sdl

{.feature: "assumeSync".}

# ---------------------------------------------------------------------------
# Helpers: draw a placeholder scene into an SDL_GPUTexture

proc renderScene(rt: nil ptr SDL_GPUTexture) =
  let cmdbuf = SDL_AcquireGPUCommandBuffer(fxHandle())
  var ct = default(SDL_GPUColorTargetInfo)
  ct.texture = rt
  ct.load_op = SDL_GPU_LOADOP_CLEAR
  ct.store_op = SDL_GPU_STOREOP_STORE
  ct.clear_color = SDL_FColor(r: 0.10, g: 0.30, b: 0.50,
    a: 1)
  let rp = SDL_BeginGPURenderPass(cmdbuf, addr ct, 1, nil)
  # ... replace with your real scene draw calls ...
  SDL_EndGPURenderPass(rp)
  discard SDL_SubmitGPUCommandBuffer(cmdbuf)

# ---------------------------------------------------------------------------

var fxaaPass = Pass(-1)
var vhsPass = Pass(-1)
var vignettePass = Pass(-1)
var elapsedSec: float32 = 0
var postfxOpen: set[UiFlag] = {Open}

proc demo(ev: Event) =
  # --- init
  if ev.init:
    if not openRender(1280, 720, area = 0.85):
      quitApp(QuitFailure)
    windowTitle("kit.fx demo")

    openImGui()

    discard openFx()

    fxaaPass = addPass(path("demos/art/fx/fxaa.frag.spv"))
    vhsPass = addPass(path("demos/art/fx/vhs.frag.spv"))
    vignettePass = addPass(path("demos/art/fx/vignette.frag.spv"))

    if int(fxaaPass) < 0 or int(vhsPass) < 0 or int(vignettePass) < 0:
      quitApp(QuitFailure)

    # initial uniforms
    # vhs:      u[0] = { time, noise_str, jitter, color_bleed }
    # vignette: u[0] = { radius, softness, strength, _ }
    # fxaa:     u[0] = { 1/w, 1/h, _, _ }  (updated per frame)
    let vhsUniform = vec4(0, 0.05, 0.005, 0.003)
    vhsPass.setUniform(vhsUniform)
    let vignetteUniform = vec4(0.75, 0.45, 0.8, 0)
    vignettePass.setUniform(vignetteUniform)

    fxaaPass.enabled = false # off by default; toggle with F

  # --- events
  let emitPtr = ev.emit
  if emitPtr != nil:
    # discard SDL_ConvertEventToRenderCoordinates(renderHandle(), ev.emit)
    let event = imguiEvent(emitPtr)
    if event != nil:
      if ev.kind == Quit:
        quitApp(QuitSuccess)
      if ev.kind == KeyDown:
        case event.key.key
        of SDLK_ESCAPE:
          quitApp(QuitSuccess)
        of SDLK_F:
          fxaaPass.enabled = not fxaaPass.enabled
        of SDLK_V:
          vhsPass.enabled = not vhsPass.enabled
        of SDLK_B:
          vignettePass.enabled = not vignettePass.enabled
        else:
          discard

  # --- tick (variable dt)
  if ev.tick > 0:
    let sz = renderSize()
    elapsedSec += ev.tick

    # update time for VHS (u[0].x)
    var vhsU = vhsPass.uniform()
    vhsU.x = elapsedSec
    vhsPass.setUniform(vhsU)

    # update inv_resolution for FXAA (u[0].xy)
    let fxaaUniform = vec4(1 / float32(sz.w), 1 / float32(sz.h), 0, 0)
    fxaaPass.setUniform(fxaaUniform)

    # --- render
    clearRender(colBlack)

    # 1. get scene render target (NULL if all passes disabled)
    let sceneRt = beginFx()

    if sceneRt != nil:
      # 2. render 3D/2D scene into scene_rt via SDL_GPU
      renderScene(sceneRt)
    else:
      # No postfx: draw directly via SDL_Renderer as normal
      discard SDL_SetRenderDrawColor(renderHandle(), 25, 76, 127,
        255)
      discard SDL_RenderClear(renderHandle())

    # 3. run FX chain + blit result into SDL_Renderer framebuffer
    finishFx()

    # 4. draw any SDL_Renderer HUD / UI on top
    beginImGui()
    if window("PostFX", postfxOpen):
      var on = fxaaPass.enabled
      if boolean("FXAA", on):
        fxaaPass.enabled = on
      on = vhsPass.enabled
      if boolean("VHS", on):
        vhsPass.enabled = on
      on = vignettePass.enabled
      if boolean("Vignette", on):
        vignettePass.enabled = on
      windowEnd()
    finishImGui()

    presentRender()

  # --- quit
  if ev.quit:
    closeImGui()
    closeFx()

syncio.quit runApp(demo, "09_postfx.c")
