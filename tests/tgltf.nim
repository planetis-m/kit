## The glTF loader of demos/demo12_gltf.nim, on models built in memory.

import std/[assertions, base64, dirs, files, opt, paths, strutils, syncio]
import kit/sdl
import ../demos/pbr/gltf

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
