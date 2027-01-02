## Reads a glTF 2.0 model (`.gltf` or `.glb`) into plain vertex, index,
## material and animation data. Nothing here touches the GPU.

import std/[base64, files, json, opt, paths, strutils, syncio, tables, uri]
import kit/[errors, geometry]
import animation

# -----------------------------------------------------------------------------
# What the loader returns

type
  Vertex* = object
    ## One vertex as the shader reads it: six `vec4` attributes.
    position*, normal*, texcoord*: Vec4
    tangent*: Vec4  ## `w` is the bitangent sign; 0 means no tangent
    joints*: Vec4   ## four indices into the skin's joints
    weights*: Vec4  ## how much each joint pulls; they add up to 1 in a skin

  TextureSlot* {.pure.} = enum
    ## A material's textures, in the shader's sampler order.
    Albedo, MetallicRoughness, Normal, Occlusion, Emissive

  AlphaMode* {.pure.} = enum
    Opaque = "OPAQUE", Mask = "MASK", Blend = "BLEND"

  Material* = object
    baseColor*: Vec4 = Vec4(x: 1, y: 1, z: 1, w: 1)
    emissive*: Vec3
    metallic*: float32 = 1
    roughness*: float32 = 1
    normalScale*: float32 = 1
    occlusionStrength*: float32 = 1
    alphaMode*: AlphaMode
    alphaCutoff*: float32 = 0.5
    doubleSided*: bool
    images*: array[TextureSlot, Opt[int]]  ## indices into `Model.images`

  Primitive* = object
    vertices*: seq[Vertex]
    indices*: seq[uint32]  ## empty when the triangles are not indexed
    transform*: Mat4       ## where its node is before any animation
    node*: int             ## index into `Rig.nodes`
    skin*: Opt[int]        ## index into `Rig.skins`; a skin ignores the node
    material*: Material

  Model* = object
    images*: seq[string]  ## encoded PNG or JPEG files
    primitives*: seq[Primitive]
    rig*: Rig

# -----------------------------------------------------------------------------
# The parts of the glTF schema the viewer uses, under their JSON names

type
  ComponentType {.pure.} = enum
    Int8, Uint8, Int16, Uint16, Uint32, Float32

  ElementType {.pure.} = enum
    Scalar = "SCALAR", Vec2 = "VEC2", Vec3 = "VEC3", Vec4 = "VEC4",
    Mat2 = "MAT2", Mat3 = "MAT3", Mat4 = "MAT4"

  BufferJson = object
    uri: Opt[string]
    byteLength: int

  BufferViewJson = object
    buffer, byteOffset, byteLength: int
    byteStride: Opt[int]

  SparseJson = object
    count: int

  AccessorJson = object
    bufferView: Opt[int]
    sparse: Opt[SparseJson]
    byteOffset, count: int
    componentType: ComponentType
    `type`: ElementType
    normalized: bool

  ImageJson = object
    uri: Opt[string]
    bufferView: Opt[int]

  TextureJson = object
    source: Opt[int]

  TextureInfoJson = object
    index: int
    scale: float32 = 1     # normal textures only
    strength: float32 = 1  # occlusion textures only

  PbrJson = object
    baseColorFactor: Vec4 = Vec4(x: 1, y: 1, z: 1, w: 1)
    metallicFactor: float32 = 1
    roughnessFactor: float32 = 1
    baseColorTexture, metallicRoughnessTexture: Opt[TextureInfoJson]

  MaterialJson = object
    pbrMetallicRoughness: PbrJson
    normalTexture, occlusionTexture, emissiveTexture: Opt[TextureInfoJson]
    emissiveFactor: Vec3
    alphaMode: AlphaMode
    alphaCutoff: float32 = 0.5
    doubleSided: bool

  PrimitiveJson = object
    attributes: Table[string, int]
    indices, material: Opt[int]
    mode: int = TrianglesMode

  MeshJson = object
    primitives: seq[PrimitiveJson]

  NodeJson = object
    children: seq[int]
    mesh, skin: Opt[int]
    matrix: Opt[Mat4]
    translation: Vec3
    rotation: Vec4 = Vec4(x: 0, y: 0, z: 0, w: 1)
    scale: Vec3 = Vec3(x: 1, y: 1, z: 1)

  SkinJson = object
    inverseBindMatrices: Opt[int]
    joints: seq[int]

  AnimationSamplerJson = object
    input, output: int
    interpolation: Interpolation

  AnimationTargetJson = object
    node: Opt[int]
    path: string

  AnimationChannelJson = object
    sampler: int
    target: AnimationTargetJson

  AnimationJson = object
    channels: seq[AnimationChannelJson]
    samplers: seq[AnimationSamplerJson]

  Document = object
    buffers: seq[BufferJson]
    bufferViews: seq[BufferViewJson]
    accessors: seq[AccessorJson]
    images: seq[ImageJson]
    textures: seq[TextureJson]
    materials: seq[MaterialJson]
    meshes: seq[MeshJson]
    nodes: seq[NodeJson]
    skins: seq[SkinJson]
    animations: seq[AnimationJson]

  Source = object
    ## A parsed document with its binary buffers.
    folder: Path
    doc: Document
    buffers: seq[string]

const
  TrianglesMode = 4
  ComponentSize: array[ComponentType, int] = [1, 1, 2, 2, 4, 4]
  ElementWidth: array[ElementType, int] = [1, 2, 3, 4, 4, 9, 16]

proc readNumbers(c: var JsonNode; count: int; opts: var JsonOptions):
    seq[float32] {.raises.} =
  result = fromJson(c, seq[float32], opts)
  if result.len != count:
    raise ValueError

proc fromJson(c: var JsonNode; t: typedesc[Vec3]; opts: var JsonOptions):
    Vec3 {.raises.} =
  let n = readNumbers(c, 3, opts)
  result = vec3(n[0], n[1], n[2])

proc fromJson(c: var JsonNode; t: typedesc[Vec4]; opts: var JsonOptions):
    Vec4 {.raises.} =
  let n = readNumbers(c, 4, opts)
  result = vec4(n[0], n[1], n[2], n[3])

proc fromJson(c: var JsonNode; t: typedesc[Mat4]; opts: var JsonOptions):
    Mat4 {.raises.} =
  let n = readNumbers(c, 16, opts)
  result = Mat4Identity
  for col in 0..<4:
    for row in 0..<4:
      result.m[col][row] = n[col * 4 + row]

proc fromJson(c: var JsonNode; t: typedesc[ComponentType];
    opts: var JsonOptions): ComponentType {.raises.} =
  case fromJson(c, int, opts)
  of 5120: result = Int8
  of 5121: result = Uint8
  of 5122: result = Int16
  of 5123: result = Uint16
  of 5125: result = Uint32
  of 5126: result = Float32
  else: raise ValueError

# -----------------------------------------------------------------------------
# Files: the GLB container, URIs and buffers

proc at[T](items: seq[T]; index: int; what: string): lent T {.raises.} =
  ## `items[index]`, for an index that comes from the file.
  if index < 0 or index >= items.len:
    fail(FormatMismatch, &("glTF: no ", what, " ", index))
  result = items[index]

func load[T: HasDefault](bytes: string; offset: int): T
    {.requires: 0 <= offset and offset <= bytes.len - sizeof(T).} =
  ## The little-endian `T` at `offset`; kit's platforms are little-endian too.
  result = default(T)
  copyMem(addr result, readRawData(bytes, offset), sizeof(T))

proc splitGlb(file: string): tuple[json, binary: string] {.raises.} =
  ## The JSON chunk and the optional binary chunk of a GLB file.
  const
    HeaderSize = 12
    ChunkHeaderSize = 8
    JsonChunk = 0x4E4F534A'u32
    BinaryChunk = 0x004E4942'u32
  result = ("", "")
  var pos = HeaderSize
  while pos + ChunkHeaderSize <= file.len:
    let size = int(load[uint32](file, pos))
    let kind = load[uint32](file, pos + 4)
    pos += ChunkHeaderSize
    if size > file.len - pos:
      fail(FormatMismatch, "glTF: truncated GLB chunk")
    if kind == JsonChunk:
      result.json = substr(file, pos, pos + size - 1)
    elif kind == BinaryChunk:
      result.binary = substr(file, pos, pos + size - 1)
    pos += size

proc readUri(folder: Path; uri: string): string {.raises.} =
  ## The bytes behind a base64 data URI or a file beside the model.
  if uri.startsWith("data:"):
    let comma = uri.find(',')
    if comma < 0 or not uri.substr(0, comma - 1).endsWith(";base64"):
      fail(FormatMismatch, "glTF: unsupported data URI")
    result = decode(uri.substr(comma + 1))
  else:
    let name = $(folder / path(decodeUrl(uri)))
    try:
      result = readFile(name)
    except ErrorCode as e:
      fail(e, "read " & name & ": " & $e)

proc parseDocument(text: string): Document {.raises.} =
  var tree = parseJson(text)
  if tree.hasError:
    fail(SyntaxError, "glTF: " & errorMsg(tree))
  try:
    result = fromJson(tree, Document,
      JsonOptions(allowMissingKeys: true, allowExtraKeys: true))
  except ErrorCode as e:
    fail(e, "glTF: " & errorMsg(tree))

proc openSource(file: Path): Source {.raises.} =
  var text = ""
  try:
    text = readFile(file)
  except ErrorCode as e:
    fail(e, "read " & $file & ": " & $e)
  var binary = ""
  if text.startsWith("glTF"):
    (text, binary) = splitGlb(text)
  result = Source(folder: parentDir(file), doc: parseDocument(text))
  for buffer in result.doc.buffers:
    let bytes =
      case buffer.uri
      of Some(uri): readUri(result.folder, uri)
      of None: binary
    if bytes.len < buffer.byteLength:
      fail(FormatMismatch, "glTF: buffer is shorter than its byteLength")
    result.buffers.add bytes

# -----------------------------------------------------------------------------
# Buffer views and accessors

proc bufferView(src: Source; index: int): BufferViewJson {.raises.} =
  ## The view, checked to lie within its buffer.
  result = src.doc.bufferViews.at(index, "bufferView")
  let size = src.buffers.at(result.buffer, "buffer").len
  if result.byteOffset < 0 or result.byteOffset > size or
      result.byteLength < 0 or result.byteLength > size - result.byteOffset:
    fail(FormatMismatch, &("glTF: bufferView ", index, " is out of bounds"))

type
  Elements = object
    ## An accessor resolved to its bytes; every element is in bounds.
    bytes: string  # the whole buffer, shared with `Source`
    offset, stride, count, width: int
    component: ComponentType
    normalized: bool

proc elements(src: Source; index: int): Elements {.raises.} =
  let accessor = src.doc.accessors.at(index, "accessor")
  let view = accessor.bufferView.get(-1)
  if view < 0 or accessor.sparse.isSome:
    fail(FormatMismatch, &("glTF: accessor ", index,
      " is sparse or compressed, which is not supported"))
  let bytes = src.bufferView(view)
  let width = ElementWidth[accessor.`type`]
  let size = width * ComponentSize[accessor.componentType]
  let stride = bytes.byteStride.get(size)
  # Divided, not multiplied: a hostile count must not overflow the check.
  let room = bytes.byteLength - accessor.byteOffset - size
  if accessor.count < 1 or accessor.byteOffset < 0 or stride < size or
      room < 0 or accessor.count - 1 > room div stride:
    fail(FormatMismatch, &("glTF: accessor ", index, " is out of bounds"))
  result = Elements(bytes: src.buffers[bytes.buffer],
    offset: bytes.byteOffset + accessor.byteOffset, stride: stride,
    count: accessor.count, width: width, component: accessor.componentType,
    normalized: accessor.normalized)

func number(e: Elements; element, component: int): float32
    {.requires: 0 <= element and element < e.count.} =
  let at = e.offset + element * e.stride +
    component * ComponentSize[e.component]
  var limit: float32 = 1
  case e.component
  of Int8:
    result = float32(load[int8](e.bytes, at))
    limit = 127
  of Uint8:
    result = float32(load[uint8](e.bytes, at))
    limit = 255
  of Int16:
    result = float32(load[int16](e.bytes, at))
    limit = 32767
  of Uint16:
    result = float32(load[uint16](e.bytes, at))
    limit = 65535
  of Uint32:
    result = float32(load[uint32](e.bytes, at))
  of Float32:
    result = load[float32](e.bytes, at)
  if e.normalized:
    result = max(result / limit, -1)

func vector(e: Elements; element: int): Vec4
    {.requires: 0 <= element and element < e.count.} =
  ## The element's components; the ones it lacks are 0.
  if e.component == Float32:
    result = Vec4(x: 0, y: 0, z: 0, w: 0)
    copyMem(addr result, readRawData(e.bytes, e.offset + element * e.stride),
      min(e.width, 4) * sizeof(float32))
  else:
    result = Vec4(
      x: e.number(element, 0),
      y: if e.width > 1: e.number(element, 1) else: 0,
      z: if e.width > 2: e.number(element, 2) else: 0,
      w: if e.width > 3: e.number(element, 3) else: 0)

proc readIndices(src: Source; accessor, vertexCount: int): seq[uint32]
    {.raises.} =
  let e = src.elements(accessor)
  result = newSeqOfCap[uint32](e.count)
  for i in 0..<e.count:
    let at = e.offset + i * e.stride
    var index: uint32 = 0
    case e.component
    of Uint8: index = uint32(load[uint8](e.bytes, at))
    of Uint16: index = uint32(load[uint16](e.bytes, at))
    of Uint32: index = load[uint32](e.bytes, at)
    of Int8, Int16, Float32:
      fail(FormatMismatch, "glTF: indices must be unsigned integers")
    if int(index) >= vertexCount:
      fail(FormatMismatch, &("glTF: vertex index ", index, " is out of range"))
    result.add index

# -----------------------------------------------------------------------------
# Tangents

proc addTangents(vertices: var seq[Vertex]; indices: seq[uint32]) =
  ## Lengyel's method: sum each triangle's UV gradients at its corners, then
  ## make the sums orthogonal to the normals.
  var tangents = newSeq[Vec3](vertices.len)
  var bitangents = newSeq[Vec3](vertices.len)
  for t in 0 ..< indices.len div 3:
    let corners = [int(indices[t * 3]), int(indices[t * 3 + 1]),
      int(indices[t * 3 + 2])]
    let a = vertices[corners[0]]
    let edge1 = xyz(vertices[corners[1]].position - a.position)
    let edge2 = xyz(vertices[corners[2]].position - a.position)
    let uv1 = vertices[corners[1]].texcoord - a.texcoord
    let uv2 = vertices[corners[2]].texcoord - a.texcoord
    let area = uv1.x * uv2.y - uv2.x * uv1.y
    if abs(area) > 1e-8:
      let tangent = (edge1 * uv2.y - edge2 * uv1.y) / area
      let bitangent = (edge2 * uv1.x - edge1 * uv2.x) / area
      for corner in corners:
        tangents[corner] += tangent
        bitangents[corner] += bitangent
  for i in 0..<vertices.len:
    let n = xyz(vertices[i].normal)
    let t = safeNormalize(tangents[i] - n * dot(n, tangents[i]),
      vec3(1, 0, 0), 1e-8)
    let handedness: float32 =
      if dot(cross(n, t), bitangents[i]) < 0: -1 else: 1
    vertices[i].tangent = vec4(t, handedness)

# -----------------------------------------------------------------------------
# Materials and primitives

proc readMaterial(doc: Document; index: int): Material {.raises.} =
  let src = doc.materials.at(index, "material")
  let pbr = src.pbrMetallicRoughness
  result = Material(baseColor: pbr.baseColorFactor,
    emissive: src.emissiveFactor, metallic: pbr.metallicFactor,
    roughness: pbr.roughnessFactor, alphaMode: src.alphaMode,
    alphaCutoff: src.alphaCutoff, doubleSided: src.doubleSided)
  let infos: array[TextureSlot, Opt[TextureInfoJson]] = [
    pbr.baseColorTexture, pbr.metallicRoughnessTexture, src.normalTexture,
    src.occlusionTexture, src.emissiveTexture]
  for slot in TextureSlot:
    case infos[slot]
    of Some(info):
      result.images[slot] = doc.textures.at(info.index, "texture").source
      case result.images[slot]
      of Some(image):
        if image < 0 or image >= doc.images.len:
          fail(FormatMismatch, &("glTF: no image ", image))
      of None: discard
      case slot
      of Normal: result.normalScale = info.scale
      of Occlusion: result.occlusionStrength = info.strength
      of Albedo, MetallicRoughness, Emissive: discard
    of None: discard

proc readPrimitive(src: Source; prim: PrimitiveJson; transform: Mat4):
    Primitive {.raises.} =
  if not prim.attributes.hasKey("POSITION"):
    fail(FormatMismatch, "glTF: primitive has no POSITION")
  let positions = src.elements(prim.attributes.getOrDefault("POSITION"))
  result = Primitive(transform: transform,
    vertices: newSeq[Vertex](positions.count))
  for i in 0..<positions.count:
    result.vertices[i] = Vertex(position: vec4(xyz(positions.vector(i)), 1),
      normal: vec4(0, 1, 0, 0))

  for name, accessor in prim.attributes:
    if name in ["NORMAL", "TEXCOORD_0", "TANGENT", "JOINTS_0", "WEIGHTS_0"]:
      let e = src.elements(accessor)
      if e.count != positions.count:
        fail(FormatMismatch, "glTF: " & name & " and POSITION counts differ")
      case name
      of "NORMAL":
        for i in 0..<e.count:
          result.vertices[i].normal = e.vector(i)
      of "TEXCOORD_0":
        for i in 0..<e.count:
          result.vertices[i].texcoord = e.vector(i)
      of "JOINTS_0":
        for i in 0..<e.count:
          result.vertices[i].joints = e.vector(i)
      of "WEIGHTS_0":
        for i in 0..<e.count:
          result.vertices[i].weights = e.vector(i)
      else:
        for i in 0..<e.count:
          result.vertices[i].tangent = e.vector(i)

  case prim.indices
  of Some(accessor):
    result.indices = src.readIndices(accessor, positions.count)
  of None: discard
  # Without indices the fragment shader derives the tangent frame itself.
  if not prim.attributes.hasKey("TANGENT") and result.indices.len > 0:
    addTangents(result.vertices, result.indices)

  case prim.material
  of Some(index): result.material = readMaterial(src.doc, index)
  of None: discard

proc fitSkin(vertices: var seq[Vertex]; jointCount: int) {.raises.} =
  ## Checks the joint indices and makes each vertex's weights add up to 1.
  for v in mitems(vertices):
    for joint in [v.joints.x, v.joints.y, v.joints.z, v.joints.w]:
      if not (joint >= 0 and joint < float32(jointCount)):
        fail(FormatMismatch, "glTF: a vertex's joint is not in its skin")
    let total = v.weights.x + v.weights.y + v.weights.z + v.weights.w
    v.weights = if total > 0: v.weights / total else: vec4(1, 0, 0, 0)

# -----------------------------------------------------------------------------
# Nodes, skins and animations

proc rootNodes(nodes: seq[NodeJson]): seq[int] {.raises.} =
  ## The nodes that are nobody's child. A node has at most one parent, so
  ## walking down from the roots always ends, and never enters a cycle.
  var hasParent = newSeq[bool](nodes.len)
  for node in nodes:
    for child in node.children:
      if hasParent.at(child, "node"):
        fail(FormatMismatch, &("glTF: node ", child, " has two parents"))
      hasParent[child] = true
  result = @[]
  for i, child in hasParent:
    if not child:
      result.add i

proc readNode(node: NodeJson; parent: int): Node =
  let q = node.rotation
  result = Node(parent: parent, translation: node.translation,
    rotation: quat(q.x, q.y, q.z, q.w), scale: node.scale,
    matrix: node.matrix)

proc addNode(rig: var Rig; nodes: seq[NodeJson]; index, parent: int) =
  ## Adds a node and everything below it; `rig.nodes` already has its length.
  rig.nodes[index] = readNode(nodes[index], parent)
  rig.order.add index
  for child in nodes[index].children:
    rig.addNode(nodes, child, index)

proc readSkin(src: Source; skin: SkinJson): Skin {.raises.} =
  result = Skin(joints: skin.joints)
  for joint in skin.joints:
    discard src.doc.nodes.at(joint, "node")
    result.inverseBinds.add Mat4Identity
  case skin.inverseBindMatrices
  of Some(accessor):
    let e = src.elements(accessor)
    if e.width != 16 or e.count < skin.joints.len:
      fail(FormatMismatch, "glTF: a skin needs a matrix for each joint")
    for i in 0..<skin.joints.len:
      for col in 0..<4:
        for row in 0..<4:
          result.inverseBinds[i].m[col][row] = e.number(i, col * 4 + row)
  of None: discard

proc readChannel(src: Source; sampler: AnimationSamplerJson; node: int;
    property: Property): Channel {.raises.} =
  discard src.doc.nodes.at(node, "node")
  let times = src.elements(sampler.input)
  let values = src.elements(sampler.output)
  let perKey = if sampler.interpolation == CubicSpline: 3 else: 1
  if values.count != times.count * perKey:
    fail(FormatMismatch, "glTF: an animation's times and values don't match")
  result = Channel(node: node, property: property,
    interpolation: sampler.interpolation)
  for i in 0..<times.count:
    result.times.add times.number(i, 0)
  for i in 0..<values.count:
    result.values.add values.vector(i)

proc readAnimation(src: Source; animation: AnimationJson): Animation
    {.raises.} =
  ## Keeps what moves nodes; morph target weights are left out.
  result = Animation()
  for channel in animation.channels:
    let sampler = animation.samplers.at(channel.sampler, "animation sampler")
    case channel.target.node
    of Some(node):
      case channel.target.path
      of "translation":
        result.channels.add src.readChannel(sampler, node, Translation)
      of "rotation":
        result.channels.add src.readChannel(sampler, node, Rotation)
      of "scale":
        result.channels.add src.readChannel(sampler, node, Scale)
      else: discard
    of None: discard
  for channel in result.channels:
    result.duration = max(result.duration, channel.times[channel.times.len - 1])

proc readRig(src: Source): Rig {.raises.} =
  result = Rig(nodes: newSeq[Node](src.doc.nodes.len))
  for root in rootNodes(src.doc.nodes):
    result.addNode(src.doc.nodes, root, -1)
  if result.order.len < result.nodes.len:
    fail(FormatMismatch, "glTF: a node is its own ancestor")
  for skin in src.doc.skins:
    result.skins.add src.readSkin(skin)
  for animation in src.doc.animations:
    result.animations.add src.readAnimation(animation)

proc addMesh(model: var Model; src: Source; index: int; transform: Mat4)
    {.raises.} =
  ## Adds the triangles of node `index`, if it has any.
  let node = src.doc.nodes[index]
  case node.mesh
  of Some(mesh):
    for prim in src.doc.meshes.at(mesh, "mesh").primitives:
      if prim.mode == TrianglesMode:
        var primitive = src.readPrimitive(prim, transform)
        primitive.node = index
        case node.skin
        of Some(skin):
          if prim.attributes.hasKey("JOINTS_0"):
            fitSkin(primitive.vertices, model.rig.skins.at(skin,
              "skin").joints.len)
            primitive.skin = some(skin)
        of None: discard
        model.primitives.add primitive
  of None: discard

proc readImage(src: Source; image: ImageJson): string {.raises.} =
  case image.uri
  of Some(uri): result = readUri(src.folder, uri)
  of None:
    case image.bufferView
    of Some(index):
      let view = src.bufferView(index)
      result = src.buffers[view.buffer].substr(view.byteOffset,
        view.byteOffset + view.byteLength - 1)
    of None: result = ""

proc bounds*(model: Model): tuple[low, high: Vec3] =
  ## The corners of the box around the model as the file places it; both are the
  ## origin for a model without vertices.
  result = (vec3(0, 0, 0), vec3(0, 0, 0))
  let joints = jointTransforms(model.rig, worldTransforms(model.rig))
  var first = true
  for prim in model.primitives:
    let firstJoint =
      case prim.skin
      of Some(skin): model.rig.firstJoint(skin)
      of None: -1
    for v in prim.vertices:
      let at = xyz(v.position)
      let (j, w) = (v.joints, v.weights)
      let p =
        if firstJoint < 0: prim.transform.transformPoint(at)
        else:
          joints[firstJoint + int(j.x)].transformPoint(at) * w.x +
            joints[firstJoint + int(j.y)].transformPoint(at) * w.y +
            joints[firstJoint + int(j.z)].transformPoint(at) * w.z +
            joints[firstJoint + int(j.w)].transformPoint(at) * w.w
      if first:
        result = (p, p)
        first = false
      result.low = vec3(min(result.low.x, p.x), min(result.low.y, p.y),
        min(result.low.z, p.z))
      result.high = vec3(max(result.high.x, p.x), max(result.high.y, p.y),
        max(result.high.z, p.z))

proc openModel*(file: Path): Model {.raises.} =
  ## Loads every triangle primitive of a `.gltf` or `.glb` file, placed by its
  ## node, with the skins and animations that move them. Raises `IOError` when a
  ## file can't be read, `SyntaxError` or `ValueError` for JSON that isn't glTF,
  ## and `FormatMismatch` when the parts don't fit together; `SDL_GetError()` has
  ## the reason.
  let src = openSource(file)
  result = Model(rig: src.readRig)
  for image in src.doc.images:
    result.images.add src.readImage(image)
  for index, transform in worldTransforms(result.rig):
    result.addMesh(src, index, transform)
