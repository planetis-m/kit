## Image-based lighting: compute passes turn a panorama into the three textures
## the fragment shader lights with (the split-sum approximation).

import std/[compilation, paths]
import kit/sdl
import kit/[image, types]
import gpu, images

const
  IrradianceSize = 32
  PrefilterSize = 128
  PrefilterMips = 5  # the shader's MAX_REFLECTION_LOD + 1
  BrdfSize = 512
  CubeFaces = 6
  GroupSize = 8      # local_size_x and local_size_y in the shaders

  PanoramaToCubeSpv = staticRead("shaders/equirect_to_cube.comp.spv")
  IrradianceSpv = staticRead("shaders/irradiance_conv.comp.spv")
  PrefilterSpv = staticRead("shaders/prefilter_env.comp.spv")
  BrdfSpv = staticRead("shaders/brdf_lut.comp.spv")

type
  Environment* = object
    irradiance: GpuTexture   ## cube map of diffuse light by normal
    prefiltered: GpuTexture  ## cube map of reflections, rougher at each mip
    brdf: GpuTexture         ## Fresnel scale and bias by N·V and roughness
    cubeSampler, brdfSampler: GpuSampler

  FaceUniform = object
    ## `FaceUBO` in the shaders.
    face: uint32
    padding: array[3, uint32]

  PrefilterUniform = object
    ## `Params` in prefilter_env.comp.glsl.
    roughness, resolution, face, samples: float32

proc openStorage(device: GpuDevice; format: SDL_GPUTextureFormat; size: int;
    kind = SDL_GPU_TEXTURETYPE_2D; layers = 1; mips = 1): GpuTexture
    {.raises.} =
  result = openTexture(device, TextureShape(kind: kind, format: format,
    usage: SDL_GPU_TEXTUREUSAGE_SAMPLER or
      SDL_GPU_TEXTUREUSAGE_COMPUTE_STORAGE_WRITE,
    width: size, height: size, layers: layers, mips: mips))

proc openCube(device: GpuDevice; size: int; mips = 1): GpuTexture {.raises.} =
  result = openStorage(device, SDL_GPU_TEXTUREFORMAT_R16G16B16A16_FLOAT, size,
    SDL_GPU_TEXTURETYPE_CUBE, CubeFaces, mips)

proc fill(commands: nil ptr SDL_GPUCommandBuffer; pipeline: ComputePipeline;
    target: GpuTexture; size: int; inputs: seq[SDL_GPUTextureSamplerBinding];
    face = 0; mip = 0) =
  ## Runs `pipeline` over one `size` × `size` face and mip of `target`.
  var output = SDL_GPUStorageTextureReadWriteBinding(texture: target.handle,
    mip_level: uint32(mip), layer: uint32(face))
  let pass = SDL_BeginGPUComputePass(commands, addr output, 1, nil, 0)
  SDL_BindGPUComputePipeline(pass, pipeline.handle)
  if inputs.len > 0:
    SDL_BindGPUComputeSamplers(pass, 0, addr inputs[0], uint32(inputs.len))
  let groups = uint32((size + GroupSize - 1) div GroupSize)
  SDL_DispatchGPUCompute(pass, groups, groups, 1)
  SDL_EndGPUComputePass(pass)

proc bake(device: GpuDevice; panorama: GpuTexture; samples: int): Environment
    {.raises.} =
  const Clamp = SDL_GPU_SAMPLERADDRESSMODE_CLAMP_TO_EDGE
  result = Environment(
    irradiance: openCube(device, IrradianceSize),
    prefiltered: openCube(device, PrefilterSize, PrefilterMips),
    brdf: openStorage(device, SDL_GPU_TEXTUREFORMAT_R16G16_FLOAT, BrdfSize),
    cubeSampler: openSampler(device, Clamp, Clamp, mips = PrefilterMips),
    brdfSampler: openSampler(device, Clamp, Clamp))
  let sky = openCube(device, PrefilterSize)
  # The panorama wraps around horizontally.
  let panoramaSampler =
    openSampler(device, SDL_GPU_SAMPLERADDRESSMODE_REPEAT, Clamp)
  let toCube = openCompute(device, PanoramaToCubeSpv, samplers = 1,
    uniforms = 1, GroupSize)
  let convolve = openCompute(device, IrradianceSpv, samplers = 1,
    uniforms = 1, GroupSize)
  let prefilter = openCompute(device, PrefilterSpv, samplers = 1,
    uniforms = 1, GroupSize)
  let integrate = openCompute(device, BrdfSpv, samplers = 0, uniforms = 0,
    GroupSize)

  let commands = openCommands(device)
  let panoramaInput = @[sampled(panorama, panoramaSampler)]
  for face in 0..<CubeFaces:
    commands.pushComputeUniform(0, FaceUniform(face: uint32(face)))
    commands.fill(toCube, sky, PrefilterSize, panoramaInput, face)

  let skyInput = @[sampled(sky, result.cubeSampler)]
  for face in 0..<CubeFaces:
    commands.pushComputeUniform(0, FaceUniform(face: uint32(face)))
    commands.fill(convolve, result.irradiance, IrradianceSize, skyInput, face)

  for mip in 0..<PrefilterMips:
    for face in 0..<CubeFaces:
      commands.pushComputeUniform(0, PrefilterUniform(
        roughness: float32(mip) / float32(PrefilterMips - 1),
        resolution: float32(PrefilterSize), face: float32(face),
        samples: float32(samples)))
      commands.fill(prefilter, result.prefiltered, PrefilterSize shr mip,
        skyInput, face, mip)

  commands.fill(integrate, result.brdf, BrdfSize, @[])
  submit(commands)

proc openEnvironment*(device: GpuDevice; file: Path; samples: int): Environment
    {.raises.} =
  ## Lights the scene with an equirectangular `.hdr` panorama. `samples` is the
  ## number of rays behind each reflection texel. Raises `IOError` when the file
  ## can't be read and `Failure` when the GPU refuses.
  var panorama = openPanorama(file)
  defer: close(panorama)
  let texture = uploadTexture(device, SDL_GPU_TEXTUREFORMAT_R32G32B32A32_FLOAT,
    panorama.width, panorama.height, sizeof(Vec4), panorama.pixels)
  result = bake(device, texture, samples)

proc openGreyEnvironment*(device: GpuDevice): Environment {.raises.} =
  ## Even grey light from every side.
  var grey = vec4(0.5, 0.5, 0.5, 1)
  let texture = uploadTexture(device, SDL_GPU_TEXTUREFORMAT_R32G32B32A32_FLOAT,
    1, 1, sizeof(Vec4), addr grey)
  result = bake(device, texture, samples = 64)

func bindings*(env: Environment): array[3, SDL_GPUTextureSamplerBinding] =
  ## The shader's `u_irradiance`, `u_prefilter` and `u_brdf_lut`.
  result = [sampled(env.irradiance, env.cubeSampler),
    sampled(env.prefiltered, env.cubeSampler),
    sampled(env.brdf, env.brdfSampler)]
