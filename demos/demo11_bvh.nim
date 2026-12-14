# Morton BVH Collision Detection Demo
# SDL3 + C port of Matthias Müller's Ten Minute Physics #24
#
# Top-down 2D wireframe view. Green boxes = no collision, Red = colliding.

import std/[syncio, strutils, algorithm]
import std/random as stdrandom
import kit
import kit/dd  # GAP: see docs/bugs/qualified-access-through-reexported-module.md

{.feature: "assumeSync".}

# -------------------------------------------------------------
# Constants

const
  BoxCount = 10000
  WorldSize = 100.0'f32
  MinBoxSize = 0.5'f32
  MaxBoxSize = 3.0'f32
  MaxSpeed = 0.3'f32

  WindowW = 1280
  WindowH = 720

when defined(release) or defined(danger):
  const BuildMode = "(release)"
else:
  const BuildMode = "(debug)"

# -------------------------------------------------------------
# Math helpers

proc frand(): float32 =
  # KIT's frand() is rand()/RAND_MAX; std/random's generator is used instead.
  result = float32(stdrandom.rand(1.0))

func fminf2(a, b: float32): float32 =
  result = if a < b: a else: b

func fmaxf2(a, b: float32): float32 =
  result = if a > b: a else: b

# KIT's fsignf is unused and not ported.

# -------------------------------------------------------------
# Morton code (30-bit, 10 bits per axis)

func expandBits(v: uint32): uint32 =
  var x = v
  x = (x * 0x00010001'u32) and 0xFF0000FF'u32
  x = (x * 0x00000101'u32) and 0x0F00F00F'u32
  x = (x * 0x00000011'u32) and 0xC30C30C3'u32
  x = (x * 0x00000005'u32) and 0x49249249'u32
  result = x

func morton3(x, y, z: float32): uint32 =
  # Normalise to [0, 1]
  var fx = (x + WorldSize * 0.5'f32) / WorldSize
  var fy = (y + WorldSize * 0.5'f32) / WorldSize
  var fz = (z + WorldSize * 0.5'f32) / WorldSize

  fx = fminf2(fmaxf2(fx, 0.0'f32), 1.0'f32)
  fy = fminf2(fmaxf2(fy, 0.0'f32), 1.0'f32)
  fz = fminf2(fmaxf2(fz, 0.0'f32), 1.0'f32)

  var xi = uint32(fx * 1023.0'f32)
  var yi = uint32(fy * 1023.0'f32)
  var zi = uint32(fz * 1023.0'f32)
  if xi > 1023'u32:
    xi = 1023'u32
  if yi > 1023'u32:
    yi = 1023'u32
  if zi > 1023'u32:
    zi = 1023'u32

  result = expandBits(xi) or (expandBits(yi) shl 1) or
    (expandBits(zi) shl 2)

# -------------------------------------------------------------
# AABB

type
  AABB = object
    minx, miny, minz, maxx, maxy, maxz: float32

func aabbIntersect(a, b: AABB): bool =
  result = a.minx <= b.maxx and a.maxx >= b.minx and
    a.miny <= b.maxy and a.maxy >= b.miny and
    a.minz <= b.maxz and a.maxz >= b.minz

func aabbMerge(a, b: AABB): AABB =
  result = AABB(
    minx: fminf2(a.minx, b.minx),
    miny: fminf2(a.miny, b.miny),
    minz: fminf2(a.minz, b.minz),
    maxx: fmaxf2(a.maxx, b.maxx),
    maxy: fmaxf2(a.maxy, b.maxy),
    maxz: fmaxf2(a.maxz, b.maxz))

# -------------------------------------------------------------
# Box

type
  Box = object
    px, py, pz: float32 # position (centre)
    vx, vy, vz: float32 # velocity
    w, h, d: float32 # half-extents
    colliding: int

proc boxInit(b: var Box) =
  b.w = (MinBoxSize + frand() * (MaxBoxSize - MinBoxSize)) * 0.5'f32
  b.h = (MinBoxSize + frand() * (MaxBoxSize - MinBoxSize)) * 0.5'f32
  b.d = (MinBoxSize + frand() * (MaxBoxSize - MinBoxSize)) * 0.5'f32

  b.px = (frand() - 0.5'f32) * WorldSize
  b.py = (frand() - 0.5'f32) * WorldSize
  b.pz = (frand() - 0.5'f32) * WorldSize

  b.vx = (frand() - 0.5'f32) * MaxSpeed * 2.0'f32
  b.vy = (frand() - 0.5'f32) * MaxSpeed * 2.0'f32
  b.vz = (frand() - 0.5'f32) * MaxSpeed * 2.0'f32

  b.colliding = 0

func boxAabb(b: Box): AABB =
  result = AABB(
    minx: b.px - b.w, maxx: b.px + b.w,
    miny: b.py - b.h, maxy: b.py + b.h,
    minz: b.pz - b.d, maxz: b.pz + b.d)

proc boxUpdate(b: var Box) =
  b.px += b.vx
  b.py += b.vy
  b.pz += b.vz

  var lim = WorldSize * 0.5'f32 - b.w
  if b.px > lim:
    b.vx = -abs(b.vx)
    b.px = lim
  if b.px < -lim:
    b.vx = abs(b.vx)
    b.px = -lim
  lim = WorldSize * 0.5'f32 - b.h
  if b.py > lim:
    b.vy = -abs(b.vy)
    b.py = lim
  if b.py < -lim:
    b.vy = abs(b.vy)
    b.py = -lim
  lim = WorldSize * 0.5'f32 - b.d
  if b.pz > lim:
    b.vz = -abs(b.vz)
    b.pz = lim
  if b.pz < -lim:
    b.vz = abs(b.vz)
    b.pz = -lim

  b.colliding = 0

# -------------------------------------------------------------
# BVH  (flat array, 2*N-1 nodes for N leaves)

type
  BVHNode = object
    aabb: AABB
    left, right: int # index into node array; -1 = leaf
    boxId: int # valid only for leaves

  SortItem = object
    id: int
    code: uint32

proc cmpSortItem(a, b: SortItem): int =
  if a.code < b.code:
    result = -1
  elif a.code > b.code:
    result = 1
  else:
    result = 0

# We build into a pre-allocated flat pool. Returns root index.
# pool must hold at least 2*n-1 entries.
proc bvhBuildRec(pool: var seq[BVHNode]; next: var int;
    list: seq[SortItem]; beginIdx, endIdx: int;
    boxes: seq[Box]): int =
  let idx = next
  inc next

  if beginIdx == endIdx:
    # Leaf
    let bid = list[beginIdx].id
    pool[idx].aabb = boxAabb(boxes[bid])
    pool[idx].left = -1
    pool[idx].right = -1
    pool[idx].boxId = bid
    result = idx
  else:
    let mid = (beginIdx + endIdx) div 2
    let l = bvhBuildRec(pool, next, list, beginIdx, mid, boxes)
    let r = bvhBuildRec(pool, next, list, mid + 1, endIdx, boxes)

    pool[idx].aabb = aabbMerge(pool[l].aabb, pool[r].aabb)
    pool[idx].left = l
    pool[idx].right = r
    pool[idx].boxId = -1
    result = idx

proc bvhBuild(pool: var seq[BVHNode]; scratch: var seq[SortItem];
    boxes: seq[Box]; n: int): int =
  for i in 0..<n:
    scratch[i].id = i
    scratch[i].code = morton3(boxes[i].px, boxes[i].py, boxes[i].pz)
  sort(scratch, cmpSortItem)
  var next = 0
  result = bvhBuildRec(pool, next, scratch, 0, n - 1, boxes)

# -------------------------------------------------------------
# Collision traversal

var gCheckCount = 0'i64

proc findCollisions(queryId: int; queryAabb: AABB;
    nodeIdx: int; pool: seq[BVHNode];
    boxes: seq[Box];
    collidingFlags: var seq[int]) =
  let node = pool[nodeIdx]

  if aabbIntersect(queryAabb, node.aabb):
    if node.left == -1:
      # Leaf
      inc gCheckCount
      if node.boxId != queryId:
        let other = boxAabb(boxes[node.boxId])
        if aabbIntersect(queryAabb, other):
          collidingFlags[queryId] = 1
          collidingFlags[node.boxId] = 1
    else:
      findCollisions(queryId, queryAabb, node.left, pool, boxes,
        collidingFlags)
      findCollisions(queryId, queryAabb, node.right, pool, boxes,
        collidingFlags)

# -------------------------------------------------------------
# HUD text via SDL_RenderDebugText (SDL3 built-in, no TTF needed)

proc hudLine(ren: nil ptr SDL_Renderer; x: int; y: var int; text: string) =
  var s = text
  discard SDL_RenderDebugText(ren, float32(x), float32(y), toCString(s))
  y += 16

# -------------------------------------------------------------
# Main

var boxes: seq[Box] = @[]

# BVH pool: 2*N - 1 nodes worst case
var bvhPoolSize = 0
var bvhPool: seq[BVHNode] = @[]
var scratch: seq[SortItem] = @[]
var collidingFlags: seq[int] = @[]

# Stats
var frameCount = 0'i64
var fps = 0
var collisionCount = 0
var buildMs = 0.0'f64
var checkMs = 0.0'f64
var renderMs = 0.0'f64
var bvhChecks = 0'i64
var fpsTick = 0'u64
var fpsFrames = 0'u64

proc demo(ev: Event) =
  if ev.init:
    # srand((unsigned)time(NULL)); (commented out in KIT)

    if not render.open(WindowW, WindowH, 0.85'f32, 0'u64):
      app.quit(-1)

    discard SDL_SetRenderVSync(render.handle(), 1'i32)

    # KIT bug: the context returned by dd_createContext is never stored or
    # destroyed.
    discard dd.createContext(render.handle())

    # Allocate boxes
    boxes = newSeq[Box](BoxCount)
    for i in 0..<BoxCount:
      boxInit(boxes[i])

    # BVH pool: 2*N - 1 nodes worst case
    bvhPoolSize = 2 * BoxCount
    bvhPool = newSeq[BVHNode](bvhPoolSize)
    scratch = newSeq[SortItem](BoxCount)
    collidingFlags = newSeq[int](BoxCount)

    fpsTick = SDL_GetTicks()

  let emitPtr = ev.emit
  if emitPtr != nil:
    if emitPtr.`type` == SDL_EVENT_QUIT:
      app.quit(0)

  if ev.tick > 0.0'f32:
    # ---- Update boxes ----
    for i in 0..<BoxCount:
      boxUpdate(boxes[i])
    zeroMem(addr collidingFlags[0], BoxCount * sizeof(int))

    # ---- Build BVH ----
    let t0 = SDL_GetTicksNS()
    let root = bvhBuild(bvhPool, scratch, boxes, BoxCount)
    let t1 = SDL_GetTicksNS()
    buildMs = float64(t1 - t0) * 1e-6'f64

    # ---- Collision detection ----
    gCheckCount = 0
    let t2 = SDL_GetTicksNS()
    for i in 0..<BoxCount:
      let qa = boxAabb(boxes[i])
      findCollisions(i, qa, root, bvhPool, boxes, collidingFlags)
    let t3 = SDL_GetTicksNS()
    checkMs = float64(t3 - t2) * 1e-6'f64
    bvhChecks = gCheckCount

    # Count collisions and propagate flag to boxes
    collisionCount = 0
    for i in 0..<BoxCount:
      boxes[i].colliding = collidingFlags[i]
      if collidingFlags[i] != 0:
        inc collisionCount

    # ---- FPS ----
    inc fpsFrames
    let now = SDL_GetTicks()
    if now - fpsTick >= 1000'u64:
      fps = int((fpsFrames * 1000'u64) div (now - fpsTick))
      fpsFrames = 0'u64
      fpsTick = now

    # ---- Render ----
    discard SDL_SetRenderDrawColor(render.handle(), 15'u8, 15'u8, 20'u8,
      255'u8)
    discard SDL_RenderClear(render.handle())

    # Draw boxes
    let t4 = SDL_GetTicksNS()
    var last = -1
    dd.beginFrame(float64(now) / 1e6'f64, WindowW, WindowH)
    for i in 0..<BoxCount:
      let sx = boxes[i].px - boxes[i].w
      let ex = boxes[i].px + boxes[i].w
      let sy = boxes[i].py - boxes[i].h
      let ey = boxes[i].py + boxes[i].h
      let sz = boxes[i].pz - boxes[i].d
      let ez = boxes[i].pz + boxes[i].d

      if boxes[i].colliding != last:
        last = boxes[i].colliding
        dd.color(if last != 0: dd.ddRed else: dd.ddGreen)
      dd.aabb(dd.dd3(sx, sy, sz), dd.dd3(ex, ey, ez))
    dd.endFrame()
    let t5 = SDL_GetTicksNS()
    renderMs = float64(t5 - t4) * 1e-6'f64

    # ---- HUD ----
    var hudBg = SDL_FRect(x: 2.0'f32, y: 2.0'f32, w: 190.0'f32, h: 145.0'f32)
    discard SDL_SetRenderDrawColor(render.handle(), 0'u8, 0'u8, 0'u8, 255'u8)
    discard SDL_RenderFillRect(render.handle(), addr hudBg)

    var buf = ""
    var hy = 10

    # MISSING BINDING: SDL_SetRenderDrawColorFloat
    # SDL_SetRenderDrawColorFloat(render.handle(), 0.9'f32, 0.9'f32, 1.0'f32,
    #   1.0'f32)
    hudLine(render.handle(), 8, hy, "Morton BVH " & BuildMode)

    # MISSING BINDING: SDL_SetRenderDrawColorFloat
    # SDL_SetRenderDrawColorFloat(render.handle(), 0.7'f32, 0.9'f32, 0.7'f32,
    #   1.0'f32)
    buf = &("Boxes      : ", BoxCount)
    hudLine(render.handle(), 8, hy, buf)

    buf = &("Collisions : ", collisionCount)
    hudLine(render.handle(), 8, hy, buf)

    buf = &("BVH build  : ", formatFloat(buildMs, ffDecimal, 2), " ms")
    hudLine(render.handle(), 8, hy, buf)

    buf = &("Col check  : ", formatFloat(checkMs, ffDecimal, 2), " ms")
    hudLine(render.handle(), 8, hy, buf)

    buf = &("Render : ", formatFloat(renderMs, ffDecimal, 2), " ms")
    hudLine(render.handle(), 8, hy, buf)

    buf = &("BVH checks : ", bvhChecks)
    hudLine(render.handle(), 8, hy, buf)

    buf = &("FPS        : ", fps)
    hudLine(render.handle(), 8, hy, buf)

    discard SDL_RenderPresent(render.handle())
    inc frameCount

  if ev.quit:
    boxes = @[]
    bvhPool = @[]
    scratch = @[]
    collidingFlags = @[]

app.main(demo, "11_bvh.c")
syncio.quit app.run()
