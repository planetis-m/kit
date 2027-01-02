# A glTF 2.0 viewer: physically based materials and image-based lighting,
# rendered with SDL's GPU API and composited with SDL_Renderer.
#
# Drag to orbit, scroll to zoom, WASD to pan. Space pauses an animated model and
# Tab starts its next animation. N flips normal maps baked for Direct3D, Escape
# quits. Needs SDL 3.4 and a Vulkan driver.

import std/[math, paths, smartcli, syncio]
import kit
import kit/[gpu, sdl]
import pbr/[animation, environment, gltf, orbit, scene]

{.feature: "assumeSync".}

type
  Quality {.pure.} = enum
    Low, Medium, High, Ultra

  Settings = object
    model, environment: Path
    quality: Quality

  Canvas = object
    ## Where the scene is drawn: a renderer texture and a depth buffer.
    color: nil ptr SDL_Texture
    depth: GpuTexture
    width, height: int

  Viewer = object
    canvas: Canvas
    scene: Scene
    environment: Environment
    orbit: Orbit
    flipNormalMaps: bool
    animation: int  # index into `scene.rig.animations`
    time: float32   # seconds into it
    paused: bool

const
  ReflectionSamples: array[Quality, int] = [64, 304, 544, 1024]

var settings = default(Settings)
var viewer = default(Viewer)

proc openWindow() {.raises.} =
  # openRender makes a transparent window, which SDL's GPU API can't draw to.
  var window: nil ptr SDL_Window = nil
  var renderer: nil ptr SDL_Renderer = nil
  if not SDL_CreateWindowAndRenderer("glTF viewer", 1280, 720,
      SDL_WINDOW_RESIZABLE, addr window, addr renderer):
    raise Failure
  windowHandle(window)
  renderHandle(renderer)
  renderVsync(On)

proc openCanvas(device: GpuDevice; width, height: int): Canvas {.raises.} =
  let color = SDL_CreateTexture(renderHandle(), SDL_PIXELFORMAT_RGBA32,
    SDL_TEXTUREACCESS_TARGET, cint(width), cint(height))
  if color == nil:
    raise Failure
  discard SDL_SetTextureBlendMode(color, SDL_BLENDMODE_NONE)
  result = Canvas(color: color, width: width, height: height,
    depth: openTexture(device, TextureShape(format: DepthFormat,
      usage: SDL_GPU_TEXTUREUSAGE_DEPTH_STENCIL_TARGET,
      width: width, height: height)))

proc close(device: GpuDevice; c: var Canvas) =
  if c.color != nil: SDL_DestroyTexture(c.color)
  c.color = nil
  close(device, c.depth)

proc gpuTexture(texture: nil ptr SDL_Texture): nil ptr SDL_GPUTexture =
  result = cast[nil ptr SDL_GPUTexture](SDL_GetPointerProperty(
    SDL_GetTextureProperties(texture), SDL_PROP_TEXTURE_GPU_TEXTURE_POINTER,
    nil))

proc outputSize(): tuple[w, h: int] =
  var w, h = cint(0)
  discard SDL_GetRenderOutputSize(renderHandle(), addr w, addr h)
  result = (int(w), int(h))

proc placeholder(): Model =
  ## One white triangle.
  let (normal, tangent) = (vec4(0, 0, 1, 0), vec4(1, 0, 0, 1))
  result = Model(primitives: @[Primitive(transform: Mat4Identity,
    material: Material(metallic: 0, doubleSided: true),
    vertices: @[
      Vertex(position: vec4(0, 0.5, 0, 1), normal: normal,
        texcoord: vec4(0.5, 0, 0, 0), tangent: tangent),
      Vertex(position: vec4(-0.5, -0.5, 0, 1), normal: normal,
        texcoord: vec4(0, 1, 0, 0), tangent: tangent),
      Vertex(position: vec4(0.5, -0.5, 0, 1), normal: normal,
        texcoord: vec4(1, 1, 0, 0), tangent: tangent)])])

proc loadModel(file: Path): Model =
  try:
    result = openModel(file)
    if result.primitives.len == 0:
      fail(FormatMismatch, $file & " has no triangles")
  except ErrorCode:
    warn(&($SDL_GetError(), "; showing a triangle"))
    result = placeholder()

proc loadEnvironment(device: GpuDevice; file: Path; quality: Quality):
    Environment {.raises.} =
  if quality == Low:
    result = openGreyEnvironment(device)
  else:
    try:
      result = openEnvironment(device, file, ReflectionSamples[quality])
    except ErrorCode as e:
      if e != IOError:
        raise e
      warn(&($SDL_GetError(), "; using grey light"))
      result = openGreyEnvironment(device)

proc animate(v: var Viewer; dt: float32) =
  ## Moves the animation on, around its end and back to its start.
  let animations = v.scene.rig.animations.len
  if animations > 0:
    if keyDown(Space):
      v.paused = not v.paused
    if keyDown(Tab):
      v.animation = (v.animation + 1) mod animations
      v.time = 0
    let duration = v.scene.rig.animations[v.animation].duration
    if not v.paused and duration > 0:
      v.time = (v.time + dt) mod duration

proc render(v: var Viewer; device: GpuDevice) {.raises.} =
  let commands = openCommands(device)
  if v.scene.rig.animations.len > 0:
    pose(device, commands, v.scene, v.animation, v.time)
  var color = SDL_GPUColorTargetInfo(texture: gpuTexture(v.canvas.color),
    clear_color: SDL_FColor(r: 0.07, g: 0.07, b: 0.1, a: 1),
    load_op: SDL_GPU_LOADOP_CLEAR, store_op: SDL_GPU_STOREOP_STORE)
  var depth = SDL_GPUDepthStencilTargetInfo(texture: v.canvas.depth,
    clear_depth: 1, load_op: SDL_GPU_LOADOP_CLEAR,
    store_op: SDL_GPU_STOREOP_DONT_CARE)
  let pass = SDL_BeginGPURenderPass(commands, addr color, 1, addr depth)
  let aspect = float32(v.canvas.width) / float32(v.canvas.height)
  v.scene.draw(v.environment, View(viewProj: v.orbit.viewProj(aspect),
    eye: v.orbit.eye, imageLighting: settings.quality != Low,
    flipNormalMaps: v.flipNormalMaps), commands, pass)
  SDL_EndGPURenderPass(pass)
  submit(commands)

proc demo(ev: Event) {.raises.} =
  case ev
  of Init:
    openWindow()
    let device = SDL_GetGPURendererDevice(renderHandle())
    let (w, h) = outputSize()
    let model = loadModel(settings.model)
    let (low, high) = model.bounds
    viewer = Viewer(canvas: openCanvas(device, w, h),
      scene: openScene(device, model),
      environment: loadEnvironment(device, settings.environment,
        settings.quality),
      orbit: orbitAround(low, high))

  of Tick(dt):
    if keyDown(Escape):
      quitApp()
      return
    if keyDown(N):
      viewer.flipNormalMaps = not viewer.flipNormalMaps
    viewer.orbit.update(dt)
    viewer.animate(dt)

    let device = SDL_GetGPURendererDevice(renderHandle())
    let (w, h) = outputSize()
    if (w != viewer.canvas.width or h != viewer.canvas.height) and
        w > 0 and h > 0:
      close(device, viewer.canvas)
      viewer.canvas = openCanvas(device, w, h)
    viewer.render(device)

    clearRender(colBlack)
    discard SDL_RenderTexture(renderHandle(), viewer.canvas.color, nil, nil)
    var hud = $renderFps() & " fps"
    discard SDL_SetRenderDrawColor(renderHandle(), 255, 255, 255, 255)
    discard SDL_RenderDebugText(renderHandle(), 8, 8, toCString(hud))
    presentRender()

  of Quit:
    # While their device still exists.
    let device = SDL_GetGPURendererDevice(renderHandle())
    close(device, viewer.canvas)
    close(device, viewer.scene)
    close(device, viewer.environment)

  of Step, Sdl:
    discard

proc main() =
  let options = cliapp("""glTF viewer
Shows a glTF 2.0 model with physically based materials and plays its animations.

Usage: demo12_gltf [options]

Options:
  --model=FILE        .gltf or .glb file [default: a helmet]
  --environment=FILE  equirectangular .hdr panorama to light the model with
  --quality=low|medium|high|ultra  reflection quality; low has no reflections
  -h, --help          Show this help and exit""")
  settings = Settings(
    model: path(if options.model.len > 0: options.model
      else: "demos/art/pbr/SciFiHelmet.glb"),
    environment: path(if options.environment.len > 0: options.environment
      else: "demos/art/pbr/venice_sunset_1k.hdr"),
    quality:
      case options.quality
      of cliQualityLow: Low
      of cliQualityMedium: Medium
      of cliQualityHigh: High
      of cliQualityUltra, cliQualityNone: Ultra)
  registerApp(demo, "12_gltf")
  # The shaders are SPIR-V, so SDL must pick its Vulkan driver.
  quit runApp("SDL_HINT_RENDER_DRIVER=gpu\nSDL_HINT_GPU_DRIVER=vulkan")

main()
