## A model on the GPU, and how to draw it.

import std/[algorithm, compilation, opt]
import kit/[geometry, gpu, image, platform, sdl]
import animation, environment, gltf, pipelines

const
  ColorFormat* = SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM
  DepthFormat* = SDL_GPU_TEXTUREFORMAT_D32_FLOAT

  EnvironmentSlot = 5'u32  # the first sampler after the material's textures

  MeshVertSpv = staticRead("shaders/mesh.vert.spv")
  MeshFragSpv = staticRead("shaders/mesh.frag.spv")

type
  Surface {.pure.} = enum
    ## The pipelines. The fragment shader does alpha masking.
    Solid, DoubleSided, Blended

  ModelTexture = object
    texture: GpuTexture
    metallicInRed: bool

  Mesh = object
    vertices: GpuBuffer
    indices: GpuBuffer  ## nil when the triangles are not indexed
    count: uint32       ## of indices, or of vertices without them
    node: int
    firstJoint: int     ## in `Scene.joints`; -1 when the mesh has no skin
    transform: Mat4     ## with a skin, only for sorting
    material: Material

  Scene* = object
    pipelines: array[Surface, GraphicsPipeline]
    sampler: GpuSampler
    white, flatNormal: GpuTexture
    textures: seq[ModelTexture]
    meshes: seq[Mesh]
    rig*: Rig
    joints: GpuBuffer  # the joint transforms of every skin; never empty
    jointUpload: nil ptr SDL_GPUTransferBuffer

  View* = object
    ## Where the scene is seen from, and how it is lit.
    viewProj*: Mat4
    eye*: Vec3
    imageLighting*: bool   ## off: a plain sky and ground gradient
    flipNormalMaps*: bool  ## for normal maps baked for Direct3D

  ModelUniform = object
    ## `Model` in mesh.vert.glsl.
    transform: Mat4
    firstJoint: int32
    padding: array[3, int32]

  MaterialUniform = object
    ## `MaterialUBO` in mesh.frag.glsl.
    baseColor: Vec4
    emissive: Vec4         # w: the sign of the normal maps' green channel
    metallic, roughness, normalScale, occlusionStrength: float32
    alphaCutoff: float32   # 0 turns masking off
    metallicChannel: float32  # 1: blue, as in glTF; -1: red
    padding: array[2, float32]

# -----------------------------------------------------------------------------
# Loading

proc solidTexture(device: GpuDevice; r, g, b: uint8): GpuTexture {.raises.} =
  var pixel = [r, g, b, 255'u8]
  result = uploadTexture(device, SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM, 1, 1, 4,
    addr pixel)

proc metallicInRed(img: Image): bool =
  ## Whether a metallic-roughness texture predates the glTF 2.0 channel order
  ## and has metallic in red instead of blue, going by 16 pixels.
  const Samples = 16
  let pixels = cast[ptr UncheckedArray[uint8]](img.pixels)
  let total = img.width * img.height
  let step = max(total div Samples, 1)
  let taken = min(total, Samples)
  var red, blue = 0
  for i in 0..<taken:
    red += int(pixels[i * step * 4])
    blue += int(pixels[i * step * 4 + 2])
  result = red > blue * 3 and red > taken * 10

proc openModelTexture(device: GpuDevice; bytes: string): ModelTexture
    {.raises.} =
  var img = decodeImage(bytes)
  defer: close(img)
  result = ModelTexture(metallicInRed: metallicInRed(img),
    texture: uploadTexture(device, SDL_GPU_TEXTUREFORMAT_R8G8B8A8_UNORM,
      img.width, img.height, 4, img.pixels))

proc openSurface(device: GpuDevice; surface: Surface): GraphicsPipeline
    {.raises.} =
  result = openPipeline(device, PipelineShape(
    vertexSpirv: MeshVertSpv, fragmentSpirv: MeshFragSpv,
    vertexUniforms: 2, fragmentUniforms: 3, fragmentSamplers: 8,
    vertexStorageBuffers: 1, vertexAttributes: 6,
    colorFormat: ColorFormat, depthFormat: DepthFormat,
    cullBack: surface == Solid, blend: surface == Blended))

proc openMesh(device: GpuDevice; prim: Primitive; rig: Rig): Mesh {.raises.} =
  let firstJoint =
    case prim.skin
    of Some(skin): rig.firstJoint(skin)
    of None: -1
  result = Mesh(count: uint32(prim.vertices.len), node: prim.node,
    firstJoint: firstJoint, transform: prim.transform, material: prim.material,
    vertices: uploadBuffer(device, SDL_GPU_BUFFERUSAGE_VERTEX, prim.vertices))
  if prim.indices.len > 0:
    result.indices =
      uploadBuffer(device, SDL_GPU_BUFFERUSAGE_INDEX, prim.indices)
    result.count = uint32(prim.indices.len)

proc openJointUpload(device: GpuDevice; joints: int):
    nil ptr SDL_GPUTransferBuffer {.raises.} =
  var info = SDL_GPUTransferBufferCreateInfo(
    usage: SDL_GPU_TRANSFERBUFFERUSAGE_UPLOAD,
    size: uint32(joints * sizeof(Mat4)))
  result = SDL_CreateGPUTransferBuffer(device, addr info)
  if result == nil: raise Failure

proc openScene*(device: GpuDevice; model: Model): Scene {.raises.} =
  ## Uploads `model`. An image that can't be decoded becomes plain white.
  ## Raises `Failure` when the GPU refuses.
  const Repeat = SDL_GPU_SAMPLERADDRESSMODE_REPEAT
  var joints = jointTransforms(model.rig, worldTransforms(model.rig))
  if joints.len == 0:
    joints.add Mat4Identity  # the pipelines need a buffer, even for no skins
  result = Scene(rig: model.rig,
    joints: uploadBuffer(device, SDL_GPU_BUFFERUSAGE_GRAPHICS_STORAGE_READ,
      joints),
    jointUpload: openJointUpload(device, joints.len),
    pipelines: [openSurface(device, Solid), openSurface(device, DoubleSided),
      openSurface(device, Blended)],
    sampler: openSampler(device, Repeat, Repeat),
    white: solidTexture(device, 255, 255, 255),
    flatNormal: solidTexture(device, 128, 128, 255))
  for i, bytes in model.images:
    try:
      result.textures.add openModelTexture(device, bytes)
    except ErrorCode as e:
      if e != FormatMismatch:
        raise e
      warn(&("image ", i, ": ", $SDL_GetError()))
      result.textures.add ModelTexture(
        texture: solidTexture(device, 255, 255, 255))
  for prim in model.primitives:
    result.meshes.add openMesh(device, prim, model.rig)

proc close*(device: GpuDevice; scene: var Scene) =
  for surface in Surface: close(device, scene.pipelines[surface])
  close(device, scene.sampler)
  close(device, scene.white)
  close(device, scene.flatNormal)
  close(device, scene.joints)
  if scene.jointUpload != nil:
    SDL_ReleaseGPUTransferBuffer(device, scene.jointUpload)
  scene.jointUpload = nil
  for i in 0..<scene.textures.len: close(device, scene.textures[i].texture)
  for i in 0..<scene.meshes.len:
    close(device, scene.meshes[i].vertices)
    close(device, scene.meshes[i].indices)

# -----------------------------------------------------------------------------
# Posing

proc uploadJoints(device: GpuDevice; commands: GpuCommands; scene: Scene;
    joints: seq[Mat4]) {.raises.} =
  ## Replaces `scene.joints`. Frames still being drawn keep the old ones.
  let size = joints.len * sizeof(Mat4)
  let mapped = SDL_MapGPUTransferBuffer(device, scene.jointUpload, true)
  if mapped == nil: raise Failure
  copyMem(mapped, addr joints[0], size)
  SDL_UnmapGPUTransferBuffer(device, scene.jointUpload)
  let pass = SDL_BeginGPUCopyPass(commands)
  if pass == nil: raise Failure
  var source = SDL_GPUTransferBufferLocation(transfer_buffer: scene.jointUpload)
  var region = SDL_GPUBufferRegion(buffer: scene.joints, size: uint32(size))
  SDL_UploadToGPUBuffer(pass, addr source, addr region, true)
  SDL_EndGPUCopyPass(pass)

proc pose*(device: GpuDevice; commands: GpuCommands; scene: var Scene;
    animation: int; time: float32) {.raises.} =
  ## Moves everything to `time` seconds into `scene.rig.animations[animation]`.
  ## Call it before the render pass that draws the scene. Raises `Failure`.
  let world = worldTransforms(scene.rig, scene.rig.animations[animation], time)
  for mesh in mitems(scene.meshes):
    mesh.transform = world[mesh.node]
  let joints = jointTransforms(scene.rig, world)
  if joints.len > 0:
    uploadJoints(device, commands, scene, joints)

# -----------------------------------------------------------------------------
# Drawing

func texture(scene: Scene; material: Material; slot: TextureSlot):
    SDL_GPUTextureSamplerBinding =
  case material.images[slot]
  of Some(i): result = sampled(scene.textures[i].texture, scene.sampler)
  of None:
    if slot == Normal: result = sampled(scene.flatNormal, scene.sampler)
    else: result = sampled(scene.white, scene.sampler)

func uniform(scene: Scene; m: Material; view: View): MaterialUniform =
  let oldChannels =
    case m.images[MetallicRoughness]
    of Some(i): scene.textures[i].metallicInRed
    of None: false
  let greenSign: float32 = if view.flipNormalMaps: -1 else: 1
  result = MaterialUniform(baseColor: m.baseColor,
    emissive: vec4(m.emissive, greenSign), metallic: m.metallic,
    roughness: m.roughness, normalScale: m.normalScale,
    occlusionStrength: m.occlusionStrength,
    alphaCutoff: if m.alphaMode == Mask: m.alphaCutoff else: 0,
    metallicChannel: if oldChannels: -1 else: 1)

proc draw(scene: Scene; mesh: Mesh; view: View;
    commands: nil ptr SDL_GPUCommandBuffer; pass: nil ptr SDL_GPURenderPass) =
  commands.pushVertexUniform(1, ModelUniform(transform: mesh.transform,
    firstJoint: int32(mesh.firstJoint)))
  commands.pushFragmentUniform(0, scene.uniform(mesh.material, view))
  var textures = default(array[TextureSlot, SDL_GPUTextureSamplerBinding])
  for slot in TextureSlot:
    textures[slot] = scene.texture(mesh.material, slot)
  SDL_BindGPUFragmentSamplers(pass, 0, addr textures[Albedo],
    uint32(textures.len))

  var vertices = SDL_GPUBufferBinding(buffer: mesh.vertices)
  SDL_BindGPUVertexBuffers(pass, 0, addr vertices, 1)
  if mesh.indices != nil:
    var indices = SDL_GPUBufferBinding(buffer: mesh.indices)
    SDL_BindGPUIndexBuffer(pass, addr indices, SDL_GPU_INDEXELEMENTSIZE_32BIT)
    SDL_DrawGPUIndexedPrimitives(pass, mesh.count, 1, 0, 0, 0)
  else:
    SDL_DrawGPUPrimitives(pass, mesh.count, 1, 0, 0)

func surface(m: Material): Surface =
  if m.alphaMode == Blend: Blended
  elif m.doubleSided: DoubleSided
  else: Solid

proc distanceSquared(mesh: Mesh; eye: Vec3): float32 =
  let origin = mesh.transform.m[3]
  let d = vec3(origin[0], origin[1], origin[2]) - eye
  result = dot(d, d)

type
  Distant = tuple[distance: float32, mesh: int]

func farthestFirst(a, b: Distant): int = cmp(b.distance, a.distance)

proc draw*(scene: Scene; env: Environment; view: View;
    commands: nil ptr SDL_GPUCommandBuffer; pass: nil ptr SDL_GPURenderPass) =
  ## Draws the solid meshes, then the blended ones from back to front.
  commands.pushVertexUniform(0, view.viewProj)
  commands.pushFragmentUniform(1, vec4(view.eye, 0))
  let lighting: float32 = if view.imageLighting: 1 else: 0
  commands.pushFragmentUniform(2, vec4(lighting, 0, 0, 0))
  var lights = env.bindings
  SDL_BindGPUFragmentSamplers(pass, EnvironmentSlot, addr lights[0],
    uint32(lights.len))
  var joints = scene.joints
  SDL_BindGPUVertexStorageBuffers(pass, 0, addr joints, 1)

  var blended: seq[Distant] = @[]
  for i in 0..<scene.meshes.len:
    let kind = surface(scene.meshes[i].material)
    if kind == Blended:
      blended.add (distanceSquared(scene.meshes[i], view.eye), i)
    else:
      SDL_BindGPUGraphicsPipeline(pass, scene.pipelines[kind])
      scene.draw(scene.meshes[i], view, commands, pass)

  sort(blended, farthestFirst)
  SDL_BindGPUGraphicsPipeline(pass, scene.pipelines[Blended])
  for item in blended:
    scene.draw(scene.meshes[item.mesh], view, commands, pass)
