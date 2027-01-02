## Poses a tree of nodes with an animation, and the skins that follow it.
## Nothing here touches files or the GPU.

import std/[math, opt]
import kit/geometry

type
  Node* = object
    ## Where a node sits in its parent: scaled, then turned, then moved.
    parent*: int = -1  ## -1 for a root
    translation*: Vec3
    rotation*: Quat = Quat(x: 0, y: 0, z: 0, w: 1)
    scale*: Vec3 = Vec3(x: 1, y: 1, z: 1)
    matrix*: Opt[Mat4]  ## replaces the other three

  Skin* = object
    joints*: seq[int]          ## indices into `Rig.nodes`
    inverseBinds*: seq[Mat4]  ## from the mesh to each joint, as it was bound

  Property* {.pure.} = enum
    Translation, Rotation, Scale

  Interpolation* {.pure.} = enum
    Linear = "LINEAR", Step = "STEP", CubicSpline = "CUBICSPLINE"

  Channel* = object
    ## One property of one node over time.
    node*: int
    property*: Property
    interpolation*: Interpolation
    times*: seq[float32]  ## seconds, rising; never empty
    values*: seq[Vec4]    ## one for each time; `CubicSpline` has three: the
                          ## tangent going in, the value, the tangent going out

  Animation* = object
    duration*: float32  ## seconds
    channels*: seq[Channel]

  Rig* = object
    nodes*: seq[Node]
    order*: seq[int]  ## every node, parents before their children
    skins*: seq[Skin]
    animations*: seq[Animation]

func keyAt(times: seq[float32]; time: float32): int =
  ## The last key at or before `time`, or the first key.
  result = 0
  var after = times.len
  while after - result > 1:
    let middle = (result + after) div 2
    if times[middle] <= time: result = middle
    else: after = middle

proc toQuat(v: Vec4): Quat {.inline.} = quat(v.x, v.y, v.z, v.w)

proc toVec4(q: Quat): Vec4 {.inline.} = vec4(q.x, q.y, q.z, q.w)

proc sample(c: Channel; time: float32): Vec4 =
  ## The value at `time`; the first or last one outside the channel's times.
  let key = keyAt(c.times, time)
  let next = min(key + 1, c.times.len - 1)
  let span = c.times[next] - c.times[key]
  let share: float32 =
    if span > 0: clamp((time - c.times[key]) / span, 0, 1) else: 0
  case c.interpolation
  of Step:
    result = c.values[key]
  of Linear:
    if c.property == Rotation:
      result = toVec4(slerp(toQuat(c.values[key]), toQuat(c.values[next]),
        share))
    else:
      result = mix(c.values[key], c.values[next], share)
  of CubicSpline:
    let s2 = share * share
    let s3 = s2 * share
    result = c.values[key * 3 + 1] * (2 * s3 - 3 * s2 + 1) +
      c.values[key * 3 + 2] * ((s3 - 2 * s2 + share) * span) +
      c.values[next * 3 + 1] * (3 * s2 - 2 * s3) +
      c.values[next * 3] * ((s3 - s2) * span)

proc localTransform(node: Node): Mat4 =
  case node.matrix
  of Some(m): result = m
  of None:
    # Splines and keys stored as small integers give turns not quite 1 long.
    result = translation(node.translation) * mat4(normalize(node.rotation)) *
      scaling(node.scale)

proc worldTransforms(nodes: seq[Node]; order: seq[int]): seq[Mat4] =
  result = newSeq[Mat4](nodes.len)
  for i in order:
    let local = localTransform(nodes[i])
    let parent = nodes[i].parent
    result[i] = if parent < 0: local else: result[parent] * local

proc worldTransforms*(rig: Rig): seq[Mat4] =
  ## Every node's transform, by node index, as the file places them.
  result = worldTransforms(rig.nodes, rig.order)

proc worldTransforms*(rig: Rig; animation: Animation; time: float32):
    seq[Mat4] =
  ## Every node's transform, by node index, `time` seconds into `animation`.
  ## Nodes it does not move stay as the file places them.
  var nodes = rig.nodes
  for c in animation.channels:
    let value = c.sample(time)
    case c.property
    of Translation: nodes[c.node].translation = xyz(value)
    of Rotation: nodes[c.node].rotation = toQuat(value)
    of Scale: nodes[c.node].scale = xyz(value)
  result = worldTransforms(nodes, rig.order)

proc jointTransforms*(rig: Rig; world: seq[Mat4]): seq[Mat4] =
  ## What moves a skinned vertex with each joint: the joints of the first skin,
  ## then those of the next. `world` comes from `worldTransforms`.
  result = @[]
  for skin in rig.skins:
    for i, joint in skin.joints:
      result.add world[joint] * skin.inverseBinds[i]

func firstJoint*(rig: Rig; skin: int): int =
  ## Where the joints of `skin` start in `jointTransforms`.
  result = 0
  for i in 0..<skin:
    result += rig.skins[i].joints.len
