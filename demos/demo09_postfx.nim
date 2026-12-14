# kit.fx demo
# Build: cl kit.fx\demo.c
#
# Assumes shaders were pre-compiled beforehand:
#   glslc -fshader-stage=frag vhs.glsl      -o vhs.frag.spv
#   glslc -fshader-stage=frag vignette.glsl -o vignette.frag.spv
#   glslc -fshader-stage=frag fxaa.glsl     -o fxaa.frag.spv

import std/syncio
import kit

{.feature: "assumeSync".}

# ---------------------------------------------------------------------------
# Helpers: draw a placeholder scene into an SDL_GPUTexture

proc renderScene(rt: nil ptr SDL_GPUTexture) =
  let cmdbuf = SDL_AcquireGPUCommandBuffer(fx.handle())
  var ct = default(SDL_GPUColorTargetInfo)
  ct.texture = rt
  ct.load_op = SDL_GPU_LOADOP_CLEAR
  ct.store_op = SDL_GPU_STOREOP_STORE
  ct.clear_color = SDL_FColor(r: 0.10'f32, g: 0.30'f32, b: 0.50'f32,
    a: 1.0'f32)
  let rp = SDL_BeginGPURenderPass(cmdbuf, addr ct, 1'u32, nil)
  # ... replace with your real scene draw calls ...
  SDL_EndGPURenderPass(rp)
  discard SDL_SubmitGPUCommandBuffer(cmdbuf)

# ---------------------------------------------------------------------------

var fxaaPass = 0
var vhsPass = 0
var vignettePass = 0
var elapsedSec = 0.0'f32
var postfxOpen = 1

proc demo(ev: Event) =
  # --- init
  if ev.init:
    if not render.open(1280, 720, 0.85'f32, 0'u64):
      app.quit(-1)
    discard window.title("kit.fx demo")

    discard imgui.open()

    let fxOpened = fx.open()

    fxaaPass = fx.add("demos/art/fx/fxaa.frag.spv", "")
    vhsPass = fx.add("demos/art/fx/vhs.frag.spv", "")
    vignettePass = fx.add("demos/art/fx/vignette.frag.spv", "")

    # Task card: under the dummy driver fx.open() fails; KIT's C demo then
    # calls app.quit(-1) during init and exits. Keep this demo running in that
    # case; with fx unopened the fx.add calls return -1 and the fx calls below
    # are no-ops.
    if fxOpened and (fxaaPass < 0 or vhsPass < 0 or vignettePass < 0):
      app.quit(-1)

    # initial uniforms
    # vhs:      u[0] = { time, noise_str, jitter, color_bleed }
    # vignette: u[0] = { radius, softness, strength, _ }
    # fxaa:     u[0] = { 1/w, 1/h, _, _ }  (updated per frame)
    var vhsUniform: array[4, float32] = [0.0'f32, 0.05'f32, 0.005'f32,
      0.003'f32]
    discard fx.uniform(vhsPass, 0, addr vhsUniform)
    var vignetteUniform: array[4, float32] = [0.75'f32, 0.45'f32, 0.8'f32,
      0.0'f32]
    discard fx.uniform(vignettePass, 0, addr vignetteUniform)

    discard fx.enable(fxaaPass, 0) # off by default; toggle with F

  # --- events
  let emitPtr = ev.emit
  if emitPtr != nil:
    # discard SDL_ConvertEventToRenderCoordinates(render.handle(), ev.emit)
    let event = imgui.event(emitPtr)
    if event != nil:
      if event.`type` == SDL_EVENT_QUIT:
        app.quit(0)
      if event.`type` == SDL_EVENT_KEY_DOWN:
        case event.key.key
        of SDLK_ESCAPE:
          app.quit(0)
        of SDLK_F:
          discard fx.enable(fxaaPass,
            if fx.enable(fxaaPass, -1): 0 else: 1)
        of SDLK_V:
          discard fx.enable(vhsPass,
            if fx.enable(vhsPass, -1): 0 else: 1)
        of SDLK_B:
          discard fx.enable(vignettePass,
            if fx.enable(vignettePass, -1): 0 else: 1)
        else:
          discard

  # --- tick (variable dt)
  if ev.tick > 0.0'f32:
    let sz = render.size()
    elapsedSec += ev.tick

    # update time for VHS (u[0].x)
    let vhsU = fx.uniform(vhsPass, 0, nil)
    if vhsU != nil:
      vhsU[][0] = elapsedSec
      discard fx.uniform(vhsPass, 0, vhsU)

    # update inv_resolution for FXAA (u[0].xy)
    var fxaaUniform: array[4, float32] = [1.0'f32 / sz.w, 1.0'f32 / sz.h,
      0.0'f32, 0.0'f32]
    discard fx.uniform(fxaaPass, 0, addr fxaaUniform)

    # --- render
    render.clear(kitBlack)

    # 1. get scene render target (NULL if all passes disabled)
    let sceneRt = fx.begin()

    if sceneRt != nil:
      # 2. render 3D/2D scene into scene_rt via SDL_GPU
      renderScene(sceneRt)
    else:
      # No postfx: draw directly via SDL_Renderer as normal
      discard SDL_SetRenderDrawColor(render.handle(), 25'u8, 76'u8, 127'u8,
        255'u8)
      discard SDL_RenderClear(render.handle())

    # 3. run FX chain + blit result into SDL_Renderer framebuffer
    fx.finish()

    # 4. draw any SDL_Renderer HUD / UI on top
    imgui.begin()
    if ui.window("PostFX", postfxOpen) != 0:
      var on = false
      on = fx.enable(fxaaPass, -1)
      if ui.boolean("FXAA", on) != 0:
        discard fx.enable(fxaaPass, if on: 1 else: 0)
      on = fx.enable(vhsPass, -1)
      if ui.boolean("VHS", on) != 0:
        discard fx.enable(vhsPass, if on: 1 else: 0)
      on = fx.enable(vignettePass, -1)
      if ui.boolean("Vignette", on) != 0:
        discard fx.enable(vignettePass, if on: 1 else: 0)
      discard ui.windowEnd()
    imgui.finish()

    render.present()

  # --- quit
  if ev.quit:
    discard imgui.close()
    fx.close()

app.main(demo, "09_postfx.c")
syncio.quit app.run()
