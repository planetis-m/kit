## Raw SDL3 GPU bindings used by `kit.fx`: GPU device, shaders, graphics
## and compute pipelines, samplers, textures, buffers, transfer buffers,
## command buffers, render, compute and copy passes, fences, and the renderer texture helpers the FX chain
## uses. C names are kept; declarations come from the installed SDL3 headers.

import kit/ffi/[sdl_core, sdl_system, sdl_video]

const SdlHeader = "<SDL3/SDL.h>"

type
  SDL_GPUDevice* {.importc: "SDL_GPUDevice", header: SdlHeader,
    incompleteStruct.} = object
  SDL_GPUCommandBuffer* {.importc: "SDL_GPUCommandBuffer", header: SdlHeader,
    incompleteStruct.} = object
  SDL_GPURenderPass* {.importc: "SDL_GPURenderPass", header: SdlHeader,
    incompleteStruct.} = object
  SDL_GPUCopyPass* {.importc: "SDL_GPUCopyPass", header: SdlHeader,
    incompleteStruct.} = object
  SDL_GPUFence* {.importc: "SDL_GPUFence", header: SdlHeader,
    incompleteStruct.} = object
  SDL_GPUTransferBuffer* {.importc: "SDL_GPUTransferBuffer", header: SdlHeader,
    incompleteStruct.} = object
  SDL_GPUTexture* {.importc: "SDL_GPUTexture", header: SdlHeader,
    incompleteStruct.} = object
  SDL_GPUSampler* {.importc: "SDL_GPUSampler", header: SdlHeader,
    incompleteStruct.} = object
  SDL_GPUShader* {.importc: "SDL_GPUShader", header: SdlHeader,
    incompleteStruct.} = object
  SDL_GPUGraphicsPipeline* {.importc: "SDL_GPUGraphicsPipeline",
    header: SdlHeader, incompleteStruct.} = object
  SDL_GPUBuffer* {.importc: "SDL_GPUBuffer", header: SdlHeader,
    incompleteStruct.} = object
  SDL_GPUComputePipeline* {.importc: "SDL_GPUComputePipeline",
    header: SdlHeader, incompleteStruct.} = object
  SDL_GPUComputePass* {.importc: "SDL_GPUComputePass", header: SdlHeader,
    incompleteStruct.} = object
  SDL_GPUFencePtr* = nil ptr SDL_GPUFence
  SDL_GPUBufferPtr* = nil ptr SDL_GPUBuffer
  SDL_GPUTexturePtr* = nil ptr SDL_GPUTexture

  SDL_GPUPrimitiveType* {.importc: "SDL_GPUPrimitiveType",
    header: SdlHeader.} = uint32
  SDL_GPULoadOp* {.importc: "SDL_GPULoadOp", header: SdlHeader.} = uint32
  SDL_GPUStoreOp* {.importc: "SDL_GPUStoreOp", header: SdlHeader.} = uint32
  SDL_GPUIndexElementSize* {.importc: "SDL_GPUIndexElementSize",
    header: SdlHeader.} = uint32
  SDL_GPUTextureFormat* {.importc: "SDL_GPUTextureFormat",
    header: SdlHeader.} = uint32
  SDL_GPUTextureUsageFlags* {.importc: "SDL_GPUTextureUsageFlags",
    header: SdlHeader.} = uint32
  SDL_GPUTextureType* {.importc: "SDL_GPUTextureType",
    header: SdlHeader.} = uint32
  SDL_GPUSampleCount* {.importc: "SDL_GPUSampleCount",
    header: SdlHeader.} = uint32
  SDL_GPUCubeMapFace* {.importc: "SDL_GPUCubeMapFace",
    header: SdlHeader.} = uint32
  SDL_GPUBufferUsageFlags* {.importc: "SDL_GPUBufferUsageFlags",
    header: SdlHeader.} = uint32
  SDL_GPUTransferBufferUsage* {.importc: "SDL_GPUTransferBufferUsage",
    header: SdlHeader.} = uint32
  SDL_GPUShaderStage* {.importc: "SDL_GPUShaderStage",
    header: SdlHeader.} = uint32
  SDL_GPUShaderFormat* {.importc: "SDL_GPUShaderFormat",
    header: SdlHeader.} = uint32
  SDL_GPUVertexElementFormat* {.importc: "SDL_GPUVertexElementFormat",
    header: SdlHeader.} = uint32
  SDL_GPUVertexInputRate* {.importc: "SDL_GPUVertexInputRate",
    header: SdlHeader.} = uint32
  SDL_GPUFillMode* {.importc: "SDL_GPUFillMode", header: SdlHeader.} = uint32
  SDL_GPUCullMode* {.importc: "SDL_GPUCullMode", header: SdlHeader.} = uint32
  SDL_GPUFrontFace* {.importc: "SDL_GPUFrontFace", header: SdlHeader.} = uint32
  SDL_GPUCompareOp* {.importc: "SDL_GPUCompareOp", header: SdlHeader.} = uint32
  SDL_GPUStencilOp* {.importc: "SDL_GPUStencilOp", header: SdlHeader.} = uint32
  SDL_GPUBlendOp* {.importc: "SDL_GPUBlendOp", header: SdlHeader.} = uint32
  SDL_GPUBlendFactor* {.importc: "SDL_GPUBlendFactor",
    header: SdlHeader.} = uint32
  SDL_GPUColorComponentFlags* {.importc: "SDL_GPUColorComponentFlags",
    header: SdlHeader.} = uint8
  SDL_GPUFilter* {.importc: "SDL_GPUFilter", header: SdlHeader.} = uint32
  SDL_GPUSamplerMipmapMode* {.importc: "SDL_GPUSamplerMipmapMode",
    header: SdlHeader.} = uint32
  SDL_GPUSamplerAddressMode* {.importc: "SDL_GPUSamplerAddressMode",
    header: SdlHeader.} = uint32
  SDL_GPUPresentMode* {.importc: "SDL_GPUPresentMode",
    header: SdlHeader.} = uint32
  SDL_GPUSwapchainComposition* {.importc: "SDL_GPUSwapchainComposition",
    header: SdlHeader.} = uint32

  SDL_GPUTextureTransferInfo* {.bycopy, importc: "SDL_GPUTextureTransferInfo",
    header: SdlHeader.} = object
    transfer_buffer*: nil ptr SDL_GPUTransferBuffer
    offset*: uint32
    pixels_per_row*: uint32
    rows_per_layer*: uint32

  SDL_GPUTextureRegion* {.bycopy, importc: "SDL_GPUTextureRegion",
    header: SdlHeader.} = object
    texture*: nil ptr SDL_GPUTexture
    mip_level*: uint32
    layer*: uint32
    x*, y*, z*: uint32
    w*, h*, d*: uint32

  SDL_GPUTextureLocation* {.bycopy, importc: "SDL_GPUTextureLocation",
    header: SdlHeader.} = object
    texture*: nil ptr SDL_GPUTexture
    mip_level*: uint32
    layer*: uint32
    x*, y*, z*: uint32

  SDL_GPUViewport* {.bycopy, importc: "SDL_GPUViewport",
    header: SdlHeader.} = object
    x*, y*, w*, h*: float32
    min_depth*, max_depth*: float32

  SDL_GPUSamplerCreateInfo* {.bycopy, importc: "SDL_GPUSamplerCreateInfo",
    header: SdlHeader.} = object
    min_filter*: SDL_GPUFilter
    mag_filter*: SDL_GPUFilter
    mipmap_mode*: SDL_GPUSamplerMipmapMode
    address_mode_u*: SDL_GPUSamplerAddressMode
    address_mode_v*: SDL_GPUSamplerAddressMode
    address_mode_w*: SDL_GPUSamplerAddressMode
    mip_lod_bias*: float32
    max_anisotropy*: float32
    compare_op*: SDL_GPUCompareOp
    min_lod*, max_lod*: float32
    enable_anisotropy*, enable_compare*: bool
    padding1*, padding2*: uint8
    props*: SDL_PropertiesID

  SDL_GPUVertexBufferDescription* {.bycopy,
      importc: "SDL_GPUVertexBufferDescription", header: SdlHeader.} = object
    slot*: uint32
    pitch*: uint32
    input_rate*: SDL_GPUVertexInputRate
    instance_step_rate*: uint32

  SDL_GPUVertexAttribute* {.bycopy, importc: "SDL_GPUVertexAttribute",
    header: SdlHeader.} = object
    location*: uint32
    buffer_slot*: uint32
    format*: SDL_GPUVertexElementFormat
    offset*: uint32

  SDL_GPUVertexInputState* {.bycopy, importc: "SDL_GPUVertexInputState",
    header: SdlHeader.} = object
    vertex_buffer_descriptions*: nil ptr SDL_GPUVertexBufferDescription
    num_vertex_buffers*: uint32
    vertex_attributes*: nil ptr SDL_GPUVertexAttribute
    num_vertex_attributes*: uint32

  SDL_GPUStencilOpState* {.bycopy, importc: "SDL_GPUStencilOpState",
    header: SdlHeader.} = object
    fail_op*: SDL_GPUStencilOp
    pass_op*: SDL_GPUStencilOp
    depth_fail_op*: SDL_GPUStencilOp
    compare_op*: SDL_GPUCompareOp

  SDL_GPUColorTargetBlendState* {.bycopy,
      importc: "SDL_GPUColorTargetBlendState", header: SdlHeader.} = object
    src_color_blendfactor*: SDL_GPUBlendFactor
    dst_color_blendfactor*: SDL_GPUBlendFactor
    color_blend_op*: SDL_GPUBlendOp
    src_alpha_blendfactor*: SDL_GPUBlendFactor
    dst_alpha_blendfactor*: SDL_GPUBlendFactor
    alpha_blend_op*: SDL_GPUBlendOp
    color_write_mask*: SDL_GPUColorComponentFlags
    enable_blend*: bool
    enable_color_write_mask*: bool
    padding1*, padding2*: uint8

  SDL_GPUShaderCreateInfo* {.bycopy, importc: "SDL_GPUShaderCreateInfo",
    header: SdlHeader.} = object
    code_size*: csize_t
    code*: nil ptr uint8
    entrypoint*: nil cstring
    format*: SDL_GPUShaderFormat
    stage*: SDL_GPUShaderStage
    num_samplers*: uint32
    num_storage_textures*: uint32
    num_storage_buffers*: uint32
    num_uniform_buffers*: uint32
    props*: SDL_PropertiesID

  SDL_GPUTextureCreateInfo* {.bycopy, importc: "SDL_GPUTextureCreateInfo",
    header: SdlHeader.} = object
    `type`*: SDL_GPUTextureType
    format*: SDL_GPUTextureFormat
    usage*: SDL_GPUTextureUsageFlags
    width*: uint32
    height*: uint32
    layer_count_or_depth*: uint32
    num_levels*: uint32
    sample_count*: SDL_GPUSampleCount
    props*: SDL_PropertiesID

  SDL_GPUTransferBufferCreateInfo* {.bycopy,
      importc: "SDL_GPUTransferBufferCreateInfo", header: SdlHeader.} = object
    usage*: SDL_GPUTransferBufferUsage
    size*: uint32
    props*: SDL_PropertiesID

  SDL_GPURasterizerState* {.bycopy, importc: "SDL_GPURasterizerState",
    header: SdlHeader.} = object
    fill_mode*: SDL_GPUFillMode
    cull_mode*: SDL_GPUCullMode
    front_face*: SDL_GPUFrontFace
    depth_bias_constant_factor*: float32
    depth_bias_clamp*: float32
    depth_bias_slope_factor*: float32
    enable_depth_bias*: bool
    enable_depth_clip*: bool
    padding1*, padding2*: uint8

  SDL_GPUMultisampleState* {.bycopy, importc: "SDL_GPUMultisampleState",
    header: SdlHeader.} = object
    sample_count*: SDL_GPUSampleCount
    sample_mask*: uint32
    enable_mask*: bool
    enable_alpha_to_coverage*: bool
    padding2*, padding3*: uint8

  SDL_GPUDepthStencilState* {.bycopy, importc: "SDL_GPUDepthStencilState",
    header: SdlHeader.} = object
    compare_op*: SDL_GPUCompareOp
    back_stencil_state*: SDL_GPUStencilOpState
    front_stencil_state*: SDL_GPUStencilOpState
    compare_mask*: uint8
    write_mask*: uint8
    enable_depth_test*: bool
    enable_depth_write*: bool
    enable_stencil_test*: bool
    padding1*, padding2*, padding3*: uint8

  SDL_GPUColorTargetDescription* {.bycopy,
      importc: "SDL_GPUColorTargetDescription", header: SdlHeader.} = object
    format*: SDL_GPUTextureFormat
    blend_state*: SDL_GPUColorTargetBlendState

  SDL_GPUGraphicsPipelineTargetInfo* {.bycopy,
      importc: "SDL_GPUGraphicsPipelineTargetInfo", header: SdlHeader.} = object
    color_target_descriptions*: nil ptr SDL_GPUColorTargetDescription
    num_color_targets*: uint32
    depth_stencil_format*: SDL_GPUTextureFormat
    has_depth_stencil_target*: bool
    padding1*, padding2*, padding3*: uint8

  SDL_GPUGraphicsPipelineCreateInfo* {.bycopy,
      importc: "SDL_GPUGraphicsPipelineCreateInfo", header: SdlHeader.} = object
    vertex_shader*: nil ptr SDL_GPUShader
    fragment_shader*: nil ptr SDL_GPUShader
    vertex_input_state*: SDL_GPUVertexInputState
    primitive_type*: SDL_GPUPrimitiveType
    rasterizer_state*: SDL_GPURasterizerState
    multisample_state*: SDL_GPUMultisampleState
    depth_stencil_state*: SDL_GPUDepthStencilState
    target_info*: SDL_GPUGraphicsPipelineTargetInfo
    props*: SDL_PropertiesID

  SDL_GPUColorTargetInfo* {.bycopy, importc: "SDL_GPUColorTargetInfo",
    header: SdlHeader.} = object
    texture*: nil ptr SDL_GPUTexture
    mip_level*: uint32
    layer_or_depth_plane*: uint32
    clear_color*: SDL_FColor
    load_op*: SDL_GPULoadOp
    store_op*: SDL_GPUStoreOp
    resolve_texture*: nil ptr SDL_GPUTexture
    resolve_mip_level*: uint32
    resolve_layer*: uint32
    cycle*: bool
    cycle_resolve_texture*: bool
    padding1*, padding2*: uint8

  SDL_GPUDepthStencilTargetInfo* {.bycopy,
      importc: "SDL_GPUDepthStencilTargetInfo", header: SdlHeader.} = object
    texture*: nil ptr SDL_GPUTexture
    clear_depth*: float32
    load_op*: SDL_GPULoadOp
    store_op*: SDL_GPUStoreOp
    stencil_load_op*: SDL_GPULoadOp
    stencil_store_op*: SDL_GPUStoreOp
    cycle*: bool
    clear_stencil*: uint8
    mip_level*: uint8
    layer*: uint8

  SDL_GPUTextureSamplerBinding* {.bycopy,
      importc: "SDL_GPUTextureSamplerBinding", header: SdlHeader.} = object
    texture*: nil ptr SDL_GPUTexture
    sampler*: nil ptr SDL_GPUSampler

  SDL_GPUBufferCreateInfo* {.bycopy, importc: "SDL_GPUBufferCreateInfo",
    header: SdlHeader.} = object
    usage*: SDL_GPUBufferUsageFlags
    size*: uint32
    props*: SDL_PropertiesID

  SDL_GPUTransferBufferLocation* {.bycopy,
      importc: "SDL_GPUTransferBufferLocation", header: SdlHeader.} = object
    transfer_buffer*: nil ptr SDL_GPUTransferBuffer
    offset*: uint32

  SDL_GPUBufferRegion* {.bycopy, importc: "SDL_GPUBufferRegion",
    header: SdlHeader.} = object
    buffer*: nil ptr SDL_GPUBuffer
    offset*: uint32
    size*: uint32

  SDL_GPUBufferBinding* {.bycopy, importc: "SDL_GPUBufferBinding",
    header: SdlHeader.} = object
    buffer*: nil ptr SDL_GPUBuffer
    offset*: uint32

  SDL_GPUComputePipelineCreateInfo* {.bycopy,
      importc: "SDL_GPUComputePipelineCreateInfo", header: SdlHeader.} = object
    code_size*: csize_t
    code*: nil ptr uint8
    entrypoint*: nil cstring
    format*: SDL_GPUShaderFormat
    num_samplers*: uint32
    num_readonly_storage_textures*: uint32
    num_readonly_storage_buffers*: uint32
    num_readwrite_storage_textures*: uint32
    num_readwrite_storage_buffers*: uint32
    num_uniform_buffers*: uint32
    threadcount_x*, threadcount_y*, threadcount_z*: uint32
    props*: SDL_PropertiesID

  SDL_GPUStorageTextureReadWriteBinding* {.bycopy,
      importc: "SDL_GPUStorageTextureReadWriteBinding",
      header: SdlHeader.} = object
    texture*: nil ptr SDL_GPUTexture
    mip_level*: uint32
    layer*: uint32
    cycle*: bool
    padding1*, padding2*, padding3*: uint8

  SDL_GPUStorageBufferReadWriteBinding* {.bycopy,
      importc: "SDL_GPUStorageBufferReadWriteBinding",
      header: SdlHeader.} = object
    buffer*: nil ptr SDL_GPUBuffer
    cycle*: bool
    padding1*, padding2*, padding3*: uint8

# Enums
const
  SDL_GPU_PRIMITIVETYPE_TRIANGLELIST* = 0'u32
  SDL_GPU_PRIMITIVETYPE_TRIANGLESTRIP* = 1'u32
  SDL_GPU_PRIMITIVETYPE_LINELIST* = 2'u32
  SDL_GPU_PRIMITIVETYPE_LINESTRIP* = 3'u32
  SDL_GPU_PRIMITIVETYPE_POINTLIST* = 4'u32

const
  SDL_GPU_LOADOP_LOAD* = 0'u32
  SDL_GPU_LOADOP_CLEAR* = 1'u32
  SDL_GPU_LOADOP_DONT_CARE* = 2'u32

const
  SDL_GPU_STOREOP_STORE* = 0'u32
  SDL_GPU_STOREOP_DONT_CARE* = 1'u32
  SDL_GPU_STOREOP_RESOLVE* = 2'u32
  SDL_GPU_STOREOP_RESOLVE_AND_STORE* = 3'u32

const
  SDL_GPU_INDEXELEMENTSIZE_16BIT* = 0'u32
  SDL_GPU_INDEXELEMENTSIZE_32BIT* = 1'u32

const
  SDL_GPU_TEXTUREFORMAT_INVALID* = 0'u32
  SDL_GPU_TEXTUREFORMAT_A8_UNORM* = 1'u32
  SDL_GPU_TEXTUREFORMAT_R8_UNORM* = 2'u32
  SDL_GPU_TEXTUREFORMAT_R8G8_UNORM* = 3'u32
  SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM* = 4'u32
  SDL_GPU_TEXTUREFORMAT_R16_UNORM* = 5'u32
  SDL_GPU_TEXTUREFORMAT_R16G16_UNORM* = 6'u32
  SDL_GPU_TEXTUREFORMAT_R16G16B16A16_UNORM* = 7'u32
  SDL_GPU_TEXTUREFORMAT_R10G10B10A2_UNORM* = 8'u32
  SDL_GPU_TEXTUREFORMAT_B5G6R5_UNORM* = 9'u32
  SDL_GPU_TEXTUREFORMAT_B5G5R5A1_UNORM* = 10'u32
  SDL_GPU_TEXTUREFORMAT_B4G4R4A4_UNORM* = 11'u32
  SDL_GPU_TEXTUREFORMAT_B8G8R8A8_UNORM* = 12'u32
  SDL_GPU_TEXTUREFORMAT_BC1_RGBA_UNORM* = 13'u32
  SDL_GPU_TEXTUREFORMAT_BC2_RGBA_UNORM* = 14'u32
  SDL_GPU_TEXTUREFORMAT_BC3_RGBA_UNORM* = 15'u32
  SDL_GPU_TEXTUREFORMAT_BC4_R_UNORM* = 16'u32
  SDL_GPU_TEXTUREFORMAT_BC5_RG_UNORM* = 17'u32
  SDL_GPU_TEXTUREFORMAT_BC7_RGBA_UNORM* = 18'u32
  SDL_GPU_TEXTUREFORMAT_BC6H_RGB_FLOAT* = 19'u32
  SDL_GPU_TEXTUREFORMAT_BC6H_RGB_UFLOAT* = 20'u32
  SDL_GPU_TEXTUREFORMAT_R8_SNORM* = 21'u32
  SDL_GPU_TEXTUREFORMAT_R8G8_SNORM* = 22'u32
  SDL_GPU_TEXTUREFORMAT_R8G8B8A8_SNORM* = 23'u32
  SDL_GPU_TEXTUREFORMAT_R16_SNORM* = 24'u32
  SDL_GPU_TEXTUREFORMAT_R16G16_SNORM* = 25'u32
  SDL_GPU_TEXTUREFORMAT_R16G16B16A16_SNORM* = 26'u32
  SDL_GPU_TEXTUREFORMAT_R16_FLOAT* = 27'u32
  SDL_GPU_TEXTUREFORMAT_R16G16_FLOAT* = 28'u32
  SDL_GPU_TEXTUREFORMAT_R16G16B16A16_FLOAT* = 29'u32
  SDL_GPU_TEXTUREFORMAT_R32_FLOAT* = 30'u32
  SDL_GPU_TEXTUREFORMAT_R32G32_FLOAT* = 31'u32
  SDL_GPU_TEXTUREFORMAT_R32G32B32A32_FLOAT* = 32'u32
  SDL_GPU_TEXTUREFORMAT_R11G11B10_UFLOAT* = 33'u32
  SDL_GPU_TEXTUREFORMAT_R8_UINT* = 34'u32
  SDL_GPU_TEXTUREFORMAT_R8G8_UINT* = 35'u32
  SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UINT* = 36'u32
  SDL_GPU_TEXTUREFORMAT_R16_UINT* = 37'u32
  SDL_GPU_TEXTUREFORMAT_R16G16_UINT* = 38'u32
  SDL_GPU_TEXTUREFORMAT_R16G16B16A16_UINT* = 39'u32
  SDL_GPU_TEXTUREFORMAT_R32_UINT* = 40'u32
  SDL_GPU_TEXTUREFORMAT_R32G32_UINT* = 41'u32
  SDL_GPU_TEXTUREFORMAT_R32G32B32A32_UINT* = 42'u32
  SDL_GPU_TEXTUREFORMAT_R8_INT* = 43'u32
  SDL_GPU_TEXTUREFORMAT_R8G8_INT* = 44'u32
  SDL_GPU_TEXTUREFORMAT_R8G8B8A8_INT* = 45'u32
  SDL_GPU_TEXTUREFORMAT_R16_INT* = 46'u32
  SDL_GPU_TEXTUREFORMAT_R16G16_INT* = 47'u32
  SDL_GPU_TEXTUREFORMAT_R16G16B16A16_INT* = 48'u32
  SDL_GPU_TEXTUREFORMAT_R32_INT* = 49'u32
  SDL_GPU_TEXTUREFORMAT_R32G32_INT* = 50'u32
  SDL_GPU_TEXTUREFORMAT_R32G32B32A32_INT* = 51'u32
  SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM_SRGB* = 52'u32
  SDL_GPU_TEXTUREFORMAT_B8G8R8A8_UNORM_SRGB* = 53'u32
  SDL_GPU_TEXTUREFORMAT_BC1_RGBA_UNORM_SRGB* = 54'u32
  SDL_GPU_TEXTUREFORMAT_BC2_RGBA_UNORM_SRGB* = 55'u32
  SDL_GPU_TEXTUREFORMAT_BC3_RGBA_UNORM_SRGB* = 56'u32
  SDL_GPU_TEXTUREFORMAT_BC7_RGBA_UNORM_SRGB* = 57'u32
  SDL_GPU_TEXTUREFORMAT_D16_UNORM* = 58'u32
  SDL_GPU_TEXTUREFORMAT_D24_UNORM* = 59'u32
  SDL_GPU_TEXTUREFORMAT_D32_FLOAT* = 60'u32
  SDL_GPU_TEXTUREFORMAT_D24_UNORM_S8_UINT* = 61'u32
  SDL_GPU_TEXTUREFORMAT_D32_FLOAT_S8_UINT* = 62'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_4x4_UNORM* = 63'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_5x4_UNORM* = 64'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_5x5_UNORM* = 65'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_6x5_UNORM* = 66'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_6x6_UNORM* = 67'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_8x5_UNORM* = 68'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_8x6_UNORM* = 69'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_8x8_UNORM* = 70'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x5_UNORM* = 71'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x6_UNORM* = 72'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x8_UNORM* = 73'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x10_UNORM* = 74'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_12x10_UNORM* = 75'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_12x12_UNORM* = 76'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_4x4_UNORM_SRGB* = 77'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_5x4_UNORM_SRGB* = 78'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_5x5_UNORM_SRGB* = 79'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_6x5_UNORM_SRGB* = 80'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_6x6_UNORM_SRGB* = 81'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_8x5_UNORM_SRGB* = 82'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_8x6_UNORM_SRGB* = 83'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_8x8_UNORM_SRGB* = 84'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x5_UNORM_SRGB* = 85'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x6_UNORM_SRGB* = 86'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x8_UNORM_SRGB* = 87'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x10_UNORM_SRGB* = 88'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_12x10_UNORM_SRGB* = 89'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_12x12_UNORM_SRGB* = 90'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_4x4_FLOAT* = 91'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_5x4_FLOAT* = 92'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_5x5_FLOAT* = 93'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_6x5_FLOAT* = 94'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_6x6_FLOAT* = 95'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_8x5_FLOAT* = 96'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_8x6_FLOAT* = 97'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_8x8_FLOAT* = 98'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x5_FLOAT* = 99'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x6_FLOAT* = 100'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x8_FLOAT* = 101'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_10x10_FLOAT* = 102'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_12x10_FLOAT* = 103'u32
  SDL_GPU_TEXTUREFORMAT_ASTC_12x12_FLOAT* = 104'u32

const
  SDL_GPU_TEXTURETYPE_2D* = 0'u32
  SDL_GPU_TEXTURETYPE_2D_ARRAY* = 1'u32
  SDL_GPU_TEXTURETYPE_3D* = 2'u32
  SDL_GPU_TEXTURETYPE_CUBE* = 3'u32
  SDL_GPU_TEXTURETYPE_CUBE_ARRAY* = 4'u32

const
  SDL_GPU_SAMPLECOUNT_1* = 0'u32
  SDL_GPU_SAMPLECOUNT_2* = 1'u32
  SDL_GPU_SAMPLECOUNT_4* = 2'u32
  SDL_GPU_SAMPLECOUNT_8* = 3'u32

const
  SDL_GPU_CUBEMAPFACE_POSITIVEX* = 0'u32
  SDL_GPU_CUBEMAPFACE_NEGATIVEX* = 1'u32
  SDL_GPU_CUBEMAPFACE_POSITIVEY* = 2'u32
  SDL_GPU_CUBEMAPFACE_NEGATIVEY* = 3'u32
  SDL_GPU_CUBEMAPFACE_POSITIVEZ* = 4'u32
  SDL_GPU_CUBEMAPFACE_NEGATIVEZ* = 5'u32

const
  SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD* = 0'u32
  SDL_GPU_TRANSFERBUFFERUSAGE_DOWNLOAD* = 1'u32

const
  SDL_GPU_SHADERSTAGE_VERTEX* = 0'u32
  SDL_GPU_SHADERSTAGE_FRAGMENT* = 1'u32

const
  SDL_GPU_VERTEXELEMENTFORMAT_INVALID* = 0'u32
  SDL_GPU_VERTEXELEMENTFORMAT_INT* = 1'u32
  SDL_GPU_VERTEXELEMENTFORMAT_INT2* = 2'u32
  SDL_GPU_VERTEXELEMENTFORMAT_INT3* = 3'u32
  SDL_GPU_VERTEXELEMENTFORMAT_INT4* = 4'u32
  SDL_GPU_VERTEXELEMENTFORMAT_UINT* = 5'u32
  SDL_GPU_VERTEXELEMENTFORMAT_UINT2* = 6'u32
  SDL_GPU_VERTEXELEMENTFORMAT_UINT3* = 7'u32
  SDL_GPU_VERTEXELEMENTFORMAT_UINT4* = 8'u32
  SDL_GPU_VERTEXELEMENTFORMAT_FLOAT* = 9'u32
  SDL_GPU_VERTEXELEMENTFORMAT_FLOAT2* = 10'u32
  SDL_GPU_VERTEXELEMENTFORMAT_FLOAT3* = 11'u32
  SDL_GPU_VERTEXELEMENTFORMAT_FLOAT4* = 12'u32
  SDL_GPU_VERTEXELEMENTFORMAT_BYTE2* = 13'u32
  SDL_GPU_VERTEXELEMENTFORMAT_BYTE4* = 14'u32
  SDL_GPU_VERTEXELEMENTFORMAT_UBYTE2* = 15'u32
  SDL_GPU_VERTEXELEMENTFORMAT_UBYTE4* = 16'u32
  SDL_GPU_VERTEXELEMENTFORMAT_BYTE2_NORM* = 17'u32
  SDL_GPU_VERTEXELEMENTFORMAT_BYTE4_NORM* = 18'u32
  SDL_GPU_VERTEXELEMENTFORMAT_UBYTE2_NORM* = 19'u32
  SDL_GPU_VERTEXELEMENTFORMAT_UBYTE4_NORM* = 20'u32
  SDL_GPU_VERTEXELEMENTFORMAT_SHORT2* = 21'u32
  SDL_GPU_VERTEXELEMENTFORMAT_SHORT4* = 22'u32
  SDL_GPU_VERTEXELEMENTFORMAT_USHORT2* = 23'u32
  SDL_GPU_VERTEXELEMENTFORMAT_USHORT4* = 24'u32
  SDL_GPU_VERTEXELEMENTFORMAT_SHORT2_NORM* = 25'u32
  SDL_GPU_VERTEXELEMENTFORMAT_SHORT4_NORM* = 26'u32
  SDL_GPU_VERTEXELEMENTFORMAT_USHORT2_NORM* = 27'u32
  SDL_GPU_VERTEXELEMENTFORMAT_USHORT4_NORM* = 28'u32
  SDL_GPU_VERTEXELEMENTFORMAT_HALF2* = 29'u32
  SDL_GPU_VERTEXELEMENTFORMAT_HALF4* = 30'u32

const
  SDL_GPU_VERTEXINPUTRATE_VERTEX* = 0'u32
  SDL_GPU_VERTEXINPUTRATE_INSTANCE* = 1'u32

const
  SDL_GPU_FILLMODE_FILL* = 0'u32
  SDL_GPU_FILLMODE_LINE* = 1'u32

const
  SDL_GPU_CULLMODE_NONE* = 0'u32
  SDL_GPU_CULLMODE_FRONT* = 1'u32
  SDL_GPU_CULLMODE_BACK* = 2'u32

const
  SDL_GPU_FRONTFACE_COUNTER_CLOCKWISE* = 0'u32
  SDL_GPU_FRONTFACE_CLOCKWISE* = 1'u32

const
  SDL_GPU_COMPAREOP_INVALID* = 0'u32
  SDL_GPU_COMPAREOP_NEVER* = 1'u32
  SDL_GPU_COMPAREOP_LESS* = 2'u32
  SDL_GPU_COMPAREOP_EQUAL* = 3'u32
  SDL_GPU_COMPAREOP_LESS_OR_EQUAL* = 4'u32
  SDL_GPU_COMPAREOP_GREATER* = 5'u32
  SDL_GPU_COMPAREOP_NOT_EQUAL* = 6'u32
  SDL_GPU_COMPAREOP_GREATER_OR_EQUAL* = 7'u32
  SDL_GPU_COMPAREOP_ALWAYS* = 8'u32

const
  SDL_GPU_STENCILOP_INVALID* = 0'u32
  SDL_GPU_STENCILOP_KEEP* = 1'u32
  SDL_GPU_STENCILOP_ZERO* = 2'u32
  SDL_GPU_STENCILOP_REPLACE* = 3'u32
  SDL_GPU_STENCILOP_INCREMENT_AND_CLAMP* = 4'u32
  SDL_GPU_STENCILOP_DECREMENT_AND_CLAMP* = 5'u32
  SDL_GPU_STENCILOP_INVERT* = 6'u32
  SDL_GPU_STENCILOP_INCREMENT_AND_WRAP* = 7'u32
  SDL_GPU_STENCILOP_DECREMENT_AND_WRAP* = 8'u32

const
  SDL_GPU_BLENDOP_INVALID* = 0'u32
  SDL_GPU_BLENDOP_ADD* = 1'u32
  SDL_GPU_BLENDOP_SUBTRACT* = 2'u32
  SDL_GPU_BLENDOP_REVERSE_SUBTRACT* = 3'u32
  SDL_GPU_BLENDOP_MIN* = 4'u32
  SDL_GPU_BLENDOP_MAX* = 5'u32

const
  SDL_GPU_BLENDFACTOR_INVALID* = 0'u32
  SDL_GPU_BLENDFACTOR_ZERO* = 1'u32
  SDL_GPU_BLENDFACTOR_ONE* = 2'u32
  SDL_GPU_BLENDFACTOR_SRC_COLOR* = 3'u32
  SDL_GPU_BLENDFACTOR_ONE_MINUS_SRC_COLOR* = 4'u32
  SDL_GPU_BLENDFACTOR_DST_COLOR* = 5'u32
  SDL_GPU_BLENDFACTOR_ONE_MINUS_DST_COLOR* = 6'u32
  SDL_GPU_BLENDFACTOR_SRC_ALPHA* = 7'u32
  SDL_GPU_BLENDFACTOR_ONE_MINUS_SRC_ALPHA* = 8'u32
  SDL_GPU_BLENDFACTOR_DST_ALPHA* = 9'u32
  SDL_GPU_BLENDFACTOR_ONE_MINUS_DST_ALPHA* = 10'u32
  SDL_GPU_BLENDFACTOR_CONSTANT_COLOR* = 11'u32
  SDL_GPU_BLENDFACTOR_ONE_MINUS_CONSTANT_COLOR* = 12'u32
  SDL_GPU_BLENDFACTOR_SRC_ALPHA_SATURATE* = 13'u32

const
  SDL_GPU_FILTER_NEAREST* = 0'u32
  SDL_GPU_FILTER_LINEAR* = 1'u32

const
  SDL_GPU_SAMPLERMIPMAPMODE_NEAREST* = 0'u32
  SDL_GPU_SAMPLERMIPMAPMODE_LINEAR* = 1'u32

const
  SDL_GPU_SAMPLERADDRESSMODE_REPEAT* = 0'u32
  SDL_GPU_SAMPLERADDRESSMODE_MIRRORED_REPEAT* = 1'u32
  SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE* = 2'u32

const
  SDL_GPU_PRESENTMODE_VSYNC* = 0'u32
  SDL_GPU_PRESENTMODE_IMMEDIATE* = 1'u32
  SDL_GPU_PRESENTMODE_MAILBOX* = 2'u32

const
  SDL_GPU_SWAPCHAINCOMPOSITION_SDR* = 0'u32
  SDL_GPU_SWAPCHAINCOMPOSITION_SDR_LINEAR* = 1'u32
  SDL_GPU_SWAPCHAINCOMPOSITION_HDR_EXTENDED_LINEAR* = 2'u32
  SDL_GPU_SWAPCHAINCOMPOSITION_HDR10_ST2084* = 3'u32

# flags
const SDL_GPU_SHADERFORMAT_INVALID* = 0'u32
const SDL_GPU_SHADERFORMAT_PRIVATE* = 0x00000001'u32
const SDL_GPU_SHADERFORMAT_SPIRV* = 0x00000002'u32
const SDL_GPU_SHADERFORMAT_DXBC* = 0x00000004'u32
const SDL_GPU_SHADERFORMAT_DXIL* = 0x00000008'u32
const SDL_GPU_SHADERFORMAT_MSL* = 0x00000010'u32
const SDL_GPU_SHADERFORMAT_METALLIB* = 0x00000020'u32
const SDL_GPU_TEXTUREUSAGE_SAMPLER* = 0x00000001'u32
const SDL_GPU_TEXTUREUSAGE_COLOR_TARGET* = 0x00000002'u32
const SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET* = 0x00000004'u32
const SDL_GPU_TEXTUREUSAGE_GRAPHICS_STORAGE_READ* = 0x00000008'u32
const SDL_GPU_TEXTUREUSAGE_COMPUTE_STORAGE_READ* = 0x00000010'u32
const SDL_GPU_TEXTUREUSAGE_COMPUTE_STORAGE_WRITE* = 0x00000020'u32
const SDL_GPU_TEXTUREUSAGE_COMPUTE_STORAGE_SIMULTANEOUS_READ_WRITE* = 0x00000040'u32

const SDL_GPU_BUFFERUSAGE_VERTEX* = 0x00000001'u32
const SDL_GPU_BUFFERUSAGE_INDEX* = 0x00000002'u32
const SDL_GPU_BUFFERUSAGE_GRAPHICS_STORAGE_READ* = 0x00000008'u32

const SDL_GPU_COLORCOMPONENT_R* = 0x00000001'u8
const SDL_GPU_COLORCOMPONENT_G* = 0x00000002'u8
const SDL_GPU_COLORCOMPONENT_B* = 0x00000004'u8
const SDL_GPU_COLORCOMPONENT_A* = 0x00000008'u8

# Renderer texture properties and updates used by the readback/wrap path
const
  SDL_PROP_TEXTURE_CREATE_FORMAT_NUMBER* = "SDL.texture.create.format"
  SDL_PROP_TEXTURE_CREATE_ACCESS_NUMBER* = "SDL.texture.create.access"
  SDL_PROP_TEXTURE_CREATE_WIDTH_NUMBER* = "SDL.texture.create.width"
  SDL_PROP_TEXTURE_CREATE_HEIGHT_NUMBER* = "SDL.texture.create.height"
  SDL_PROP_TEXTURE_CREATE_GPU_TEXTURE_POINTER* =
    "SDL.texture.create.gpu.texture"
  SDL_PROP_TEXTURE_GPU_TEXTURE_POINTER* = "SDL.texture.gpu.texture"

# Properties
proc SDL_CreateProperties*(): SDL_PropertiesID
  {.importc, header: SdlHeader, cdecl.}
proc SDL_DestroyProperties*(props: SDL_PropertiesID)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_SetNumberProperty*(props: SDL_PropertiesID; name: cstring;
    value: int64): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SetPointerProperty*(props: SDL_PropertiesID; name: cstring;
    value: nil pointer): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_GetPointerProperty*(props: SDL_PropertiesID; name: cstring;
    default_value: nil pointer): nil pointer
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetTextureProperties*(texture: nil ptr SDL_Texture): SDL_PropertiesID
  {.importc, header: SdlHeader, cdecl.}
proc SDL_CreateTextureWithProperties*(renderer: nil ptr SDL_Renderer;
    props: SDL_PropertiesID): nil ptr SDL_Texture
  {.importc, header: SdlHeader, cdecl.}
proc SDL_UpdateTexture*(texture: nil ptr SDL_Texture; rect: nil ptr SDL_Rect;
    pixels: nil pointer; pitch: cint): bool
  {.importc, header: SdlHeader, cdecl.}

# GPU device
proc SDL_GPUSupportsShaderFormats*(format_flags: SDL_GPUShaderFormat;
    name: nil cstring): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_CreateGPUDevice*(format_flags: SDL_GPUShaderFormat;
    debug_mode: bool; name: nil cstring): nil ptr SDL_GPUDevice
  {.importc, header: SdlHeader, cdecl.}
proc SDL_DestroyGPUDevice*(device: nil ptr SDL_GPUDevice)
  {.importc, header: SdlHeader, cdecl.}

proc SDL_WaitForGPUIdle*(device: nil ptr SDL_GPUDevice): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GPUTextureSupportsFormat*(device: nil ptr SDL_GPUDevice;
    format: SDL_GPUTextureFormat; `type`: SDL_GPUTextureType;
    usage: SDL_GPUTextureUsageFlags): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetGPURendererDevice*(renderer: nil ptr SDL_Renderer):
    nil ptr SDL_GPUDevice {.importc, header: SdlHeader, cdecl.}

# Shaders and pipelines
proc SDL_CreateGPUShader*(device: nil ptr SDL_GPUDevice;
    createinfo: ptr SDL_GPUShaderCreateInfo): nil ptr SDL_GPUShader
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ReleaseGPUShader*(device: nil ptr SDL_GPUDevice;
    shader: nil ptr SDL_GPUShader) {.importc, header: SdlHeader, cdecl.}
proc SDL_CreateGPUGraphicsPipeline*(device: nil ptr SDL_GPUDevice;
    createinfo: ptr SDL_GPUGraphicsPipelineCreateInfo):
    nil ptr SDL_GPUGraphicsPipeline {.importc, header: SdlHeader, cdecl.}
proc SDL_ReleaseGPUGraphicsPipeline*(device: nil ptr SDL_GPUDevice;
    graphics_pipeline: nil ptr SDL_GPUGraphicsPipeline)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_CreateGPUComputePipeline*(device: nil ptr SDL_GPUDevice;
    createinfo: ptr SDL_GPUComputePipelineCreateInfo):
    nil ptr SDL_GPUComputePipeline {.importc, header: SdlHeader, cdecl.}
proc SDL_ReleaseGPUComputePipeline*(device: nil ptr SDL_GPUDevice;
    compute_pipeline: nil ptr SDL_GPUComputePipeline)
  {.importc, header: SdlHeader, cdecl.}

# Samplers, textures, buffers and transfer buffers
proc SDL_CreateGPUSampler*(device: nil ptr SDL_GPUDevice;
    createinfo: ptr SDL_GPUSamplerCreateInfo): nil ptr SDL_GPUSampler
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ReleaseGPUSampler*(device: nil ptr SDL_GPUDevice;
    sampler: nil ptr SDL_GPUSampler) {.importc, header: SdlHeader, cdecl.}
proc SDL_CreateGPUTexture*(device: nil ptr SDL_GPUDevice;
    createinfo: ptr SDL_GPUTextureCreateInfo): nil ptr SDL_GPUTexture
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ReleaseGPUTexture*(device: nil ptr SDL_GPUDevice;
    texture: nil ptr SDL_GPUTexture) {.importc, header: SdlHeader, cdecl.}
proc SDL_CreateGPUBuffer*(device: nil ptr SDL_GPUDevice;
    createinfo: ptr SDL_GPUBufferCreateInfo): nil ptr SDL_GPUBuffer
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ReleaseGPUBuffer*(device: nil ptr SDL_GPUDevice;
    buffer: nil ptr SDL_GPUBuffer) {.importc, header: SdlHeader, cdecl.}
proc SDL_CreateGPUTransferBuffer*(device: nil ptr SDL_GPUDevice;
    createinfo: ptr SDL_GPUTransferBufferCreateInfo):
    nil ptr SDL_GPUTransferBuffer {.importc, header: SdlHeader, cdecl.}
proc SDL_ReleaseGPUTransferBuffer*(device: nil ptr SDL_GPUDevice;
    transfer_buffer: nil ptr SDL_GPUTransferBuffer)
  {.importc, header: SdlHeader, cdecl.}

# Command buffers
proc SDL_AcquireGPUCommandBuffer*(device: nil ptr SDL_GPUDevice):
    nil ptr SDL_GPUCommandBuffer {.importc, header: SdlHeader, cdecl.}
proc SDL_SubmitGPUCommandBuffer*(command_buffer: nil ptr SDL_GPUCommandBuffer):
    bool {.importc, header: SdlHeader, cdecl.}
proc SDL_SubmitGPUCommandBufferAndAcquireFence*(
    command_buffer: nil ptr SDL_GPUCommandBuffer): nil ptr SDL_GPUFence
  {.importc, header: SdlHeader, cdecl.}
proc SDL_CancelGPUCommandBuffer*(command_buffer: nil ptr SDL_GPUCommandBuffer):
    bool {.importc, header: SdlHeader, cdecl.}
proc SDL_PushGPUVertexUniformData*(
    command_buffer: nil ptr SDL_GPUCommandBuffer; slot_index: uint32;
    data: nil pointer; length: uint32)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_PushGPUComputeUniformData*(
    command_buffer: nil ptr SDL_GPUCommandBuffer; slot_index: uint32;
    data: nil pointer; length: uint32)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_PushGPUFragmentUniformData*(
    command_buffer: nil ptr SDL_GPUCommandBuffer; slot_index: uint32;
    data: nil pointer; length: uint32)
  {.importc, header: SdlHeader, cdecl.}

# Swapchain
proc SDL_ClaimWindowForGPUDevice*(device: nil ptr SDL_GPUDevice;
    window: nil ptr SDL_Window): bool {.importc, header: SdlHeader, cdecl.}
proc SDL_ReleaseWindowFromGPUDevice*(device: nil ptr SDL_GPUDevice;
    window: nil ptr SDL_Window) {.importc, header: SdlHeader, cdecl.}
proc SDL_SetGPUSwapchainParameters*(device: nil ptr SDL_GPUDevice;
    window: nil ptr SDL_Window; composition: SDL_GPUSwapchainComposition;
    present_mode: SDL_GPUPresentMode): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_GetGPUSwapchainTextureFormat*(device: nil ptr SDL_GPUDevice;
    window: nil ptr SDL_Window): SDL_GPUTextureFormat
  {.importc, header: SdlHeader, cdecl.}
proc SDL_WaitAndAcquireGPUSwapchainTexture*(
    command_buffer: nil ptr SDL_GPUCommandBuffer; window: nil ptr SDL_Window;
    texture: ptr SDL_GPUTexturePtr; width, height: ptr uint32): bool
  {.importc, header: SdlHeader, cdecl.}

# Render passes
proc SDL_BeginGPURenderPass*(command_buffer: nil ptr SDL_GPUCommandBuffer;
    color_target_infos: ptr SDL_GPUColorTargetInfo;
    num_color_targets: uint32;
    depth_stencil_target_info: nil ptr SDL_GPUDepthStencilTargetInfo):
    nil ptr SDL_GPURenderPass {.importc, header: SdlHeader, cdecl.}
proc SDL_BindGPUGraphicsPipeline*(render_pass: nil ptr SDL_GPURenderPass;
    graphics_pipeline: nil ptr SDL_GPUGraphicsPipeline)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_BindGPUFragmentSamplers*(render_pass: nil ptr SDL_GPURenderPass;
    first_slot: uint32;
    texture_sampler_bindings: ptr SDL_GPUTextureSamplerBinding;
    num_bindings: uint32) {.importc, header: SdlHeader, cdecl.}
proc SDL_SetGPUViewport*(render_pass: nil ptr SDL_GPURenderPass;
    viewport: ptr SDL_GPUViewport) {.importc, header: SdlHeader, cdecl.}
proc SDL_SetGPUScissor*(render_pass: nil ptr SDL_GPURenderPass;
    scissor: ptr SDL_Rect) {.importc, header: SdlHeader, cdecl.}
proc SDL_SetGPUStencilReference*(render_pass: nil ptr SDL_GPURenderPass;
    reference: uint8) {.importc, header: SdlHeader, cdecl.}
proc SDL_BindGPUVertexSamplers*(render_pass: nil ptr SDL_GPURenderPass;
    first_slot: uint32; bindings: ptr SDL_GPUTextureSamplerBinding;
    num_bindings: uint32) {.importc, header: SdlHeader, cdecl.}
proc SDL_BindGPUVertexStorageBuffers*(render_pass: nil ptr SDL_GPURenderPass;
    first_slot: uint32; storage_buffers: ptr SDL_GPUBufferPtr;
    num_bindings: uint32) {.importc, header: SdlHeader, cdecl.}
proc SDL_BindGPUFragmentStorageBuffers*(render_pass: nil ptr SDL_GPURenderPass;
    first_slot: uint32; storage_buffers: ptr SDL_GPUBufferPtr;
    num_bindings: uint32) {.importc, header: SdlHeader, cdecl.}
proc SDL_BindGPUVertexBuffers*(render_pass: nil ptr SDL_GPURenderPass;
    first_slot: uint32; bindings: ptr SDL_GPUBufferBinding;
    num_bindings: uint32) {.importc, header: SdlHeader, cdecl.}
proc SDL_BindGPUIndexBuffer*(render_pass: nil ptr SDL_GPURenderPass;
    binding: ptr SDL_GPUBufferBinding;
    index_element_size: SDL_GPUIndexElementSize)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_DrawGPUIndexedPrimitives*(render_pass: nil ptr SDL_GPURenderPass;
    num_indices, num_instances, first_index: uint32; vertex_offset: int32;
    first_instance: uint32) {.importc, header: SdlHeader, cdecl.}
proc SDL_DrawGPUPrimitives*(render_pass: nil ptr SDL_GPURenderPass;
    num_vertices, num_instances, first_vertex, first_instance: uint32)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_EndGPURenderPass*(render_pass: nil ptr SDL_GPURenderPass)
  {.importc, header: SdlHeader, cdecl.}

# Compute passes
proc SDL_BeginGPUComputePass*(command_buffer: nil ptr SDL_GPUCommandBuffer;
    storage_texture_bindings: nil ptr SDL_GPUStorageTextureReadWriteBinding;
    num_storage_texture_bindings: uint32;
    storage_buffer_bindings: nil ptr SDL_GPUStorageBufferReadWriteBinding;
    num_storage_buffer_bindings: uint32): nil ptr SDL_GPUComputePass
  {.importc, header: SdlHeader, cdecl.}
proc SDL_BindGPUComputePipeline*(compute_pass: nil ptr SDL_GPUComputePass;
    compute_pipeline: nil ptr SDL_GPUComputePipeline)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_BindGPUComputeSamplers*(compute_pass: nil ptr SDL_GPUComputePass;
    first_slot: uint32;
    texture_sampler_bindings: ptr SDL_GPUTextureSamplerBinding;
    num_bindings: uint32) {.importc, header: SdlHeader, cdecl.}
proc SDL_DispatchGPUCompute*(compute_pass: nil ptr SDL_GPUComputePass;
    groupcount_x, groupcount_y, groupcount_z: uint32)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_EndGPUComputePass*(compute_pass: nil ptr SDL_GPUComputePass)
  {.importc, header: SdlHeader, cdecl.}

# Copy passes and transfers
proc SDL_BeginGPUCopyPass*(command_buffer: nil ptr SDL_GPUCommandBuffer):
    nil ptr SDL_GPUCopyPass {.importc, header: SdlHeader, cdecl.}
proc SDL_UploadToGPUTexture*(copy_pass: nil ptr SDL_GPUCopyPass;
    source: ptr SDL_GPUTextureTransferInfo;
    destination: ptr SDL_GPUTextureRegion; cycle: bool)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_UploadToGPUBuffer*(copy_pass: nil ptr SDL_GPUCopyPass;
    source: ptr SDL_GPUTransferBufferLocation;
    destination: ptr SDL_GPUBufferRegion; cycle: bool)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_DownloadFromGPUTexture*(copy_pass: nil ptr SDL_GPUCopyPass;
    source: ptr SDL_GPUTextureRegion;
    destination: ptr SDL_GPUTextureTransferInfo)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_DownloadFromGPUBuffer*(copy_pass: nil ptr SDL_GPUCopyPass;
    source: ptr SDL_GPUBufferRegion;
    destination: ptr SDL_GPUTransferBufferLocation)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_CopyGPUTextureToTexture*(pass: nil ptr SDL_GPUCopyPass;
    source, destination: ptr SDL_GPUTextureLocation; w, h, d: uint32;
    cycle: bool) {.importc, header: SdlHeader, cdecl.}
proc SDL_EndGPUCopyPass*(copy_pass: nil ptr SDL_GPUCopyPass)
  {.importc, header: SdlHeader, cdecl.}
proc SDL_MapGPUTransferBuffer*(device: nil ptr SDL_GPUDevice;
    transfer_buffer: nil ptr SDL_GPUTransferBuffer;
    cycle: bool): nil pointer {.importc, header: SdlHeader, cdecl.}
proc SDL_UnmapGPUTransferBuffer*(device: nil ptr SDL_GPUDevice;
    transfer_buffer: nil ptr SDL_GPUTransferBuffer)
  {.importc, header: SdlHeader, cdecl.}

# Fences
proc SDL_WaitForGPUFences*(device: nil ptr SDL_GPUDevice; wait_all: bool;
    fences: ptr SDL_GPUFencePtr; num_fences: uint32): bool
  {.importc, header: SdlHeader, cdecl.}
proc SDL_ReleaseGPUFence*(device: nil ptr SDL_GPUDevice;
    fence: nil ptr SDL_GPUFence) {.importc, header: SdlHeader, cdecl.}
