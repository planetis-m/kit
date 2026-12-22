## Owning SDL GPU resources. Each handle releases itself when it goes out of
## scope or its owner is overwritten, and can't be copied. SDL keeps a released
## resource alive until the frames that use it are done.
##
## A failed SDL call raises `Failure`, with SDL's reason in `SDL_GetError()`.

import kit/sdl

type
  GpuDevice* = nil ptr SDL_GPUDevice

  Releasable* = concept
    proc release(device: GpuDevice; raw: nil ptr Self)

proc release*(device: GpuDevice; raw: nil ptr SDL_GPUTexture) =
  SDL_ReleaseGPUTexture(device, raw)
proc release*(device: GpuDevice; raw: nil ptr SDL_GPUSampler) =
  SDL_ReleaseGPUSampler(device, raw)
proc release*(device: GpuDevice; raw: nil ptr SDL_GPUBuffer) =
  SDL_ReleaseGPUBuffer(device, raw)
proc release*(device: GpuDevice; raw: nil ptr SDL_GPUGraphicsPipeline) =
  SDL_ReleaseGPUGraphicsPipeline(device, raw)
proc release*(device: GpuDevice; raw: nil ptr SDL_GPUComputePipeline) =
  SDL_ReleaseGPUComputePipeline(device, raw)
proc release*(device: GpuDevice; raw: nil ptr SDL_GPUTransferBuffer) =
  SDL_ReleaseGPUTransferBuffer(device, raw)
proc release*(device: GpuDevice; raw: nil ptr SDL_GPUShader) =
  SDL_ReleaseGPUShader(device, raw)

type
  Owned*[T: Releasable] = object
    device: GpuDevice
    raw: nil ptr T

  GpuTexture* = Owned[SDL_GPUTexture]
  GpuSampler* = Owned[SDL_GPUSampler]
  GpuBuffer* = Owned[SDL_GPUBuffer]
  GraphicsPipeline* = Owned[SDL_GPUGraphicsPipeline]
  ComputePipeline* = Owned[SDL_GPUComputePipeline]
  TransferBuffer = Owned[SDL_GPUTransferBuffer]
  Shader = Owned[SDL_GPUShader]

proc `=destroy`*[T: Releasable](x: Owned[T]) =
  if x.raw != nil:
    release(x.device, x.raw)
proc `=wasMoved`*[T: Releasable](x: var Owned[T]) =
  x.raw = nil
proc `=copy`*[T: Releasable](dest: var Owned[T]; src: Owned[T]) {.error.}

proc own[T: Releasable](device: GpuDevice; raw: nil ptr T): Owned[T]
    {.raises.} =
  ## Takes over what an `SDL_CreateGPU…` call returned.
  if raw == nil:
    raise Failure
  result = Owned[T](device: device, raw: raw)

func handle*[T: Releasable](x: Owned[T]): nil ptr T = x.raw
  ## The SDL object; nil when nothing is open.

func sampled*(t: GpuTexture; s: GpuSampler): SDL_GPUTextureSamplerBinding =
  result = SDL_GPUTextureSamplerBinding(texture: t.raw, sampler: s.raw)

# -----------------------------------------------------------------------------
# Creating

type
  TextureShape* = object
    kind*: SDL_GPUTextureType = SDL_GPU_TEXTURETYPE_2D
    format*: SDL_GPUTextureFormat
    usage*: SDL_GPUTextureUsageFlags = SDL_GPU_TEXTUREUSAGE_SAMPLER
    width*, height*: int
    layers*: int = 1
    mips*: int = 1

proc openTexture*(device: GpuDevice; shape: TextureShape): GpuTexture
    {.raises.} =
  var info = SDL_GPUTextureCreateInfo(`type`: shape.kind, format: shape.format,
    usage: shape.usage, width: uint32(shape.width),
    height: uint32(shape.height), layer_count_or_depth: uint32(shape.layers),
    num_levels: uint32(shape.mips), sample_count: SDL_GPU_SAMPLECOUNT_1)
  result = own(device, SDL_CreateGPUTexture(device, addr info))

proc openSampler*(device: GpuDevice; wrapU, wrapV: SDL_GPUSamplerAddressMode;
    mips = 1): GpuSampler {.raises.} =
  ## A linear sampler that also blends between `mips` levels.
  let mipmapMode =
    if mips > 1: SDL_GPU_SAMPLERMIPMAPMODE_LINEAR
    else: SDL_GPU_SAMPLERMIPMAPMODE_NEAREST
  var info = SDL_GPUSamplerCreateInfo(min_filter: SDL_GPU_FILTER_LINEAR,
    mag_filter: SDL_GPU_FILTER_LINEAR, mipmap_mode: mipmapMode,
    address_mode_u: wrapU, address_mode_v: wrapV,
    address_mode_w: SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE,
    max_lod: float32(mips - 1))
  result = own(device, SDL_CreateGPUSampler(device, addr info))

proc openShader(device: GpuDevice; spirv: string; stage: SDL_GPUShaderStage;
    samplers, uniforms: int): Shader {.raises.} =
  var info = SDL_GPUShaderCreateInfo(code_size: csize_t(spirv.len),
    code: cast[nil ptr uint8](readRawData(spirv)), entrypoint: "main".cstring,
    format: SDL_GPU_SHADERFORMAT_SPIRV, stage: stage,
    num_samplers: uint32(samplers), num_uniform_buffers: uint32(uniforms))
  result = own(device, SDL_CreateGPUShader(device, addr info))

type
  PipelineShape* = object
    ## A triangle-list pipeline with a colour target, a depth buffer and one
    ## vertex buffer made of `vec4` attributes.
    vertexSpirv*, fragmentSpirv*: string
    vertexUniforms*, fragmentUniforms*, fragmentSamplers*: int
    vertexAttributes*: int
    colorFormat*, depthFormat*: SDL_GPUTextureFormat
    cullBack*: bool
    blend*: bool  ## alpha-blend over the target and leave the depth alone

proc openPipeline*(device: GpuDevice; shape: PipelineShape): GraphicsPipeline
    {.raises.} =
  const Vec4Size = 16
  let vertex = openShader(device, shape.vertexSpirv, SDL_GPU_SHADERSTAGE_VERTEX,
    samplers = 0, uniforms = shape.vertexUniforms)
  let fragment = openShader(device, shape.fragmentSpirv,
    SDL_GPU_SHADERSTAGE_FRAGMENT, samplers = shape.fragmentSamplers,
    uniforms = shape.fragmentUniforms)
  var attributes: seq[SDL_GPUVertexAttribute] = @[]
  for i in 0..<shape.vertexAttributes:
    attributes.add SDL_GPUVertexAttribute(location: uint32(i),
      format: SDL_GPU_VERTEXELEMENTFORMAT_FLOAT4, offset: uint32(i * Vec4Size))
  var vertices = SDL_GPUVertexBufferDescription(
    pitch: uint32(shape.vertexAttributes * Vec4Size),
    input_rate: SDL_GPU_VERTEXINPUTRATE_VERTEX)
  var target = SDL_GPUColorTargetDescription(format: shape.colorFormat,
    blend_state: SDL_GPUColorTargetBlendState(enable_blend: shape.blend,
      src_color_blendfactor: SDL_GPU_BLENDFACTOR_SRC_ALPHA,
      dst_color_blendfactor: SDL_GPU_BLENDFACTOR_ONE_MINUS_SRC_ALPHA,
      color_blend_op: SDL_GPU_BLENDOP_ADD,
      src_alpha_blendfactor: SDL_GPU_BLENDFACTOR_ONE,
      dst_alpha_blendfactor: SDL_GPU_BLENDFACTOR_ONE_MINUS_SRC_ALPHA,
      alpha_blend_op: SDL_GPU_BLENDOP_ADD))
  let cullMode =
    if shape.cullBack: SDL_GPU_CULLMODE_BACK else: SDL_GPU_CULLMODE_NONE
  var info = SDL_GPUGraphicsPipelineCreateInfo(
    vertex_shader: vertex.raw,
    fragment_shader: fragment.raw,
    vertex_input_state: SDL_GPUVertexInputState(
      vertex_buffer_descriptions: addr vertices, num_vertex_buffers: 1,
      vertex_attributes: addr attributes[0],
      num_vertex_attributes: uint32(attributes.len)),
    primitive_type: SDL_GPU_PRIMITIVETYPE_TRIANGLELIST,
    rasterizer_state: SDL_GPURasterizerState(fill_mode: SDL_GPU_FILLMODE_FILL,
      cull_mode: cullMode, front_face: SDL_GPU_FRONTFACE_COUNTER_CLOCKWISE,
      enable_depth_clip: true),
    depth_stencil_state: SDL_GPUDepthStencilState(enable_depth_test: true,
      enable_depth_write: not shape.blend, compare_op: SDL_GPU_COMPAREOP_LESS),
    target_info: SDL_GPUGraphicsPipelineTargetInfo(
      color_target_descriptions: addr target, num_color_targets: 1,
      depth_stencil_format: shape.depthFormat, has_depth_stencil_target: true))
  result = own(device, SDL_CreateGPUGraphicsPipeline(device, addr info))

proc openCompute*(device: GpuDevice; spirv: string; samplers, uniforms: int;
    groupSize: int): ComputePipeline {.raises.} =
  ## A compute pipeline that writes one storage texture in square workgroups.
  var info = SDL_GPUComputePipelineCreateInfo(code_size: csize_t(spirv.len),
    code: cast[nil ptr uint8](readRawData(spirv)), entrypoint: "main".cstring,
    format: SDL_GPU_SHADERFORMAT_SPIRV, num_samplers: uint32(samplers),
    num_readwrite_storage_textures: 1, num_uniform_buffers: uint32(uniforms),
    threadcount_x: uint32(groupSize), threadcount_y: uint32(groupSize),
    threadcount_z: 1)
  result = own(device, SDL_CreateGPUComputePipeline(device, addr info))

# -----------------------------------------------------------------------------
# Commands and uploads

proc openCommands*(device: GpuDevice): nil ptr SDL_GPUCommandBuffer
    {.raises.} =
  result = SDL_AcquireGPUCommandBuffer(device)
  if result == nil:
    raise Failure

proc submit*(commands: nil ptr SDL_GPUCommandBuffer) {.raises.} =
  if not SDL_SubmitGPUCommandBuffer(commands):
    raise Failure

proc pushVertexUniform*[T](commands: nil ptr SDL_GPUCommandBuffer; slot: int;
    value: T) =
  var value = value
  SDL_PushGPUVertexUniformData(commands, uint32(slot), addr value,
    uint32(sizeof(T)))

proc pushFragmentUniform*[T](commands: nil ptr SDL_GPUCommandBuffer; slot: int;
    value: T) =
  var value = value
  SDL_PushGPUFragmentUniformData(commands, uint32(slot), addr value,
    uint32(sizeof(T)))

proc pushComputeUniform*[T](commands: nil ptr SDL_GPUCommandBuffer; slot: int;
    value: T) =
  var value = value
  SDL_PushGPUComputeUniformData(commands, uint32(slot), addr value,
    uint32(sizeof(T)))

proc stage(device: GpuDevice; data: nil pointer; size: int): TransferBuffer
    {.raises.} =
  ## A transfer buffer holding a copy of `data`.
  var info = SDL_GPUTransferBufferCreateInfo(
    usage: SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD, size: uint32(size))
  result = own(device, SDL_CreateGPUTransferBuffer(device, addr info))
  let mapped = SDL_MapGPUTransferBuffer(device, result.raw, false)
  if mapped == nil or data == nil:
    raise Failure
  copyMem(mapped, data, size)
  SDL_UnmapGPUTransferBuffer(device, result.raw)

proc uploadTexture*(device: GpuDevice; format: SDL_GPUTextureFormat;
    width, height, pixelSize: int; pixels: nil pointer): GpuTexture {.raises.} =
  result = openTexture(device,
    TextureShape(format: format, width: width, height: height))
  let staged = stage(device, pixels, width * height * pixelSize)
  let commands = openCommands(device)
  let pass = SDL_BeginGPUCopyPass(commands)
  var source = SDL_GPUTextureTransferInfo(transfer_buffer: staged.raw,
    pixels_per_row: uint32(width), rows_per_layer: uint32(height))
  var region = SDL_GPUTextureRegion(texture: result.raw, w: uint32(width),
    h: uint32(height), d: 1)
  SDL_UploadToGPUTexture(pass, addr source, addr region, false)
  SDL_EndGPUCopyPass(pass)
  submit(commands)

proc uploadBuffer*[T](device: GpuDevice; usage: SDL_GPUBufferUsageFlags;
    items: seq[T]): GpuBuffer {.raises.} =
  ## `items` must not be empty.
  let size = items.len * sizeof(T)
  var info = SDL_GPUBufferCreateInfo(usage: usage, size: uint32(size))
  result = own(device, SDL_CreateGPUBuffer(device, addr info))
  let staged = stage(device, addr items[0], size)
  let commands = openCommands(device)
  let pass = SDL_BeginGPUCopyPass(commands)
  var source = SDL_GPUTransferBufferLocation(transfer_buffer: staged.raw)
  var region = SDL_GPUBufferRegion(buffer: result.raw, size: uint32(size))
  SDL_UploadToGPUBuffer(pass, addr source, addr region, false)
  SDL_EndGPUCopyPass(pass)
  submit(commands)
