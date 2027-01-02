## Pipelines from compiled shaders, for the viewer. Whoever opens one closes it.
##
## A failed SDL call raises `Failure`, with SDL's reason in `SDL_GetError()`.

import kit/[gpu, sdl]

type
  GraphicsPipeline* = nil ptr SDL_GPUGraphicsPipeline
  ComputePipeline* = nil ptr SDL_GPUComputePipeline

proc close*(device: GpuDevice; pipeline: var GraphicsPipeline) =
  if pipeline != nil: SDL_ReleaseGPUGraphicsPipeline(device, pipeline)
  pipeline = nil

proc close*(device: GpuDevice; pipeline: var ComputePipeline) =
  if pipeline != nil: SDL_ReleaseGPUComputePipeline(device, pipeline)
  pipeline = nil

proc openShader(device: GpuDevice; spirv: string; stage: SDL_GPUShaderStage;
    samplers, uniforms, storageBuffers: int): nil ptr SDL_GPUShader {.raises.} =
  var info = SDL_GPUShaderCreateInfo(code_size: csize_t(spirv.len),
    code: cast[nil ptr uint8](readRawData(spirv)), entrypoint: "main".cstring,
    format: SDL_GPU_SHADERFORMAT_SPIRV, stage: stage,
    num_samplers: uint32(samplers), num_uniform_buffers: uint32(uniforms),
    num_storage_buffers: uint32(storageBuffers))
  result = SDL_CreateGPUShader(device, addr info)
  if result == nil: raise Failure

type
  PipelineShape* = object
    ## A triangle-list pipeline with a colour target, a depth buffer and one
    ## vertex buffer made of `vec4` attributes.
    vertexSpirv*, fragmentSpirv*: string
    vertexUniforms*, fragmentUniforms*, fragmentSamplers*: int
    vertexStorageBuffers*: int
    vertexAttributes*: int
    colorFormat*, depthFormat*: SDL_GPUTextureFormat
    cullBack*: bool
    blend*: bool  ## alpha-blend over the target and leave the depth alone

proc openPipeline*(device: GpuDevice; shape: PipelineShape): GraphicsPipeline
    {.raises.} =
  const Vec4Size = 16
  let vertex = openShader(device, shape.vertexSpirv, SDL_GPU_SHADERSTAGE_VERTEX,
    samplers = 0, uniforms = shape.vertexUniforms,
    storageBuffers = shape.vertexStorageBuffers)
  defer: SDL_ReleaseGPUShader(device, vertex)
  let fragment = openShader(device, shape.fragmentSpirv,
    SDL_GPU_SHADERSTAGE_FRAGMENT, samplers = shape.fragmentSamplers,
    uniforms = shape.fragmentUniforms, storageBuffers = 0)
  defer: SDL_ReleaseGPUShader(device, fragment)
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
    vertex_shader: vertex,
    fragment_shader: fragment,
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
  result = SDL_CreateGPUGraphicsPipeline(device, addr info)
  if result == nil: raise Failure

proc openCompute*(device: GpuDevice; spirv: string; samplers, uniforms: int;
    groupSize: int): ComputePipeline {.raises.} =
  ## A compute pipeline that writes one storage texture in square workgroups.
  var info = SDL_GPUComputePipelineCreateInfo(code_size: csize_t(spirv.len),
    code: cast[nil ptr uint8](readRawData(spirv)), entrypoint: "main".cstring,
    format: SDL_GPU_SHADERFORMAT_SPIRV, num_samplers: uint32(samplers),
    num_readwrite_storage_textures: 1, num_uniform_buffers: uint32(uniforms),
    threadcount_x: uint32(groupSize), threadcount_y: uint32(groupSize),
    threadcount_z: 1)
  result = SDL_CreateGPUComputePipeline(device, addr info)
  if result == nil: raise Failure
