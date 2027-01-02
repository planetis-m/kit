## The glTF loader of demos/demo12_gltf.nim, on models built in memory.

import std/[assertions, base64, dirs, files, opt, paths, strutils, syncio]
import kit/[geometry, sdl]
import ../demos/pbr/[animation, gltf]

{.feature: "assumeSync".}

let folder = path("nimcache/tgltf")

proc bytesOf[T](values: openArray[T]): string =
  result = ""
  let size = values.len * sizeof(T)
  copyMem(beginStore(result, size), addr values[0], size)
  endStore(result)

# A unit right triangle in the XY plane: positions, UVs, 16-bit indices.
let triangle = bytesOf([0'f32, 0, 0, 1, 0, 0, 0, 1, 0]) &
  bytesOf([0'f32, 0, 1, 0, 0, 1]) & bytesOf([0'u16, 1, 2])

const Body = """
  "bufferViews": [
    {"buffer": 0, "byteLength": 36},
    {"buffer": 0, "byteOffset": 36, "byteLength": 24},
    {"buffer": 0, "byteOffset": 60, "byteLength": 6}],
  "accessors": [
    {"bufferView": 0, "componentType": 5126, "count": 3, "type": "VEC3"},
    {"bufferView": 1, "componentType": 5126, "count": 3, "type": "VEC2"},
    {"bufferView": 2, "componentType": 5123, "count": 3, "type": "SCALAR"}],
  "images": [{"bufferView": 2, "mimeType": "image/png"}],
  "textures": [{"source": 0}],
  "materials": [{"alphaMode": "MASK", "doubleSided": true,
    "pbrMetallicRoughness": {"baseColorFactor": [1, 0.5, 0, 1],
      "roughnessFactor": 0.25},
    "normalTexture": {"index": 0, "scale": 2}}],
  "meshes": [{"primitives": [
    {"attributes": {"POSITION": 0, "TEXCOORD_0": 1}, "indices": 2,
      "material": 0},
    {"attributes": {"POSITION": 0}},
    {"attributes": {"POSITION": 0}, "mode": 1}]}],
  "nodes": [{"mesh": 0, "translation": [0, 0, 5]},
    {"children": [0], "scale": [2, 2, 2]}]}"""

let uriJson = """{"asset": {"version": "2.0"}, "buffers": [{"byteLength": 66,
  "uri": "data:application/octet-stream;base64,""" & encode(triangle) &
  "\"}]," & Body

# The triangle again, skinned to two joints. Corner 0 follows joint 0, corner 1
# joint 1 and corner 2 both alike, with weights that add up to 2.
let skinned = bytesOf([0'f32, 0, 0, 1, 0, 0, 0, 1, 0]) &
  bytesOf([0'u8, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0]) &
  bytesOf([1'f32, 0, 0, 0, 1, 0, 0, 0, 1, 1, 0, 0]) &
  # Inverse binds: none for joint 0, one back along X for joint 1.
  bytesOf([1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]) &
  bytesOf([1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -1, 0, 0, 1]) &
  bytesOf([0'f32, 2]) &
  # Joint 1 turns a quarter about Z, and joint 0 moves up by 4.
  bytesOf([0'f32, 0, 0, 1, 0, 0, 0.70710678, 0.70710678]) &
  bytesOf([0'f32, 0, 0, 0, 4, 0])

# Joint 1 (node 1) comes before its parent, joint 0 (node 2).
const SkinnedBody = """
  "bufferViews": [
    {"buffer": 0, "byteLength": 36},
    {"buffer": 0, "byteOffset": 36, "byteLength": 12},
    {"buffer": 0, "byteOffset": 48, "byteLength": 48},
    {"buffer": 0, "byteOffset": 96, "byteLength": 128},
    {"buffer": 0, "byteOffset": 224, "byteLength": 8},
    {"buffer": 0, "byteOffset": 232, "byteLength": 32},
    {"buffer": 0, "byteOffset": 264, "byteLength": 24}],
  "accessors": [
    {"bufferView": 0, "componentType": 5126, "count": 3, "type": "VEC3"},
    {"bufferView": 1, "componentType": 5121, "count": 3, "type": "VEC4"},
    {"bufferView": 2, "componentType": 5126, "count": 3, "type": "VEC4"},
    {"bufferView": 3, "componentType": 5126, "count": 2, "type": "MAT4"},
    {"bufferView": 4, "componentType": 5126, "count": 2, "type": "SCALAR"},
    {"bufferView": 5, "componentType": 5126, "count": 2, "type": "VEC4"},
    {"bufferView": 6, "componentType": 5126, "count": 2, "type": "VEC3"}],
  "meshes": [{"primitives": [{"attributes":
    {"POSITION": 0, "JOINTS_0": 1, "WEIGHTS_0": 2}}]}],
  "nodes": [{"mesh": 0, "skin": 0, "translation": [9, 9, 9]},
    {"translation": [1, 0, 0]}, {"children": [1]}],
  "skins": [{"joints": [2, 1], "inverseBindMatrices": 3}],
  "animations": [{
    "channels": [
      {"sampler": 0, "target": {"node": 1, "path": "rotation"}},
      {"sampler": 1, "target": {"node": 2, "path": "translation"}},
      {"sampler": 1, "target": {"node": 0, "path": "weights"}}],
    "samplers": [{"input": 4, "output": 5},
      {"input": 4, "output": 6, "interpolation": "STEP"}]}]}"""

const SkinnedJson = """{"buffers": [{"byteLength": 288}],""" & SkinnedBody

proc save(name, content: string): Path {.raises.} =
  result = folder / path(name)
  writeFile(result, content)

proc glb(json, binary: string): string =
  let json = json & repeat(' ', (4 - json.len mod 4) mod 4)
  let binary = binary & repeat('\0', (4 - binary.len mod 4) mod 4)
  result = "glTF" & bytesOf([2'u32, uint32(28 + json.len + binary.len)]) &
    bytesOf([uint32(json.len)]) & "JSON" & json &
    bytesOf([uint32(binary.len)]) & "BIN\0" & binary

proc check(model: Model) =
  assert model.images.len == 1
  assert model.images[0] == bytesOf([0'u16, 1, 2])
  assert model.primitives.len == 2  # the line primitive is skipped
  let p = model.primitives[0]
  assert p.vertices.len == 3
  assert p.vertices[1].position.x == 1
  assert p.vertices[1].position.w == 1
  assert p.vertices[2].texcoord.y == 1
  assert p.indices == @[0'u32, 1, 2]
  # The child's translation is scaled by its parent.
  assert p.transform.m[3][2] == 10
  assert p.transform.m[0][0] == 2
  let m = p.material
  assert m.alphaMode == Mask
  assert m.doubleSided
  assert m.baseColor.y == 0.5
  assert m.metallic == 1  # the schema's default
  assert m.roughness == 0.25
  assert m.normalScale == 2
  assert m.images[Normal].get(-1) == 0
  assert m.images[Albedo].isNone
  # Its box is that of the placed triangle.
  let (low, high) = Model(primitives: @[p]).bounds
  assert low.z == 10
  assert high.x - low.x == 2
  # A primitive without a material or indices keeps the defaults.
  assert model.primitives[1].indices.len == 0
  assert model.primitives[1].material.alphaMode == Opaque
  assert model.primitives[1].vertices[0].tangent.w == 0

proc failure(name, content: string): string {.raises.} =
  ## The message of the load that must fail.
  let file = save(name, content)
  result = ""
  try:
    discard openModel(file)
  except ErrorCode:
    result = $SDL_GetError()

proc near(a, b: Vec3): bool = distance(a, b) < 1e-5

proc checkSkin(model: Model) =
  let p = model.primitives[0]
  assert p.skin.get(-1) == 0
  assert p.vertices[1].joints.x == 1
  assert p.vertices[2].weights.x == 0.5  # scaled to add up to 1
  let rig = model.rig
  assert rig.order == @[0, 2, 1]
  assert rig.nodes[1].parent == 2
  assert rig.firstJoint(0) == 0

  # At rest a skin leaves the mesh where it was bound.
  for joint in rig.jointTransforms(rig.worldTransforms):
    assert near(joint.transformPoint(vec3(1, 2, 3)), vec3(1, 2, 3))
  let (low, high) = model.bounds
  assert near(low, vec3(0, 0, 0))
  assert near(high, vec3(1, 1, 0))

  let wave = rig.animations[0]
  assert wave.duration == 2
  assert wave.channels.len == 2  # morph weights are left out
  # Halfway: an eighth of a turn about the joint at X = 1; STEP hasn't moved.
  let half = rig.jointTransforms(rig.worldTransforms(wave, 1))
  assert near(half[0].transformPoint(vec3(0, 0, 0)), vec3(0, 0, 0))
  assert near(half[1].transformPoint(vec3(2, 0, 0)),
    vec3(1.70710678, 0.70710678, 0))
  # Past the end the last keys hold: the child rises with its parent.
  let last = rig.jointTransforms(rig.worldTransforms(wave, 5))
  assert near(last[1].transformPoint(vec3(2, 0, 0)), vec3(1, 5, 0))

proc checkSpline() =
  # Flat tangents ease in and out, so a quarter of the way is 0.15625.
  let flat = vec4(0, 0, 0, 0)
  let rig = Rig(nodes: @[Node()], order: @[0])
  let slide = Animation(duration: 2, channels: @[Channel(node: 0,
    property: Translation, interpolation: CubicSpline, times: @[0'f32, 2],
    values: @[flat, flat, flat, flat, vec4(1, 0, 0, 0), flat])])
  assert near(rig.worldTransforms(slide, 0.5)[0].transformPoint(vec3(0, 0, 0)),
    vec3(0.15625, 0, 0))
  # Halfway to a quarter turn the spline's quaternion is shorter than 1.
  let turn = Animation(duration: 2, channels: @[Channel(node: 0,
    property: Rotation, interpolation: CubicSpline, times: @[0'f32, 2],
    values: @[flat, vec4(0, 0, 0, 1), flat,
      flat, vec4(0, 0, 0.70710678, 0.70710678), flat])])
  assert near(rig.worldTransforms(turn, 1)[0].transformPoint(vec3(1, 0, 0)),
    vec3(0.70710678, 0.70710678, 0))

proc main() {.raises.} =
  createDir(folder)
  check(openModel(save("uri.gltf", uriJson)))
  let glbJson = """{"buffers": [{"byteLength": 66}],""" & Body
  check(openModel(save("model.glb", glb(glbJson, triangle))))

  block tangents:
    let p = openModel(folder / path("uri.gltf")).primitives[0]
    # U grows along +X. The missing normal defaults to +Y.
    assert p.vertices[0].tangent.x == 1
    assert abs(p.vertices[0].tangent.w) == 1

  block skins:
    checkSkin(openModel(save("skin.glb", glb(SkinnedJson, skinned))))
    checkSpline()
    assert failure("joint.glb", glb(SkinnedJson.replace("\"joints\": [2, 1]",
      "\"joints\": [2]"), skinned)) ==
      "glTF: a vertex's joint is not in its skin"
    assert failure("binds.glb", glb(SkinnedJson.replace(
      "\"inverseBindMatrices\": 3", "\"inverseBindMatrices\": 2"),
      skinned)) == "glTF: a skin needs a matrix for each joint"
    assert failure("keys.glb", glb(SkinnedJson.replace(
      "\"input\": 4, \"output\": 5", "\"input\": 4, \"output\": 2"),
      skinned)) == "glTF: an animation's times and values don't match"
    assert failure("target.glb", glb(SkinnedJson.replace(
      "\"node\": 1, \"path\"", "\"node\": 7, \"path\""), skinned)) ==
      "glTF: no node 7"

  block failures:
    assert failure("json.gltf", "{").startsWith("glTF: ")
    assert "expected" in failure("shape.gltf", """{"nodes": 3}""")
    assert failure("cut.glb", glb(glbJson, triangle).substr(0, 200)) ==
      "glTF: truncated GLB chunk"
    assert failure("short.glb", glb(glbJson, "abcd")) ==
      "glTF: buffer is shorter than its byteLength"
    assert failure("count.gltf", uriJson.replace("\"count\": 3",
      "\"count\": 9223372036854775807")) == "glTF: accessor 0 is out of bounds"
    assert failure("stride.gltf", uriJson.replace("\"byteLength\": 36",
      "\"byteLength\": 36, \"byteStride\": 0")) ==
      "glTF: accessor 0 is out of bounds"
    assert failure("index.gltf", uriJson.replace(encode(triangle),
      encode(triangle.substr(0, 59) & bytesOf([0'u16, 1, 3])))) ==
      "glTF: vertex index 3 is out of range"
    assert failure("cycle.gltf",
      """{"nodes": [{"children": [1]}, {"children": [1]}]}""") ==
      "glTF: node 1 has two parents"
    assert failure("loop.gltf",
      """{"nodes": [{"children": [1]}, {"children": [0]}]}""") ==
      "glTF: a node is its own ancestor"
    assert failure("sparse.gltf", uriJson.replace("\"bufferView\": 1,",
      "\"bufferView\": 1, \"sparse\": {\"count\": 1},")) ==
      "glTF: accessor 1 is sparse or compressed, which is not supported"
    assert failure("mesh.gltf", """{"nodes": [{"mesh": 7}]}""") ==
      "glTF: no mesh 7"
    assert failure("image.gltf", uriJson.replace("\"source\": 0",
      "\"source\": 7")) == "glTF: no image 7"
    try:
      discard openModel(folder / path("missing.glb"))
      assert false
    except ErrorCode as e:
      assert e == IOError
      assert "missing.glb" in $SDL_GetError()

try:
  main()
except ErrorCode as e:
  quit("tgltf: " & $e & ": " & $SDL_GetError())
echo "ok"
