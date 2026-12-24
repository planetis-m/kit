## SDL's GPU API with less to fill in: textures, samplers, uploads, command
## buffers and uniforms. For programs that draw with `kit/sdl`; `kit` doesn't
## export it.
##
## What an `open…` or `upload…` proc returns is SDL's own pointer. Give it back
## with `close`, before its device is destroyed. SDL keeps a closed resource
## alive until the frames that use it are done.

import kit/errors
import kit/ffi/[sdl_core, sdl_gpu]

type
  GpuDevice* = nil ptr SDL_GPUDevice
  GpuTexture* = nil ptr SDL_GPUTexture
  GpuSampler* = nil ptr SDL_GPUSampler
  GpuBuffer* = nil ptr SDL_GPUBuffer
  GpuCommands* = nil ptr SDL_GPUCommandBuffer

  TextureShape* = object
    kind*: SDL_GPUTextureType = SDL_GPU_TEXTURETYPE_2D
    format*: SDL_GPUTextureFormat
    usage*: SDL_GPUTextureUsageFlags = SDL_GPU_TEXTUREUSAGE_SAMPLER
    width*, height*: int
    layers*: int = 1
    mips*: int = 1
    samples*: SDL_GPUSampleCount = SDL_GPU_SAMPLECOUNT_1

proc failStep(step: string) {.raises, noreturn.} =
  fail(Failure, step & ": " & $SDL_GetError())

# -----------------------------------------------------------------------------
# Closing. What is nil already is left alone.

proc close*(device: GpuDevice; texture: var GpuTexture) =
  if texture != nil: SDL_ReleaseGPUTexture(device, texture)
  texture = nil

proc close*(device: GpuDevice; sampler: var GpuSampler) =
  if sampler != nil: SDL_ReleaseGPUSampler(device, sampler)
  sampler = nil

proc close*(device: GpuDevice; buffer: var GpuBuffer) =
  if buffer != nil: SDL_ReleaseGPUBuffer(device, buffer)
  buffer = nil

# -----------------------------------------------------------------------------
# Textures and samplers

proc openTexture*(device: GpuDevice; shape: TextureShape): GpuTexture
    {.raises.} =
  ## An empty texture. Raises `Failure`.
  var info = SDL_GPUTextureCreateInfo(`type`: shape.kind, format: shape.format,
    usage: shape.usage, width: uint32(shape.width),
    height: uint32(shape.height), layer_count_or_depth: uint32(shape.layers),
    num_levels: uint32(shape.mips), sample_count: shape.samples)
  result = SDL_CreateGPUTexture(device, addr info)
  if result == nil: failStep("openTexture")

proc openSampler*(device: GpuDevice; wrapU, wrapV: SDL_GPUSamplerAddressMode;
    mips = 1): GpuSampler {.raises.} =
  ## A linear sampler that also blends between `mips` levels. Raises `Failure`.
  let mipmapMode =
    if mips > 1: SDL_GPU_SAMPLERMIPMAPMODE_LINEAR
    else: SDL_GPU_SAMPLERMIPMAPMODE_NEAREST
  var info = SDL_GPUSamplerCreateInfo(min_filter: SDL_GPU_FILTER_LINEAR,
    mag_filter: SDL_GPU_FILTER_LINEAR, mipmap_mode: mipmapMode,
    address_mode_u: wrapU, address_mode_v: wrapV,
    address_mode_w: SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE,
    max_lod: float32(mips - 1))
  result = SDL_CreateGPUSampler(device, addr info)
  if result == nil: failStep("openSampler")

func sampled*(texture: GpuTexture; sampler: GpuSampler):
    SDL_GPUTextureSamplerBinding =
  result = SDL_GPUTextureSamplerBinding(texture: texture, sampler: sampler)

# -----------------------------------------------------------------------------
# Commands and uniforms

proc openCommands*(device: GpuDevice): GpuCommands {.raises.} =
  ## Commands to record; `submit` sends them off. Raises `Failure`.
  result = SDL_AcquireGPUCommandBuffer(device)
  if result == nil: failStep("openCommands")

proc submit*(commands: GpuCommands) {.raises.} =
  ## Raises `Failure`.
  if not SDL_SubmitGPUCommandBuffer(commands): failStep("submit")

proc pushVertexUniform*[T](commands: GpuCommands; slot: int; value: T) =
  var value = value
  SDL_PushGPUVertexUniformData(commands, uint32(slot), addr value,
    uint32(sizeof(T)))

proc pushFragmentUniform*[T](commands: GpuCommands; slot: int; value: T) =
  var value = value
  SDL_PushGPUFragmentUniformData(commands, uint32(slot), addr value,
    uint32(sizeof(T)))

proc pushComputeUniform*[T](commands: GpuCommands; slot: int; value: T) =
  var value = value
  SDL_PushGPUComputeUniformData(commands, uint32(slot), addr value,
    uint32(sizeof(T)))

# -----------------------------------------------------------------------------
# Uploads

proc stage(device: GpuDevice; data: nil pointer; size: int):
    nil ptr SDL_GPUTransferBuffer {.raises.} =
  ## A transfer buffer holding a copy of `data`.
  if data == nil: fail(ValueError, "upload: no data")
  var info = SDL_GPUTransferBufferCreateInfo(
    usage: SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD, size: uint32(size))
  result = SDL_CreateGPUTransferBuffer(device, addr info)
  if result == nil: failStep("upload")
  let mapped = SDL_MapGPUTransferBuffer(device, result, false)
  if mapped == nil:
    SDL_ReleaseGPUTransferBuffer(device, result)
    failStep("upload")
  copyMem(mapped, data, size)
  SDL_UnmapGPUTransferBuffer(device, result)

proc beginCopy(commands: GpuCommands): nil ptr SDL_GPUCopyPass {.raises.} =
  result = SDL_BeginGPUCopyPass(commands)
  if result == nil:
    discard SDL_CancelGPUCommandBuffer(commands)
    failStep("upload")

proc fill(device: GpuDevice; texture: GpuTexture; width, height, pixelSize: int;
    pixels: nil pointer) {.raises.} =
  let staged = stage(device, pixels, width * height * pixelSize)
  defer: SDL_ReleaseGPUTransferBuffer(device, staged)
  let commands = openCommands(device)
  let pass = beginCopy(commands)
  var source = SDL_GPUTextureTransferInfo(transfer_buffer: staged,
    pixels_per_row: uint32(width), rows_per_layer: uint32(height))
  var region = SDL_GPUTextureRegion(texture: texture, w: uint32(width),
    h: uint32(height), d: 1)
  SDL_UploadToGPUTexture(pass, addr source, addr region, false)
  SDL_EndGPUCopyPass(pass)
  submit(commands)

proc fill(device: GpuDevice; buffer: GpuBuffer; data: nil pointer; size: int)
    {.raises.} =
  let staged = stage(device, data, size)
  defer: SDL_ReleaseGPUTransferBuffer(device, staged)
  let commands = openCommands(device)
  let pass = beginCopy(commands)
  var source = SDL_GPUTransferBufferLocation(transfer_buffer: staged)
  var region = SDL_GPUBufferRegion(buffer: buffer, size: uint32(size))
  SDL_UploadToGPUBuffer(pass, addr source, addr region, false)
  SDL_EndGPUCopyPass(pass)
  submit(commands)

proc uploadTexture*(device: GpuDevice; format: SDL_GPUTextureFormat;
    width, height, pixelSize: int; pixels: nil pointer): GpuTexture {.raises.} =
  ## A texture to sample, from rows of `pixels` without gaps, `pixelSize` bytes
  ## each. Raises `Failure`, or `ValueError` without pixels.
  result = openTexture(device,
    TextureShape(format: format, width: width, height: height))
  try:
    device.fill(result, width, height, pixelSize, pixels)
  except ErrorCode as e:
    close(device, result)
    raise e

proc uploadBuffer*[T](device: GpuDevice; usage: SDL_GPUBufferUsageFlags;
    items: seq[T]): GpuBuffer {.raises.} =
  ## A buffer holding `items`. Raises `Failure`, or `ValueError` when `items` is
  ## empty.
  if items.len == 0: fail(ValueError, "uploadBuffer: no items")
  let size = items.len * sizeof(T)
  var info = SDL_GPUBufferCreateInfo(usage: usage, size: uint32(size))
  result = SDL_CreateGPUBuffer(device, addr info)
  if result == nil: failStep("uploadBuffer")
  try:
    device.fill(result, addr items[0], size)
  except ErrorCode as e:
    close(device, result)
    raise e
