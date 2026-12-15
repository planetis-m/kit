## KIT's fx service: an offscreen SDL_GPU post-processing chain that
## ping-pongs between two render targets and blits the result through
## `renderHandle` (kits/kit.fx/kit.fx.h, kit.c 316-320).

{.feature: "assumeSync".}

import std/[compilation, paths, syncio]
import kit/ffi/[sdl_core, sdl_gpu, sdl_video]
import kit/private/sdllog
import kit/render
import kit/types

const
  MaxPasses = 32
  MaxUniforms = 8

# Built-in fullscreen-triangle vertex shader SPIR-V from KIT's kit.fx.h.
const FullQuadSpv = staticRead("fullquad.spv")


type
  FxPass = object
    pipeline: nil ptr SDL_GPUGraphicsPipeline
    u: array[MaxUniforms, Vec4]
    ucount: range[0..MaxUniforms]
    enabled: bool

  FxState = object
    dev: nil ptr SDL_GPUDevice
    sampler: nil ptr SDL_GPUSampler
    rt: array[2, nil ptr SDL_GPUTexture]  ## the scene renders into rt[0]
    w, h: int
    fmt: SDL_GPUTextureFormat
    passes: array[MaxPasses, FxPass]
    passCount: range[0..MaxPasses]
    enabledCount: int
    sdlTex: nil ptr SDL_Texture
    gpuRenderer: bool

var state: FxState = default(FxState)
var handleValue: nil ptr SDL_GPUDevice = nil

proc readBytes(path: Path; data: var string): bool =
  result = false
  var f: File
  # GAP: std/syncio open takes a string path, because it has no Path
  # overload yet; see https://github.com/planetis-m/nimony-bugs-llms/issues/948.
  var fileName = $path
  if open(f, fileName, fmRead):
    try:
      data = readAll(f)
      result = true
    except ErrorCode as e:
      discard e
    finally:
      close(f)
  else:
    data = ""

proc shader(dev: nil ptr SDL_GPUDevice; path: Path;
    stage: SDL_GPUShaderStage; numSamplers, numUbos: uint32):
    nil ptr SDL_GPUShader =
  var data = ""
  var haveFile = false
  let name = $path
  if name.len > 0:
    # KIT treats an empty file as a non-null zero-sized buffer because
    # SDL_malloc(0) is non-null on glibc.
    haveFile = readBytes(path, data) and data.len > 0
  var useBuiltin = false
  if not haveFile and stage == SDL_GPU_SHADERSTAGE_VERTEX:
    useBuiltin = true
  if not haveFile and not useBuiltin:
    sdlLog(&("[kit.fx] missing shader: ", name))
    result = nil
  else:
    var codePtr: nil ptr uint8 = nil
    var codeSize = 0
    if useBuiltin:
      codePtr = cast[nil ptr uint8](readRawData(FullQuadSpv))
      codeSize = FullQuadSpv.len
    else:
      codePtr = cast[nil ptr uint8](readRawData(data))
      codeSize = data.len
    var ci = default(SDL_GPUShaderCreateInfo)
    ci.code = codePtr
    ci.code_size = csize_t(codeSize)
    ci.entrypoint = "main".cstring
    ci.format = SDL_GPU_SHADERFORMAT_SPIRV
    ci.stage = stage
    ci.num_samplers = numSamplers
    ci.num_uniform_buffers = numUbos
    let sh = SDL_CreateGPUShader(dev, addr ci)
    if sh == nil:
      let label = if name.len > 0: name else: "built-in"
      sdlLog(&("[kit.fx] SDL_CreateGPUShader failed (", label, "): ",
        $SDL_GetError()))
    result = sh

proc makeRt(dev: nil ptr SDL_GPUDevice; w, h: int;
    fmt: SDL_GPUTextureFormat): nil ptr SDL_GPUTexture =
  var ci = default(SDL_GPUTextureCreateInfo)
  ci.`type` = SDL_GPU_TEXTURETYPE_2D
  ci.format = fmt
  ci.usage = SDL_GPU_TEXTUREUSAGE_COLOR_TARGET or SDL_GPU_TEXTUREUSAGE_SAMPLER
  ci.width = uint32(w)
  ci.height = uint32(h)
  ci.layer_count_or_depth = 1
  ci.num_levels = 1
  let t = SDL_CreateGPUTexture(dev, addr ci)
  if t == nil:
    sdlLog(&("[kit.fx] SDL_CreateGPUTexture failed: ", $SDL_GetError()))
  result = t

proc fxInit(): bool =
  state = default(FxState)
  let rname = SDL_GetRendererName(renderHandle())
  state.gpuRenderer = $rname == "gpu"
  state.dev = SDL_CreateGPUDevice(SDL_GPU_SHADERFORMAT_SPIRV, false, nil)
  if state.dev == nil:
    sdlLog(&("[kit.fx] SDL_CreateGPUDevice failed: ", $SDL_GetError()))
    result = false
  else:
    state.fmt = SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM
    let sz = renderSize()
    state.w = sz.w
    state.h = sz.h
    state.rt[0] = makeRt(state.dev, state.w, state.h, state.fmt)
    state.rt[1] = makeRt(state.dev, state.w, state.h, state.fmt)
    if state.rt[0] == nil or state.rt[1] == nil:
      result = false
    else:
      var sci = default(SDL_GPUSamplerCreateInfo)
      sci.min_filter = SDL_GPU_FILTER_LINEAR
      sci.mag_filter = SDL_GPU_FILTER_LINEAR
      sci.mipmap_mode = SDL_GPU_SAMPLERMIPMAPMODE_LINEAR
      sci.address_mode_u = SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE
      sci.address_mode_v = SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE
      sci.address_mode_w = SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE
      state.sampler = SDL_CreateGPUSampler(state.dev, addr sci)
      if state.sampler == nil:
        result = false
      else:
        let gpuFlag = if state.gpuRenderer: 1 else: 0
        sdlLog(&("[kit.fx] init ok. renderer=", $rname, " gpu_renderer=",
          gpuFlag, " size=", state.w, "x", state.h))
        result = true

proc resizeIfNeeded() =
  let sz = renderSize()
  let w = sz.w
  let h = sz.h
  if w != state.w or h != state.h:
    SDL_ReleaseGPUTexture(state.dev, state.rt[0])
    SDL_ReleaseGPUTexture(state.dev, state.rt[1])
    let sdl = state.sdlTex
    if sdl != nil and not state.gpuRenderer:
      SDL_DestroyTexture(sdl)
      state.sdlTex = nil
    state.rt[0] = makeRt(state.dev, w, h, state.fmt)
    state.rt[1] = makeRt(state.dev, w, h, state.fmt)
    state.w = w
    state.h = h

proc rebuildSdlTexGpuPath(srcGpuTex: nil ptr SDL_GPUTexture) =
  let props = SDL_CreateProperties()
  discard SDL_SetNumberProperty(props,
    SDL_PROP_TEXTURE_CREATE_FORMAT_NUMBER, int64(SDL_PIXELFORMAT_RGBA32))
  discard SDL_SetNumberProperty(props,
    SDL_PROP_TEXTURE_CREATE_ACCESS_NUMBER, int64(SDL_TEXTUREACCESS_STATIC))
  discard SDL_SetNumberProperty(props,
    SDL_PROP_TEXTURE_CREATE_WIDTH_NUMBER, int64(state.w))
  discard SDL_SetNumberProperty(props,
    SDL_PROP_TEXTURE_CREATE_HEIGHT_NUMBER, int64(state.h))
  discard SDL_SetPointerProperty(props,
    SDL_PROP_TEXTURE_CREATE_GPU_TEXTURE_POINTER,
    cast[nil pointer](srcGpuTex))
  let t = SDL_CreateTextureWithProperties(renderHandle(), props)
  SDL_DestroyProperties(props)
  if t != nil:
    let old = state.sdlTex
    if old != nil:
      SDL_DestroyTexture(old)
    state.sdlTex = t
  else:
    sdlLog(&("[kit.fx] GPU wrap failed (", $SDL_GetError(),
      "), falling back to readback"))
    state.gpuRenderer = false

proc rebuildSdlTexReadback(srcGpuTex: nil ptr SDL_GPUTexture) =
  var ready = true
  if state.sdlTex == nil:
    state.sdlTex = SDL_CreateTexture(renderHandle(),
      SDL_PIXELFORMAT_RGBA32, SDL_TEXTUREACCESS_STREAMING,
      cint(state.w), cint(state.h))
    if state.sdlTex == nil:
      sdlLog(&("[kit.fx] SDL_CreateTexture failed: ", $SDL_GetError()))
      ready = false
  if ready:
    let surf = SDL_CreateSurface(cint(state.w), cint(state.h),
      SDL_PIXELFORMAT_RGBA32)
    if surf != nil:
      # KIT uses these SDL results without checking for nil.
      var readOk = false
      let cmdbuf = SDL_AcquireGPUCommandBuffer(state.dev)
      if cmdbuf == nil:
        sdlLog(&("[kit.fx] SDL_AcquireGPUCommandBuffer failed: ",
          $SDL_GetError()))
      else:
        let cp = SDL_BeginGPUCopyPass(cmdbuf)
        if cp == nil:
          sdlLog(&("[kit.fx] SDL_BeginGPUCopyPass failed: ", $SDL_GetError()))
          discard SDL_SubmitGPUCommandBuffer(cmdbuf)
        else:
          var region = default(SDL_GPUTextureRegion)
          region.texture = srcGpuTex
          region.w = uint32(state.w)
          region.h = uint32(state.h)
          region.d = 1
          var dst = default(SDL_GPUTextureTransferInfo)
          dst.pixels_per_row = uint32(state.w)
          dst.rows_per_layer = uint32(state.h)
          var tbci = default(SDL_GPUTransferBufferCreateInfo)
          tbci.usage = SDL_GPU_TRANSFERBUFFERUSAGE_DOWNLOAD
          tbci.size = uint32(state.w * state.h * 4)
          let tb = SDL_CreateGPUTransferBuffer(state.dev, addr tbci)
          if tb == nil:
            sdlLog(&("[kit.fx] SDL_CreateGPUTransferBuffer failed: ",
              $SDL_GetError()))
            SDL_EndGPUCopyPass(cp)
            discard SDL_SubmitGPUCommandBuffer(cmdbuf)
          else:
            dst.transfer_buffer = tb
            SDL_DownloadFromGPUTexture(cp, addr region, addr dst)
            SDL_EndGPUCopyPass(cp)
            var fence = SDL_SubmitGPUCommandBufferAndAcquireFence(cmdbuf)
            if fence == nil:
              sdlLog(&("[kit.fx] SDL_SubmitGPUCommandBufferAndAcquireFence ",
                "failed: ", $SDL_GetError()))
              SDL_ReleaseGPUTransferBuffer(state.dev, tb)
            else:
              let waited = SDL_WaitForGPUFences(state.dev, true, addr fence, 1)
              SDL_ReleaseGPUFence(state.dev, fence)
              if not waited:
                sdlLog(&("[kit.fx] SDL_WaitForGPUFences failed: ",
                  $SDL_GetError()))
                SDL_ReleaseGPUTransferBuffer(state.dev, tb)
              else:
                let mapped = SDL_MapGPUTransferBuffer(state.dev, tb, false)
                if mapped == nil:
                  sdlLog(&("[kit.fx] SDL_MapGPUTransferBuffer failed: ",
                    $SDL_GetError()))
                else:
                  copyMem(cast[pointer](surf.pixels), mapped,
                    state.w * state.h * 4)
                  SDL_UnmapGPUTransferBuffer(state.dev, tb)
                  readOk = true
                SDL_ReleaseGPUTransferBuffer(state.dev, tb)
      if readOk:
        discard SDL_UpdateTexture(state.sdlTex, nil, surf.pixels, surf.pitch)
      SDL_DestroySurface(surf)

proc destroy() =
  for i in 0 ..< state.passCount:
    let p = state.passes[i].pipeline
    if p != nil:
      SDL_ReleaseGPUGraphicsPipeline(state.dev, p)
  let rt0 = state.rt[0]
  if rt0 != nil:
    SDL_ReleaseGPUTexture(state.dev, rt0)
  let rt1 = state.rt[1]
  if rt1 != nil:
    SDL_ReleaseGPUTexture(state.dev, rt1)
  let sampler = state.sampler
  if sampler != nil:
    SDL_ReleaseGPUSampler(state.dev, sampler)
  let sdl = state.sdlTex
  if sdl != nil:
    SDL_DestroyTexture(sdl)
  let dev = state.dev
  if dev != nil:
    SDL_DestroyGPUDevice(dev)
  state = default(FxState)

proc openFx*(): bool =
  # KIT resets FX without releasing an existing chain and keeps fxHandle on
  # a failed re-open.
  if state.dev != nil:
    destroy()
  handleValue = nil
  result = fxInit()
  if result:
    handleValue = state.dev
  else:
    destroy()

proc addPass*(fragSpv, vertSpv: Path): Pass =
  ## Adds a pass from a fragment and a vertex shader file; a missing vertex
  ## file falls back to the built-in full-screen vertex shader, as in KIT.
  if state.passCount >= MaxPasses:
    sdlLog("[kit.fx] too many passes")
    result = Pass(-1)
  else:
    let idx = state.passCount
    state.passes[idx] = default(FxPass)
    state.passes[idx].enabled = true
    let vert = shader(state.dev, vertSpv, SDL_GPU_SHADERSTAGE_VERTEX, 0,
      0)
    let frag = shader(state.dev, fragSpv, SDL_GPU_SHADERSTAGE_FRAGMENT, 1,
      1)
    if vert == nil or frag == nil:
      if vert != nil:
        SDL_ReleaseGPUShader(state.dev, vert)
      if frag != nil:
        SDL_ReleaseGPUShader(state.dev, frag)
      result = Pass(-1)
    else:
      var ctd = default(SDL_GPUColorTargetDescription)
      ctd.format = state.fmt
      var pci = default(SDL_GPUGraphicsPipelineCreateInfo)
      pci.vertex_shader = vert
      pci.fragment_shader = frag
      pci.primitive_type = SDL_GPU_PRIMITIVETYPE_TRIANGLELIST
      pci.target_info.color_target_descriptions = addr ctd
      pci.target_info.num_color_targets = 1
      pci.rasterizer_state.fill_mode = SDL_GPU_FILLMODE_FILL
      pci.multisample_state.sample_count = SDL_GPU_SAMPLECOUNT_1
      pci.depth_stencil_state.enable_depth_test = false
      pci.depth_stencil_state.enable_depth_write = false
      let pipeline = SDL_CreateGPUGraphicsPipeline(state.dev, addr pci)
      SDL_ReleaseGPUShader(state.dev, vert)
      SDL_ReleaseGPUShader(state.dev, frag)
      if pipeline == nil:
        sdlLog(&("[kit.fx] SDL_CreateGPUGraphicsPipeline failed (", $fragSpv,
          ") ", $SDL_GetError()))
        result = Pass(-1)
      else:
        state.passes[idx].pipeline = pipeline
        state.passCount = idx + 1
        inc state.enabledCount
        sdlLog(&("[kit.fx] pass[", idx, "] '", $fragSpv, "' added"))
        result = Pass(idx)


proc addPass*(fragSpv: Path): Pass =
  ## Adds a pass from a fragment shader file over the built-in full-screen
  ## vertex shader.
  result = addPass(fragSpv, path(""))

proc enabled*(p: Pass): bool =
  let idx = int(p)
  if idx < 0 or idx >= state.passCount:
    result = false
  else:
    result = state.passes[idx].enabled

proc `enabled=`*(p: Pass; on: bool) =
  let idx = int(p)
  if idx >= 0 and idx < state.passCount:
    let was = state.passes[idx].enabled
    # GAP: this store keeps a runtime bounds check, because the prover loses
    # `idx < state.passCount` (a range-typed sibling field) at a store into an
    # array element's field;
    # https://github.com/planetis-m/nimony-bugs-llms/issues/945.
    state.passes[idx].enabled = on
    if was and not on:
      dec state.enabledCount
    if not was and on:
      inc state.enabledCount

proc uniform*(p: Pass; slot = 0): Vec4 =
  let idx = int(p)
  if idx >= 0 and idx < state.passCount and slot >= 0 and slot < MaxUniforms:
    result = state.passes[idx].u[slot]
  else:
    result = default(Vec4)

proc setUniform*(p: Pass; v: Vec4; slot = 0) =
  let idx = int(p)
  if idx >= 0 and idx < state.passCount and slot >= 0 and slot < MaxUniforms:
    state.passes[idx].u[slot] = v
    # GAP: checked at run time, as in `enabled=`
    # (https://github.com/planetis-m/nimony-bugs-llms/issues/945).
    if slot >= state.passes[idx].ucount:
      state.passes[idx].ucount = slot + 1

proc beginFx*(): nil ptr SDL_GPUTexture =
  if state.enabledCount == 0:
    result = nil
  else:
    resizeIfNeeded()
    result = state.rt[0]

proc finishFx*() =
  if state.enabledCount != 0:
    var readRt = state.rt[0]
    var writeRt = state.rt[1]
    let cmdbuf = SDL_AcquireGPUCommandBuffer(state.dev)
    if cmdbuf == nil:
      sdlLog(&("[kit.fx] SDL_AcquireGPUCommandBuffer failed: ",
        $SDL_GetError()))
    else:
      # KIT does not check the acquired command buffer.
      let passCount = state.passCount
      for idx in 0 ..< passCount:
        if not state.passes[idx].enabled:
          continue
        var ct = default(SDL_GPUColorTargetInfo)
        ct.texture = writeRt
        ct.load_op = SDL_GPU_LOADOP_DONT_CARE
        ct.store_op = SDL_GPU_STOREOP_STORE
        ct.cycle = false
        let rp = SDL_BeginGPURenderPass(cmdbuf, addr ct, 1, nil)
        SDL_BindGPUGraphicsPipeline(rp, state.passes[idx].pipeline)
        var tsb = default(SDL_GPUTextureSamplerBinding)
        tsb.texture = readRt
        tsb.sampler = state.sampler
        SDL_BindGPUFragmentSamplers(rp, 0, addr tsb, 1)
        var ucount = state.passes[idx].ucount
        if ucount <= 0:
          ucount = 1
        SDL_PushGPUFragmentUniformData(cmdbuf, 0,
          cast[nil pointer](addr state.passes[idx].u[0].x),
          uint32(ucount * sizeof(Vec4)))
        SDL_DrawGPUPrimitives(rp, 3, 1, 0, 0)
        SDL_EndGPURenderPass(rp)
        swap(readRt, writeRt)
      discard SDL_SubmitGPUCommandBuffer(cmdbuf)
      let finalRt = readRt
      # KIT only switches to readback on the next frame when the GPU wrap
      # fails.
      if state.gpuRenderer:
        rebuildSdlTexGpuPath(finalRt)
        if not state.gpuRenderer:
          rebuildSdlTexReadback(finalRt)
      else:
        rebuildSdlTexReadback(finalRt)
      let sdl = state.sdlTex
      if sdl != nil:
        discard SDL_RenderTexture(renderHandle(), sdl, nil, nil)

proc closeFx*() =
  destroy()
  handleValue = nil

proc fxHandle*(): nil ptr SDL_GPUDevice =
  result = handleValue
