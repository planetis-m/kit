## Debug-draw core: math types, camera, colours, groups, depth fade, style,
## frame management, primitives, timed primitives, text and stats. Port of
## KIT's kits/kit.dd/dd3d.h (public API, math helpers and core implementation
## through the Hershey 3D labels). Gizmos live in `ddgizmo`.

{.feature: "assumeSync".}

import std/math
import kit/ffi/[sdl_core, sdl_video]

# -----------------------------------------------------------------------------
# Capacities and constants

const
  DdLineCapacity* = 65536   ## per-frame lines
  DdTimedCapacity* = 16384  ## persistent lines
  DdLabelCapacity* = 1024   ## per-frame labels
  DdTLabelCapacity* = 512   ## persistent labels
  DdLabelMaxLen* = 128      ## chars per label
  DdColorCapacity* = 128    ## number of stacked colors
  DdGroupCount* = 64        ## group slots

  DdPi*: float32 = 3.14159265358979
  DdTau*: float32 = 6.28318530717959

  DdStippleSparse*: uint8 = 0x88
  DdStippleDot*: uint8 = 0xAA
  DdStippleDash*: uint8 = 0xF0
  DdStippleDashDot*: uint8 = 0xE4
  DdStippleDashDot2*: uint8 = 0xF4
  DdStippleSolid*: uint8 = 0xFF

# -----------------------------------------------------------------------------
# Math types

type
  Vec2* {.plugin: "std/deps/avoidtemps".} = object
    x*, y*: float32
  Vec3* {.plugin: "std/deps/avoidtemps".} = object
    x*, y*, z*: float32
  Vec4* {.plugin: "std/deps/avoidtemps".} = object
    x*, y*, z*, w*: float32
  Mat4* = object
    m*: array[4, array[4, float32]]   # column-major

# -----------------------------------------------------------------------------
# Camera

type
  Camera* = object
    position*: Vec3
    target*: Vec3
    up*: Vec3
    fovY*: float32
    nearZ*: float32
    farZ*: float32

# -----------------------------------------------------------------------------
# Color helpers

type
  Rgba* = SDL_Color

proc rgb*(r, g, b: uint8): Rgba =
  result = Rgba(r: r, g: g, b: b, a: 255)

proc rgba*(r, g, b, a: uint8): Rgba =
  result = Rgba(r: r, g: g, b: b, a: a)

const
  DdBlack* = Rgba(r: 0, g: 0, b: 24, a: 255)
  DdBlue* = Rgba(r: 0, g: 51, b: 225, a: 255)
  DdRed* = Rgba(r: 140, g: 15, b: 0, a: 255)
  DdBrown1* = Rgba(r: 140, g: 15, b: 0, a: 255)
  DdBrown2* = Rgba(r: 216, g: 146, b: 1, a: 255)
  DdLime* = Rgba(r: 164, g: 233, b: 0, a: 255)
  DdGreen2* = Rgba(r: 164, g: 233, b: 0, a: 255)
  DdGreen* = Rgba(r: 16, g: 180, b: 20, a: 255)
  DdCyan* = Rgba(r: 0, g: 152, b: 196, a: 255)
  DdBlue2* = Rgba(r: 0, g: 152, b: 196, a: 255)
  DdWhite* = Rgba(r: 230, g: 230, b: 255, a: 255)
  DdGray* = Rgba(r: 230, g: 230, b: 255, a: 255)
  DdGray2* = Rgba(r: 145, g: 145, b: 145, a: 255)
  DdPurple* = Rgba(r: 120, g: 0, b: 200, a: 255)
  DdMagenta* = Rgba(r: 185, g: 0, b: 83, a: 255)
  DdOrange* = Rgba(r: 240, g: 75, b: 0, a: 255)
  DdYellow* = Rgba(r: 243, g: 232, b: 1, a: 255)
  DdTurquoise* = Rgba(r: 0, g: 232, b: 145, a: 255)
  DdCyan2* = Rgba(r: 0, g: 200, b: 255, a: 255)
  DdWhite2* = Rgba(r: 255, g: 255, b: 200, a: 255)
  DdYellow2* = Rgba(r: 255, g: 255, b: 200, a: 255)

# -----------------------------------------------------------------------------
# Depth fade and style

type
  DepthFade* = object
    enabled*: bool
    fadeNear*: float32
    fadeFar*: float32
    minAlpha*: uint8

  Style* = object
    thickness*: float32 = 1         ## screen pixels; below 0.5 means 1
    stipple*: uint8 = DdStippleSolid  ## 8-bit dash pattern; 0 means solid
    stipplePx*: uint8 = 16          ## pixels per pattern period; 0 means 16
    stippleSpeed*: float32 = 0      ## pattern bits per second; negative reverses

# -----------------------------------------------------------------------------
# Internal types

type
  GroupId* = range[0..63]

const
  DdGroupAll*: set[GroupId] = {GroupId(0)..GroupId(63)}

type
  Line* = object
    a*, b*: Vec3
    color*: Rgba
    group*: GroupId
    noCull*: bool
    thickness*: float32
    stipple*: uint8
    stipplePx*: uint8
    stippleSpeed*: float32
    expire*: float64

  Label* = object
    pos*: Vec3
    color*: Rgba
    group*: GroupId
    expire*: float64
    text*: array[DdLabelMaxLen, char]

  Stats* = object
    linesSubmitted*: int
    linesDrawn*: int
    linesClipped*: int
    linesCulled*: int
    timedLinesActive*: int
    labelsDrawn*: int

  Context* = object
    ddColors*: array[DdColorCapacity, Rgba]
    ddColorInuse*: ptr Rgba
    renderer*: nil ptr SDL_Renderer
    vpW*, vpH*: int
    cam*: Camera
    view*, proj*, vp*: Mat4
    lines*: ptr UncheckedArray[Line]
    lineCount*: int
    timed*: ptr UncheckedArray[Line]
    timedCount*: int
    timedCap*: int
    labels*: ptr UncheckedArray[Label]
    labelCount*: int
    tlabels*: ptr UncheckedArray[Label]
    tlabelCount*: int
    tlabelCap*: int
    now*, prevNow*: float64
    stipplePhase*: float32
    curGroup*: GroupId
    groupMask*: set[GroupId]
    depthFade*: DepthFade
    curStyle*: Style
    stats*: Stats

var ctx*: unchecked ptr Context = nil

# -----------------------------------------------------------------------------
# Math helpers

proc vec3*(x, y, z: float32): Vec3 {.inline.} =
  result = Vec3(x: x, y: y, z: z)

proc `+=`*(a: var Vec3; b: Vec3) {.inline.} =
  a.x += b.x
  a.y += b.y
  a.z += b.z

proc `-=`*(a: var Vec3; b: Vec3) {.inline.} =
  a.x -= b.x
  a.y -= b.y
  a.z -= b.z

proc `*=`*(a: var Vec3; s: float32) {.inline.} =
  a.x *= s
  a.y *= s
  a.z *= s

proc `/=`*(a: var Vec3; s: float32) {.inline.} =
  a.x /= s
  a.y /= s
  a.z /= s

proc `+`*(a, b: Vec3): Vec3 {.inline.} =
  result = a
  result += b

proc `-`*(a, b: Vec3): Vec3 {.inline.} =
  result = a
  result -= b

proc `*`*(a: Vec3; s: float32): Vec3 {.inline.} =
  result = a
  result *= s

proc `*`*(s: float32; a: Vec3): Vec3 {.inline.} =
  result = a
  result *= s

proc `/`*(a: Vec3; s: float32): Vec3 {.inline.} =
  result = a
  result /= s

proc `-`*(a: Vec3): Vec3 {.inline.} =
  result = Vec3(x: -a.x, y: -a.y, z: -a.z)

proc `+=`*(a: var Vec4; b: Vec4) {.inline.} =
  a.x += b.x
  a.y += b.y
  a.z += b.z
  a.w += b.w

proc `-=`*(a: var Vec4; b: Vec4) {.inline.} =
  a.x -= b.x
  a.y -= b.y
  a.z -= b.z
  a.w -= b.w

proc `*=`*(a: var Vec4; s: float32) {.inline.} =
  a.x *= s
  a.y *= s
  a.z *= s
  a.w *= s

proc `+`*(a, b: Vec4): Vec4 {.inline.} =
  result = a
  result += b

proc `-`*(a, b: Vec4): Vec4 {.inline.} =
  result = a
  result -= b

proc `*`*(a: Vec4; s: float32): Vec4 {.inline.} =
  result = a
  result *= s

proc `*`*(s: float32; a: Vec4): Vec4 {.inline.} =
  result = a
  result *= s

proc dot*(a, b: Vec3): float32 {.inline.} =
  result = a.x * b.x + a.y * b.y + a.z * b.z

proc length*(a: Vec3): float32 {.inline.} =
  result = sqrt(dot(a, a))

proc cross*(a, b: Vec3): Vec3 {.inline.} =
  result = Vec3(
    x: a.y * b.z - a.z * b.y,
    y: a.z * b.x - a.x * b.z,
    z: a.x * b.y - a.y * b.x)

proc normalize*(a: Vec3): Vec3 {.inline.} =
  result = a / length(a)

proc safeNormalize*(v, fallback: Vec3; threshold: float32): Vec3 {.inline.} =
  let l = length(v)
  if l < threshold:
    result = fallback
  else:
    result = v / l

proc zeroMat4(): Mat4 =
  result = Mat4(m: default(array[4, array[4, float32]]))

const Mat4Identity* = Mat4(m: [[1'f32, 0, 0, 0], [0, 1, 0, 0],
  [0, 0, 1, 0], [0, 0, 0, 1]])

proc `*`*(m: Mat4; v: Vec4): Vec4 {.inline.} =
  result = Vec4(
    x: m.m[0][0] * v.x + m.m[1][0] * v.y + m.m[2][0] * v.z + m.m[3][0] * v.w,
    y: m.m[0][1] * v.x + m.m[1][1] * v.y + m.m[2][1] * v.z + m.m[3][1] * v.w,
    z: m.m[0][2] * v.x + m.m[1][2] * v.y + m.m[2][2] * v.z + m.m[3][2] * v.w,
    w: m.m[0][3] * v.x + m.m[1][3] * v.y + m.m[2][3] * v.z + m.m[3][3] * v.w)

proc `*`*(a, b: Mat4): Mat4 {.inline.} =
  var r = zeroMat4()
  for c in 0..<4:
    for row in 0..<4:
      for k in 0..<4:
        r.m[c][row] += a.m[k][row] * b.m[c][k]
  result = r

proc lookAt*(eye, target, up: Vec3): Mat4 =
  let f = safeNormalize(target - eye, vec3(0, 1, 0), 1e-8)
  let r = safeNormalize(cross(f, up), vec3(0, 1, 0), 1e-8)
  let u = cross(r, f)
  var m = zeroMat4()
  m.m[0][0] = r.x
  m.m[1][0] = r.y
  m.m[2][0] = r.z
  m.m[0][1] = u.x
  m.m[1][1] = u.y
  m.m[2][1] = u.z
  m.m[0][2] = -f.x
  m.m[1][2] = -f.y
  m.m[2][2] = -f.z
  m.m[3][0] = -dot(r, eye)
  m.m[3][1] = -dot(u, eye)
  m.m[3][2] = dot(f, eye)
  m.m[3][3] = 1
  result = m

proc perspective*(fovYDeg, aspect, nearZ, farZ: float32): Mat4 =
  let f = 1 / tan(fovYDeg * (3.14159265'f32 / 180) * 0.5)
  var m = zeroMat4()
  m.m[0][0] = f / aspect
  m.m[1][1] = f
  m.m[2][2] = (farZ + nearZ) / (nearZ - farZ)
  m.m[2][3] = -1
  m.m[3][2] = (2 * farZ * nearZ) / (nearZ - farZ)
  result = m

# -----------------------------------------------------------------------------
# Create / destroy

proc createContext*(renderer: nil ptr SDL_Renderer): nil ptr Context =
  let rawCtx = alloc0(sizeof(Context))
  if rawCtx == nil:
    result = nil
  else:
    let c = cast[ptr Context](rawCtx)
    c.renderer = renderer
    let rawLines = alloc0(sizeof(Line) * DdLineCapacity)
    let rawTimed = alloc0(sizeof(Line) * DdTimedCapacity)
    let rawLabels = alloc0(sizeof(Label) * DdLabelCapacity)
    let rawTlabels = alloc0(sizeof(Label) * DdTLabelCapacity)
    if rawLines == nil or rawTimed == nil or rawLabels == nil or
        rawTlabels == nil:
      if rawLines != nil:
        dealloc(rawLines)
      if rawTimed != nil:
        dealloc(rawTimed)
      if rawLabels != nil:
        dealloc(rawLabels)
      if rawTlabels != nil:
        dealloc(rawTlabels)
      dealloc(rawCtx)
      result = nil
    else:
      c.lines = cast[ptr UncheckedArray[Line]](rawLines)
      c.timed = cast[ptr UncheckedArray[Line]](rawTimed)
      c.labels = cast[ptr UncheckedArray[Label]](rawLabels)
      c.tlabels = cast[ptr UncheckedArray[Label]](rawTlabels)
      c.timedCap = DdTimedCapacity
      c.tlabelCap = DdTLabelCapacity
      c.groupMask = DdGroupAll
      c.curGroup = 0
      c.curStyle = Style()
      c.depthFade.enabled = false
      c.depthFade.fadeNear = 5
      c.depthFade.fadeFar = 200
      c.depthFade.minAlpha = 30
      c.cam.position = vec3(5, 4, 5)
      c.cam.target = vec3(0, 0, 0)
      c.cam.up = vec3(0, 1, 0)
      c.cam.fovY = 60
      c.cam.nearZ = 0.1
      c.cam.farZ = 1000
      c.view = lookAt(c.cam.position, c.cam.target, c.cam.up)
      c.proj = perspective(c.cam.fovY, 1, c.cam.nearZ, c.cam.farZ)
      c.vp = c.proj * c.view
      c.ddColors[0] = DdWhite
      c.ddColorInuse = addr c.ddColors[0]
      ctx = c
      result = c

proc destroyContext*(context: nil ptr Context) =
  if context != nil:
    let c = cast[ptr Context](context)
    dealloc(cast[pointer](c.lines))
    dealloc(cast[pointer](c.timed))
    dealloc(cast[pointer](c.labels))
    dealloc(cast[pointer](c.tlabels))
    # KIT leaves dd_ctx dangling after freeing the context; clear it when the
    # active context is destroyed so later calls do not read freed memory.
    if cast[uint](ctx) == cast[uint](context):
      ctx = nil
    dealloc(cast[pointer](c))

# -----------------------------------------------------------------------------
# Camera / viewport

proc setCamera*(cam: Camera) =
  let ratio = float32(ctx.vpW) /
    float32(ctx.vpH + (if ctx.vpH == 0: 1 else: 0))
  ctx.cam = cam
  ctx.view = lookAt(cam.position, cam.target, cam.up)
  ctx.proj = perspective(cam.fovY, ratio, cam.nearZ, cam.farZ)
  ctx.vp = ctx.proj * ctx.view

proc setViewport*(w, h: int) =
  let ratio = float32(w) / float32(h + (if h == 0: 1 else: 0))
  ctx.vpW = w
  ctx.vpH = h
  ctx.proj = perspective(ctx.cam.fovY, ratio, ctx.cam.nearZ, ctx.cam.farZ)
  ctx.vp = ctx.proj * ctx.view

proc getViewport*(): tuple[w, h: int] =
  result = (ctx.vpW, ctx.vpH)

# -----------------------------------------------------------------------------
# Groups

proc setGroup*(groupId: GroupId) =
  ctx.curGroup = groupId

proc setGroupVisible*(groupId: GroupId; visible: bool) =
  if visible:
    ctx.groupMask.incl groupId
  else:
    ctx.groupMask.excl groupId

proc setAllGroupsVisible*(visible: bool) =
  if visible:
    ctx.groupMask = DdGroupAll
  else:
    ctx.groupMask = {}

# -----------------------------------------------------------------------------
# Style

proc setStyle*(style: Style) =
  ## Values that would draw nothing or divide by zero are clamped, as KIT
  ## does.
  var s = style
  if s.thickness < 0.5:
    s.thickness = 1
  if s.stipplePx == 0:
    s.stipplePx = 16
  if s.stipple == 0:
    s.stipple = DdStippleSolid
  ctx.curStyle = s

proc resetStyle*() =
  ctx.curStyle = Style()

proc color*(c: Rgba) =
  ctx.ddColorInuse[] = c

proc pushColor*(c: Rgba) =
  let base = cast[uint](addr ctx.ddColors[0])
  let cur = cast[uint](ctx.ddColorInuse)
  let idx = int((cur - base) div uint(sizeof(Rgba)))
  if idx < DdColorCapacity - 1:
    ctx.ddColorInuse = addr ctx.ddColors[idx + 1]
    ctx.ddColorInuse[] = c
  else:
    # KIT advances past the end of the stack at capacity; the port keeps the
    # last slot.
    ctx.ddColorInuse[] = c

proc popColors*(num: int) =
  var n = num
  while n > 0:
    let base = cast[uint](addr ctx.ddColors[0])
    let cur = cast[uint](ctx.ddColorInuse)
    if cur > base:
      let idx = int((cur - base) div uint(sizeof(Rgba)))
      ctx.ddColorInuse = addr ctx.ddColors[idx - 1]
    dec n

# -----------------------------------------------------------------------------
# Depth fade

proc setDepthFade*(settings: DepthFade) =
  ctx.depthFade = settings

proc enableDepthFade*(enable: bool) =
  ctx.depthFade.enabled = enable

# -----------------------------------------------------------------------------
# Frame

proc beginFrame*(nowSeconds: float64; width, height: int) =
  ctx.vpW = width
  ctx.vpH = height
  let dt = if ctx.prevNow > 0: nowSeconds - ctx.prevNow else: 0
  ctx.prevNow = nowSeconds
  ctx.now = nowSeconds
  ctx.lineCount = 0
  ctx.labelCount = 0
  ctx.stipplePhase += float32(dt * 8)
  ctx.stipplePhase = ctx.stipplePhase mod 8
  ctx.stats = default(Stats)

# -----------------------------------------------------------------------------
# Projection helpers

proc project*(p: Vec3): Vec4 =
  let v = Vec4(x: p.x, y: p.y, z: p.z, w: 1)
  result = ctx.vp * v

proc ndcToScreen*(nx, ny: float32): Vec2 =
  result = Vec2(
    x: (nx * 0.5 + 0.5) * float32(ctx.vpW),
    y: (1 - (ny * 0.5 + 0.5)) * float32(ctx.vpH))

proc clipPlane(a, b: var Vec4; da, db: float32): bool =
  result = true
  if da < 0 and db < 0:
    result = false
  elif da < 0:
    let t = da / (da - db)
    a += t * (b - a)
  elif db < 0:
    let t = da / (da - db)
    b = a + t * (b - a)

proc clipLine(a, b: var Vec4): bool =
  result = clipPlane(a, b, a.w - 1e-4, b.w - 1e-4) and
    clipPlane(a, b, a.w - a.z, b.w - b.z) and
    clipPlane(a, b, a.x + a.w, b.x + b.w) and
    clipPlane(a, b, a.w - a.x, b.w - b.x) and
    clipPlane(a, b, a.y + a.w, b.y + b.w) and
    clipPlane(a, b, a.w - a.y, b.w - b.y)

proc inFrustum(x, y: float32): bool =
  result = x >= -1.05 and x <= 1.05 and
    y >= -1.05 and y <= 1.05

proc segmentVisible(ax, ay, bx, by: float32): bool =
  result = true
  if not (inFrustum(ax, ay) or inFrustum(bx, by)):
    let dx = bx - ax
    let dy = by - ay
    var t0: float32 = 0
    var t1: float32 = 1
    let p: array[4, float32] = [-dx, dx, -dy, dy]
    let q: array[4, float32] = [
      ax - (-1.05), 1.05 - ax,
      ay - (-1.05), 1.05 - ay]
    var i = 0
    while i < 4 and result:
      if abs(p[i]) < 1e-10:
        if q[i] < 0:
          result = false
      else:
        let r = q[i] / p[i]
        if p[i] < 0:
          if r > t0:
            t0 = r
        else:
          if r < t1:
            t1 = r
      if t0 > t1:
        result = false
      inc i

proc depth(p: Vec3): float32 =
  let fwd = safeNormalize(ctx.cam.target - ctx.cam.position,
    vec3(0, 1, 0), 1e-8)
  result = dot(p - ctx.cam.position, fwd)

proc fade(c: Rgba; a, b: Vec3): Rgba =
  result = c
  if ctx.depthFade.enabled:
    let mid = 0.5 * (a + b)
    let d = depth(mid)
    let n = ctx.depthFade.fadeNear
    let f = ctx.depthFade.fadeFar
    var t = (d - n) / (f - n)
    if t < 0:
      t = 0
    if t > 1:
      t = 1
    let minA = float32(ctx.depthFade.minAlpha) / 255
    let scale = 1 - t * (1 - minA)
    result.a = uint8(float32(c.a) * scale)

# -----------------------------------------------------------------------------
# Rendering

proc renderThick(r: nil ptr SDL_Renderer; ax, ay, bx, by, half: float32) =
  let dx = bx - ax
  let dy = by - ay
  let len = sqrt(dx * dx + dy * dy)
  if len >= 0.5:
    let px = -dy / len * half
    let py = dx / len * half
    var cr: uint8 = 0
    var cg: uint8 = 0
    var cb: uint8 = 0
    var ca: uint8 = 0
    discard SDL_GetRenderDrawColor(r, addr cr, addr cg, addr cb, addr ca)
    let fc = SDL_FColor(r: float32(cr) / 255,
      g: float32(cg) / 255,
      b: float32(cb) / 255,
      a: float32(ca) / 255)
    var verts: array[4, SDL_Vertex] = default(array[4, SDL_Vertex])
    verts[0].position.x = ax + px
    verts[0].position.y = ay + py
    verts[1].position.x = ax - px
    verts[1].position.y = ay - py
    verts[2].position.x = bx + px
    verts[2].position.y = by + py
    verts[3].position.x = bx - px
    verts[3].position.y = by - py
    verts[0].color = fc
    verts[1].color = fc
    verts[2].color = fc
    verts[3].color = fc
    verts[0].tex_coord.x = 0
    verts[0].tex_coord.y = 0
    verts[1].tex_coord.x = 0
    verts[1].tex_coord.y = 0
    verts[2].tex_coord.x = 0
    verts[2].tex_coord.y = 0
    verts[3].tex_coord.x = 0
    verts[3].tex_coord.y = 0
    var indices: array[6, cint] = [0, 1, 2, 1, 3, 2]
    discard SDL_RenderGeometry(r, nil, addr verts[0], 4,
      addr indices[0], 6)

proc renderStipple(r: nil ptr SDL_Renderer; ax, ay, bx, by,
    thickness: float32; pattern, period: uint8; offsetIn: int) =
  let dx = bx - ax
  let dy = by - ay
  let len = sqrt(dx * dx + dy * dy)
  if len >= 0.5:
    let offset = offsetIn and 7
    let pat = uint8((uint32(pattern) shl uint32(offset)) or
      (uint32(pattern) shr uint32(8 - offset)))
    let ux = dx / len
    let uy = dy / len
    let half = thickness * 0.5
    let step = float32(period) / 8
    var t: float32 = 0
    while t < len:
      let segStart = t
      let bitOffset = t / step
      let bitIdx = int(bitOffset) and 7
      let on = ((uint32(pat) shr uint32(7 - bitIdx)) and 1) != 0
      let nextBoundary = (floor(bitOffset) + 1) * step
      let segEnd = if nextBoundary < len: nextBoundary else: len
      if on:
        let sax = ax + ux * segStart
        let say = ay + uy * segStart
        let sbx = ax + ux * segEnd
        let sby = ay + uy * segEnd
        if thickness <= 1.5:
          discard SDL_RenderLine(r, sax, say, sbx, sby)
        else:
          renderThick(r, sax, say, sbx, sby, half)
      t = segEnd
      if t >= len:
        break

proc renderLine(l: Line) =
  if l.group in ctx.groupMask:
    let c = fade(l.color, l.a, l.b)
    if c.a != 0:
      var ca = project(l.a)
      var cb = project(l.b)
      if not clipLine(ca, cb):
        ctx.stats.linesCulled += 1
      else:
        let nax = ca.x / ca.w
        let nay = ca.y / ca.w
        let nbx = cb.x / cb.w
        let nby = cb.y / cb.w
        if not segmentVisible(nax, nay, nbx, nby):
          ctx.stats.linesClipped += 1
        else:
          let sa = ndcToScreen(nax, nay)
          let sb = ndcToScreen(nbx, nby)
          discard SDL_SetRenderDrawColor(ctx.renderer, c.r, c.g, c.b, c.a)
          let solid = l.stipple == DdStippleSolid
          let hairline = l.thickness <= 1.5
          if solid and hairline:
            discard SDL_RenderLine(ctx.renderer, sa.x, sa.y, sb.x, sb.y)
          elif solid:
            renderThick(ctx.renderer, sa.x, sa.y, sb.x, sb.y,
              l.thickness * 0.5)
          else:
            let phase = ctx.stipplePhase * (l.stippleSpeed / 8)
            var offset = int(floor(phase)) and 7
            if l.stippleSpeed < 0:
              offset = (8 - offset) and 7
            renderStipple(ctx.renderer, sa.x, sa.y, sb.x, sb.y,
              l.thickness, l.stipple, l.stipplePx, offset)
          ctx.stats.linesDrawn += 1

proc renderLabel(lb: Label) =
  if lb.group in ctx.groupMask:
    let clip = project(lb.pos)
    if clip.w > 0.001:
      let nx = clip.x / clip.w
      let ny = clip.y / clip.w
      if inFrustum(nx, ny):
        let sp = ndcToScreen(nx, ny)
        var c = lb.color
        if ctx.depthFade.enabled:
          let d = depth(lb.pos)
          var t = (d - ctx.depthFade.fadeNear) /
            (ctx.depthFade.fadeFar - ctx.depthFade.fadeNear)
          if t < 0:
            t = 0
          elif t > 1:
            t = 1
          let minA = float32(ctx.depthFade.minAlpha) / 255
          c.a = uint8(float32(c.a) * (1 - t * (1 - minA)))
        if c.a != 0:
          discard SDL_SetRenderDrawColor(ctx.renderer, c.r, c.g, c.b, c.a)
          discard SDL_RenderDebugText(ctx.renderer, sp.x, sp.y,
            cast[cstring](addr lb.text[0]))
          ctx.stats.labelsDrawn += 1

proc endFrame*() =
  ctx.stats.linesSubmitted = ctx.lineCount
  for i in 0..<ctx.lineCount:
    let l = ctx.lines[i]
    renderLine(l)

  var alive = 0
  var i = 0
  while i < ctx.timedCount:
    let l = ctx.timed[i]
    if l.expire > ctx.now:
      renderLine(l)
      if i != alive:
        ctx.timed[alive] = l
      inc alive
    inc i
  ctx.timedCount = alive
  ctx.stats.timedLinesActive = alive

  for i in 0..<ctx.labelCount:
    renderLabel(ctx.labels[i])

  # KIT renders timed labels without depth fade or the alpha==0 check; the
  # port uses the same label path as per-frame labels.
  var talive = 0
  for i in 0..<ctx.tlabelCount:
    let lb = ctx.tlabels[i]
    if lb.expire > ctx.now:
      if ctx.labelCount < DdLabelCapacity:
        renderLabel(lb)
      if i != talive:
        ctx.tlabels[talive] = lb
      inc talive
  ctx.tlabelCount = talive

# -----------------------------------------------------------------------------
# Stats

# -----------------------------------------------------------------------------
# Internal push helpers

proc push*(a, b: Vec3) =
  if ctx.lineCount < DdLineCapacity:
    let l = addr ctx.lines[ctx.lineCount]
    inc ctx.lineCount
    l.a = a
    l.b = b
    l.color = ctx.ddColorInuse[]
    l.group = ctx.curGroup
    l.noCull = false
    l.thickness = ctx.curStyle.thickness
    l.stipple = ctx.curStyle.stipple
    l.stipplePx = ctx.curStyle.stipplePx
    l.stippleSpeed = ctx.curStyle.stippleSpeed
    l.expire = 0

proc pushNc*(a, b: Vec3) =
  if ctx.lineCount < DdLineCapacity:
    let l = addr ctx.lines[ctx.lineCount]
    inc ctx.lineCount
    l.a = a
    l.b = b
    l.color = ctx.ddColorInuse[]
    l.group = ctx.curGroup
    l.noCull = true
    l.thickness = ctx.curStyle.thickness
    l.stipple = ctx.curStyle.stipple
    l.stipplePx = ctx.curStyle.stipplePx
    l.stippleSpeed = ctx.curStyle.stippleSpeed
    l.expire = 0

proc pushTimed*(a, b: Vec3; lifetimeSeconds: float32) =
  if ctx.timedCount < ctx.timedCap:
    let l = addr ctx.timed[ctx.timedCount]
    inc ctx.timedCount
    l.a = a
    l.b = b
    l.color = ctx.ddColorInuse[]
    l.group = ctx.curGroup
    l.noCull = false
    l.thickness = ctx.curStyle.thickness
    l.stipple = ctx.curStyle.stipple
    l.stipplePx = ctx.curStyle.stipplePx
    l.stippleSpeed = ctx.curStyle.stippleSpeed
    l.expire = ctx.now + float64(lifetimeSeconds)

proc setLabelText(lb: ptr Label; s: string) =
  var i = 0
  while i < DdLabelMaxLen - 1 and i < s.len:
    lb.text[i] = s[i]
    inc i
  lb.text[i] = '\0'

proc pushLabel*(pos: Vec3; expire: float64; text: string) =
  if expire > 0:
    if ctx.tlabelCount < ctx.tlabelCap:
      let lb = addr ctx.tlabels[ctx.tlabelCount]
      inc ctx.tlabelCount
      lb.pos = pos
      lb.color = ctx.ddColorInuse[]
      lb.group = ctx.curGroup
      lb.expire = expire
      setLabelText(lb, text)
  else:
    if ctx.labelCount < DdLabelCapacity:
      let lb = addr ctx.labels[ctx.labelCount]
      inc ctx.labelCount
      lb.pos = pos
      lb.color = ctx.ddColorInuse[]
      lb.group = ctx.curGroup
      lb.expire = 0
      setLabelText(lb, text)

proc migrateToTimed(base: int; expire: float64) =
  var i = base
  while i < ctx.lineCount:
    var l = ctx.lines[i]
    l.expire = expire
    if ctx.timedCount < ctx.timedCap:
      ctx.timed[ctx.timedCount] = l
      inc ctx.timedCount
    inc i
  ctx.lineCount = base

# -----------------------------------------------------------------------------
# Timed control

proc clearTimed*() =
  ctx.timedCount = 0
  ctx.tlabelCount = 0

# -----------------------------------------------------------------------------
# Primitives

proc line*(a, b: Vec3) =
  push(a, b)

proc point*(p: Vec3; size: float32) =
  let s = size * 0.25
  let h = s * 0.5
  push(vec3(p.x - h, p.y, p.z), vec3(p.x + h, p.y, p.z))
  push(vec3(p.x, p.y - h, p.z), vec3(p.x, p.y + h, p.z))
  push(vec3(p.x, p.y, p.z - h), vec3(p.x, p.y, p.z + h))

proc aabb*(mn, mx: Vec3) =
  push(vec3(mn.x, mn.y, mn.z), vec3(mx.x, mn.y, mn.z))
  push(vec3(mx.x, mn.y, mn.z), vec3(mx.x, mn.y, mx.z))
  push(vec3(mx.x, mn.y, mx.z), vec3(mn.x, mn.y, mx.z))
  push(vec3(mn.x, mn.y, mx.z), vec3(mn.x, mn.y, mn.z))
  push(vec3(mn.x, mx.y, mn.z), vec3(mx.x, mx.y, mn.z))
  push(vec3(mx.x, mx.y, mn.z), vec3(mx.x, mx.y, mx.z))
  push(vec3(mx.x, mx.y, mx.z), vec3(mn.x, mx.y, mx.z))
  push(vec3(mn.x, mx.y, mx.z), vec3(mn.x, mx.y, mn.z))
  push(vec3(mn.x, mn.y, mn.z), vec3(mn.x, mx.y, mn.z))
  push(vec3(mx.x, mn.y, mn.z), vec3(mx.x, mx.y, mn.z))
  push(vec3(mx.x, mn.y, mx.z), vec3(mx.x, mx.y, mx.z))
  push(vec3(mn.x, mn.y, mx.z), vec3(mn.x, mx.y, mx.z))

proc box*(center, half: Vec3) =
  aabb(center - half, center + half)

proc obb*(center, axisX, axisY, axisZ: Vec3) =
  var corners: array[8, Vec3] = default(array[8, Vec3])
  for i in 0..<8:
    let sx: float32 = if (i and 1) != 0: 1 else: -1
    let sy: float32 = if (i and 2) != 0: 1 else: -1
    let sz: float32 = if (i and 4) != 0: 1 else: -1
    corners[i] = center + (axisX * sx + axisY * sy + axisZ * sz)
  let edges: array[12, array[2, int]] = [
    [0, 1], [2, 3], [4, 5], [6, 7],
    [0, 2], [1, 3], [4, 6], [5, 7],
    [0, 4], [1, 5], [2, 6], [3, 7]]
  for e in 0..<12:
    push(corners[edges[e][0]], corners[edges[e][1]])

proc triangle*(a, b, c: Vec3) =
  push(a, b)
  push(b, c)
  push(c, a)

proc ring(ctr, right, up: Vec3; r: float32; segs: int) =
  var prev = ctr + right * r
  var i = 1
  while i <= segs:
    let t = float32(i) / float32(segs) * DdTau
    let cur = ctr + (right * (cos(t) * r) + up * (sin(t) * r))
    push(prev, cur)
    prev = cur
    inc i

proc silhouette(ctr: Vec3; r: float32; segs: int) =
  let cam = ctx.cam.position
  let to = ctr - cam
  let d = length(to)
  if d > r:
    let vd = to * (1 / d)
    let dp = r * r / d
    let rp = r * sqrt(1 - (r / d) * (r / d))
    let sc = cam + vd * (d - dp)
    let wu = if abs(vd.y) < 0.99: vec3(0, 1, 0)
      else: vec3(1, 0, 0)
    let rt = normalize(cross(wu, vd))
    let up = cross(vd, rt)
    ring(sc, rt, up, rp, segs)

proc silhouetteHalf(pole: Vec3; r: float32; outAx: Vec3; segs: int) =
  let cam = ctx.cam.position
  let to = pole - cam
  let d = length(to)
  if d > r:
    let vd = to * (1 / d)
    let dp = r * r / d
    var rp = r * sqrt(1 - (r / d) * (r / d))
    var sc = cam + vd * (d - dp)
    let pen = -dot(sc - pole, outAx)
    if pen > 0:
      sc = sc + outAx * pen
      rp = r
    let wu = if abs(vd.y) < 0.99: vec3(0, 1, 0)
      else: vec3(1, 0, 0)
    let rt = normalize(cross(wu, vd))
    let up = cross(vd, rt)
    var prev = sc + rt * rp
    var i = 1
    while i <= segs:
      let t = float32(i) / float32(segs) * DdTau
      let cur = sc + (rt * (cos(t) * rp) + up * (sin(t) * rp))
      let mid = 0.5 * (prev + cur)
      if dot(mid - pole, outAx) >= 0:
        push(prev, cur)
      prev = cur
      inc i

proc sphereEx*(center: Vec3; radius: float32; segments: int) =
  ring(center, vec3(1, 0, 0),
    vec3(0, 1, 0), radius, segments)
  ring(center, vec3(1, 0, 0),
    vec3(0, 0, 1), radius, segments)
  ring(center, vec3(0, 1, 0),
    vec3(0, 0, 1), radius, segments)
  silhouette(center, radius, segments)

proc sphere*(center: Vec3; radius: float32) =
  sphereEx(center, radius, 24)

proc circle*(center, normal: Vec3; radius: float32; segments: int) =
  let refVec = if abs(normal.x) < 0.9: vec3(1, 0, 0)
    else: vec3(0, 1, 0)
  let rt = safeNormalize(cross(refVec, normal), vec3(0, 1, 0), 1e-8)
  let up = cross(normal, rt)
  ring(center, rt, up, radius, segments)

proc cone*(apex, baseCenter: Vec3; radius: float32; segments: int) =
  let ax = safeNormalize(baseCenter - apex, vec3(0, 1, 0), 1e-8)
  let refVec = if abs(ax.x) < 0.9: vec3(1, 0, 0)
    else: vec3(0, 1, 0)
  let rt = normalize(cross(refVec, ax))
  let up = cross(ax, rt)
  ring(baseCenter, rt, up, radius, segments)
  var i = 0
  while i < segments:
    let t = float32(i) / float32(segments) * DdTau
    let bp = baseCenter + (rt * (cos(t) * radius) + up * (sin(t) * radius))
    push(apex, bp)
    inc i

proc capsule*(base, tip: Vec3; radius: float32) =
  let segs = 20
  let ax = safeNormalize(tip - base, vec3(0, 1, 0), 1e-8)
  let refVec = if abs(ax.x) < 0.9: vec3(1, 0, 0)
    else: vec3(0, 1, 0)
  let rt = normalize(cross(refVec, ax))
  let up = cross(ax, rt)
  var i = 0
  while i < 8:
    let t = float32(i) / 8 * DdTau
    let off = rt * (cos(t) * radius) + up * (sin(t) * radius)
    push(base + off, tip + off)
    inc i
  ring(base, rt, up, radius, segs)
  ring(tip, rt, up, radius, segs)
  var side = 0
  while side < 2:
    let pole = if side != 0: tip else: base
    let dir: float32 = if side != 0: 1 else: -1
    var arc = 0
    while arc < 4:
      let phi = float32(arc) / 4 * DdTau
      let rv = rt * cos(phi) + up * sin(phi)
      var prev2 = pole + rv * radius
      let hs = segs div 2
      var j = 1
      while j <= hs:
        let theta = float32(j) / float32(hs) * (DdPi * 0.5)
        let cur = pole + (rv * (cos(theta) * radius) + ax * (sin(theta) * radius * dir))
        push(prev2, cur)
        prev2 = cur
        inc j
      inc arc
    inc side
  silhouetteHalf(base, radius, -ax, segs)
  silhouetteHalf(tip, radius, ax, segs)

proc ray*(origin, direction: Vec3; length: float32) =
  let d = safeNormalize(direction, vec3(0, 1, 0), 1e-8)
  let endp = origin + d * length
  push(origin, endp)
  let head = length * 0.12
  let rad = head * 0.35
  let base = origin + d * (length - head)
  cone(endp, base, rad, 6)

proc frustum*(invViewProj: Mat4) =
  let ndc: array[8, array[4, float32]] = [
    [-1, -1, -1, 1],
    [1, -1, -1, 1],
    [1, 1, -1, 1],
    [-1, 1, -1, 1],
    [-1, -1, 1, 1],
    [1, -1, 1, 1],
    [1, 1, 1, 1],
    [-1, 1, 1, 1]]
  var wp: array[8, Vec3] = default(array[8, Vec3])
  for i in 0..<8:
    let v = Vec4(x: ndc[i][0], y: ndc[i][1], z: ndc[i][2], w: ndc[i][3])
    let r = invViewProj * v
    let iw = if abs(r.w) > 1e-8: 1 / r.w else: 0
    wp[i] = vec3(r.x * iw, r.y * iw, r.z * iw)
  for i in 0..<4:
    push(wp[i], wp[(i + 1) mod 4])
    push(wp[i + 4], wp[(i + 1) mod 4 + 4])
    push(wp[i], wp[i + 4])

# -----------------------------------------------------------------------------
# Timed primitives

proc lineTimed*(a, b: Vec3; lifetimeSeconds: float32) =
  pushTimed(a, b, lifetimeSeconds)

proc pointTimed*(p: Vec3; size, lifetimeSeconds: float32) =
  let base = ctx.lineCount
  let exp = ctx.now + float64(lifetimeSeconds)
  point(p, size)
  migrateToTimed(base, exp)

proc sphereTimed*(center: Vec3; radius, lifetimeSeconds: float32) =
  let base = ctx.lineCount
  let exp = ctx.now + float64(lifetimeSeconds)
  sphere(center, radius)
  migrateToTimed(base, exp)

proc boxTimed*(center, half: Vec3; lifetimeSeconds: float32) =
  let base = ctx.lineCount
  let exp = ctx.now + float64(lifetimeSeconds)
  box(center, half)
  migrateToTimed(base, exp)

proc rayTimed*(origin, dir: Vec3; length, lifetimeSeconds: float32) =
  let base = ctx.lineCount
  let exp = ctx.now + float64(lifetimeSeconds)
  ray(origin, dir, length)
  migrateToTimed(base, exp)

# -----------------------------------------------------------------------------
# Text 2D (SDL_RenderDebugText) and 3D (Hershey simplex)

proc label*(worldPos: Vec3; s: string) =
  pushLabel(worldPos, 0, s)

proc labelTimed*(worldPos: Vec3; lifetimeSeconds: float32; s: string) =
  pushLabel(worldPos, ctx.now + float64(lifetimeSeconds), s)

const Hershey: array[95, string] = [
  "AQ",
  "IKFVFH@@FCEBFAGBFC",
  "FQEVEO@@MVMO",
  "LVLZE:@@RZK:@@EMSM@@DGRG",
  "[UIZI=@@MZM=@@RSPUMVIVFUDSDQEOFNHMNKPJQIRGRDPBMAIAFBDD",
  "`YVVDA@@IVKTKRJPHOFODQDSEUGVIVKUNTQTTUVV@@RHPGOEOCQASAUBVDVFTHRH",
  "c[XMXNWOVOUNTLRGPDNBLAHAFBECDEDGEIFJMNNOOQOSNULVJUISIQJNLKQDSBUAWAXBXC",
  "HKFTEUFVGUGSFQEP",
  "KOLZJXHUFQELEHFCH?J<L:",
  "KODZFXHUJQKLKHJCH?F<D:",
  "IQIVIJ@@DSNM@@NSDM",
  "F[NSNA@@EJWJ",
  "IKGBFAEBFCGBG@F>E=",
  "C[EJWJ",
  "FKFCEBFAGBFC",
  "CWUZC:",
  "RUJVGUERDMDJEEGBJALAOBQERJRMQROULVJV",
  "EUGRISLVLA",
  "OUEQERFTGUIVMVOUPTQRQPPNNKDARA",
  "PUFVQVKNNNPMQLRIRGQDOBLAIAFBECDE",
  "GUNVDHSH@@NVNA",
  "RUPVFVEMFNIOLOONQLRIRGQDOBLAIAFBECDE",
  "XUQSPUMVKVHUFREMEHFDHBKALAOBQDRGRHQKOMLNKNHMFKEH",
  "FURVHA@@DVRV",
  "^UIVFUESEQFOHNLMOLQJRHREQCPBMAIAFBECDEDHEJGLJMNNPOQQQSPUMVIV",
  "XUQOPLNJKIJIGJELDODPESGUJVKVNUPSQOQJPENBKAIAFBED",
  "LKFOENFMGNFO@@FCEBFAGBFC",
  "OKFOENFMGNFO@@GBFAEBFCGBG@F>E=",
  "DYUSEJUA",
  "F[EMWM@@EGWG",
  "DYESUJEA",
  "USDQDRETFUHVLVNUOTPRPPONNMJKJH@@JCIBJAKBJC",
  "x\\SNRPPQMQKPJOILIIJGLFOFQGRI@@MQKOJLJIKGLF@@SQRIRGTFVFXHYKYMXPWRUTSUPVMVJUHTFREPDMDJEGFEHCJBMAPASBUCVD@@TQSISGTF",
  "ISJVBA@@JVRA@@EHOH",
  "XVEVEA@@EVNVQURTSRSPRNQMNL@@ELNLQKRJSHSERCQBNAEA",
  "SVSQRSPUNVJVHUFSEQDNDIEFFDHBJANAPBRDSF",
  "PVEVEA@@EVLVOUQSRQSNSIRFQDOBLAEA",
  "LTEVEA@@EVRV@@ELML@@EARA",
  "ISEVEA@@EVRV@@ELML",
  "WVSQRSPUNVJVHUFSEQDNDIEFFDHBJANAPBRDSFSI@@NISI",
  "IWEVEA@@SVSA@@ELSL",
  "CIEVEA",
  "KQMVMFLCKBIAGAEBDCCFCH",
  "IVEVEA@@SVEH@@JMSA",
  "FREVEA@@EAQA",
  "LYEVEA@@EVMA@@UVMA@@UVUA",
  "IWEVEA@@EVSA@@SVSA",
  "VWJVHUFSEQDNDIEFFDHBJANAPBRDSFTITNSQRSPUNVJV",
  "NVEVEA@@EVNVQURTSRSORMQLNKEK",
  "YWJVHUFSEQDNDIEFFDHBJANAPBRDSFTITNSQRSPUNVJV@@MES?",
  "QVEVEA@@EVNVQURTSRSPRNQMNLEL@@LLSA",
  "UURSPUMVIVFUDSDQEOFNHMNKPJQIRGRDPBMAIAFBDD",
  "FQIVIA@@BVPV",
  "KWEVEGFDHBKAMAPBRDSGSV",
  "FSBVJA@@RVJA",
  "LYCVHA@@MVHA@@MVRA@@WVRA",
  "FUDVRA@@RVDA",
  "GSBVJLJA@@RVJL",
  "IURVDA@@DVRV@@DARA",
  "LOEZE:@@FZF:@@EZLZ@@E:L:",
  "COAVO>",
  "LOJZJ:@@KZK:@@DZKZ@@D:K:",
  "KQGPISKP@@DMIRNM@@IRIA",
  "CQA?Q?",
  "HKGVFUESEQFPGQFR",
  "RTPOPA@@PLNNLOIOGNELDIDGEDGBIALANBPD",
  "RTEVEA@@ELGNIOLONNPLQIQGPDNBLAIAGBED",
  "OSPLNNLOIOGNELDIDGEDGBIALANBPD",
  "RTPVPA@@PLNNLOIOGNELDIDGEDGBIALANBPD",
  "RSDIPIPKOMNNLOIOGNELDIDGEDGBIALANBPD",
  "IMKVIVGUFRFA@@COJO",
  "WTPOP?O<N;L:I:G;@@PLNNLOIOGNELDIDGEDGBIALANBPD",
  "KTEVEA@@EKHNJOMOONPKPA",
  "IIDVEUFVEWDV@@EOEA",
  "LKFVGUHVGWFV@@GOG>F;D:B:",
  "IREVEA@@OOEE@@IIPA",
  "CIEVEA",
  "S_EOEA@@EKHNJOMOONPKPA@@PKSNUOXOZN[K[A",
  "KTEOEA@@EKHNJOMOONPKPA",
  "RTIOGNELDIDGEDGBIALANBPDQGQIPLNNLOIO",
  "RTEOE:@@ELGNIOLONNPLQIQGPDNBLAIAGBED",
  "RTPOP:@@PLNNLOIOGNELDIDGEDGBIALANBPD",
  "INEOEA@@EIFLHNJOMO",
  "RROLNNKOHOENDLEJGILHNGOEODNBKAHAEBDD",
  "IMFVFEGBIAKA@@COJO",
  "KTEOEEFBHAKAMBPE@@POPA",
  "FQCOIA@@OOIA",
  "LWDOHA@@LOHA@@LOPA@@TOPA",
  "FRDOOA@@OODA",
  "JQCOIA@@OOIAG=E;C:B:",
  "IROODA@@DOOO@@DAOA",
  "hOJZHYGXFVFTGRHQIOIMGK@@HYGWGUHSIRJPJNILEJIHJFJDIBHAG?G=H;@@GIIGIEHCGBF@F>G<H;J:",
  "CIEZE:",
  "hOFZHYIXJVJTIRHQGOGMIK@@HYIWIUHSGRFPFNGLKJGHFFFDGBHAI?I=H;@@IIGGGEHCIBJ@J>I<H;F:",
  "XYDGDIELGMIMKLOIQHSHUIVK@@DIEKGLILKKOHQGSGUHVKVM"]

proc hersheyGlyph(origin, rightW, upW: Vec3; ch: char): float32 =
  result = 0
  if ord(ch) >= 32 and ord(ch) <= 126:
    let g = Hershey[ord(ch) - 32]
    let nverts = int(ord(g[0]) - 65)
    let advance = float32(ord(g[1]) - 65)
    var penDown = false
    var prev3 = Vec3()
    var i = 0
    while i < nverts:
      let gx = int(ord(g[2 + i * 2]) - 65)
      let gy = int(ord(g[3 + i * 2]) - 65)
      if gx == -1 and gy == -1:
        penDown = false
      else:
        let cur = origin + (rightW * float32(gx) + upW * float32(gy))
        if penDown:
          push(prev3, cur)
        penDown = true
        prev3 = cur
      inc i
    result = advance

proc label3d*(worldPos: Vec3; scale: float32; s: string) =
  # KIT formats into a 256-byte buffer and stops at an embedded NUL.
  let camFwd = safeNormalize(ctx.cam.target - ctx.cam.position,
    vec3(0, 1, 0), 1e-8)
  let camRt = safeNormalize(cross(camFwd, ctx.cam.up),
    vec3(0, 1, 0), 1e-8)
  let camUp = cross(camRt, camFwd)
  let rightW = camRt * scale
  let upW = camUp * scale
  let lineH = float32(ord(Hershey[ord('W') - 32][1]) - 65) * 1.35
  var lineStart = worldPos
  var cursor = lineStart
  var i = 0
  while i < s.len:
    let ch = s[i]
    if ch == '\n':
      lineStart = lineStart + upW * (-lineH)
      cursor = lineStart
    else:
      let adv = hersheyGlyph(cursor, rightW, upW, ch)
      cursor = cursor + rightW * adv
    inc i

proc label3dTimed*(worldPos: Vec3; scale, lifetimeSeconds: float32;
    s: string) =
  let base = ctx.lineCount
  let exp = ctx.now + float64(lifetimeSeconds)
  label3d(worldPos, scale, s)
  migrateToTimed(base, exp)

# -----------------------------------------------------------------------------
# Dashed line, axes, grid, normal, prism, aabb corners, camera body

proc lineDashed*(a, b: Vec3) =
  let diff = b - a
  let len = length(diff)
  if len >= 1e-6:
    let unit = diff * (1 / len)
    let dash: float32 = 0.5
    let gap: float32 = 0.5
    var pos: float32 = 0
    while pos < len:
      var endp = pos + dash
      if endp > len:
        endp = len
      push(a + unit * pos, a + unit * endp)
      pos += dash + gap

proc axes*(origin, axisX, axisY, axisZ: Vec3; length: float32) =
  pushColor(DdMagenta)
  ray(origin, axisX, length)
  ctx.ddColorInuse[].a = 128
  lineDashed(origin, origin + axisX * (-length))
  color(DdGreen)
  ray(origin, axisY, length)
  ctx.ddColorInuse[].a = 128
  lineDashed(origin, origin + axisY * (-length))
  color(DdBlue)
  ray(origin, axisZ, length)
  ctx.ddColorInuse[].a = 128
  lineDashed(origin, origin + axisZ * (-length))
  popColors(1)

proc grid*(center: Vec3; cellSize: float32; cells: int;
    majorColor, minorColor: Rgba; subdivisions: int) =
  let half = cellSize * float32(cells) * 0.5
  if subdivisions > 1:
    let bak = ctx.ddColorInuse[]
    ctx.ddColorInuse[] = minorColor
    let sub = cellSize / float32(subdivisions)
    var t = -half
    while t <= half + 1e-4:
      let rem = (t + half) / cellSize
      let frac = rem - floor(rem)
      if not (frac < 1e-4 or frac > 1'f32 - 1e-4):
        pushNc(vec3(center.x - half, center.y, center.z + t),
          vec3(center.x + half, center.y, center.z + t))
        pushNc(vec3(center.x + t, center.y, center.z - half),
          vec3(center.x + t, center.y, center.z + half))
      t += sub
    ctx.ddColorInuse[] = bak
  let bak = ctx.ddColorInuse[]
  ctx.ddColorInuse[] = majorColor
  var i = 0
  while i <= cells:
    let t = -half + float32(i) * cellSize
    pushNc(vec3(center.x - half, center.y, center.z + t),
      vec3(center.x + half, center.y, center.z + t))
    pushNc(vec3(center.x + t, center.y, center.z - half),
      vec3(center.x + t, center.y, center.z + half))
    inc i
  ctx.ddColorInuse[] = bak
  normal(center + vec3(-half, 0, 0),
    vec3(0, 0.5, 0))
  normal(center + vec3(half, 0, 0),
    vec3(0, 0.5, 0))
  normal(center + vec3(0, 0, -half),
    vec3(0, 0.5, 0))
  normal(center + vec3(0, 0, half),
    vec3(0, 0.5, 0))
  axes(center, vec3(1, 0, 0),
    vec3(0, 1, 0), vec3(0, 0, 1),
    half)

proc normal*(pos, dir: Vec3) =
  push(pos, pos + dir)

proc prism*(center: Vec3; radius, height: float32; normal: Vec3;
    segments: int) =
  let n = safeNormalize(normal, vec3(0, 1, 0), 1e-8)
  let refVec = if abs(n.x) < 0.9: vec3(1, 0, 0)
    else: vec3(0, 1, 0)
  let rt = normalize(cross(refVec, n))
  let up2 = normalize(cross(n, rt))
  # KIT caps segments at 255 to fit its fixed point array.
  let segs = if segments > 0: segments else: 0
  var pts = newSeq[Vec3](segs)
  var i = 0
  while i < segs:
    let t = float32(i) / float32(segs) * DdTau
    pts[i] = center + (rt * (cos(t) * radius) + up2 * (sin(t) * radius))
    inc i
  i = 0
  while i < segs:
    push(pts[i], pts[(i + 1) mod segs])
    inc i
  if abs(height) > 1e-6:
    if height > 0:
      let apex = center + n * height
      i = 0
      while i < segs:
        push(pts[i], apex)
        inc i
    else:
      var pts2 = newSeq[Vec3](segs)
      i = 0
      while i < segs:
        pts2[i] = pts[i] + n * (-height)
        inc i
      i = 0
      while i < segs:
        push(pts2[i], pts2[(i + 1) mod segs])
        push(pts[i], pts2[i])
        inc i

proc aabbCorners*(mn, mx: Vec3) =
  var pts: array[8, Vec3] = default(array[8, Vec3])
  pts[0] = vec3(mn.x, mn.y, mn.z)
  pts[1] = vec3(mx.x, mn.y, mn.z)
  pts[2] = vec3(mx.x, mn.y, mx.z)
  pts[3] = vec3(mn.x, mn.y, mx.z)
  pts[4] = vec3(mn.x, mx.y, mn.z)
  pts[5] = vec3(mx.x, mx.y, mn.z)
  pts[6] = vec3(mx.x, mx.y, mx.z)
  pts[7] = vec3(mn.x, mx.y, mx.z)
  let edges: array[12, array[2, int]] = [
    [0, 1], [1, 2], [2, 3], [3, 0],
    [4, 5], [5, 6], [6, 7], [7, 4],
    [0, 4], [1, 5], [2, 6], [3, 7]]
  for e in 0..<12:
    let a = pts[edges[e][0]]
    let b = pts[edges[e][1]]
    let ab = safeNormalize(b - a, vec3(0, 1, 0), 1e-8) * 0.5
    push(a, a + ab)
    push(b, b - ab)

proc camPt(local, pos, fwd, rt, up3: Vec3): Vec3 =
  result = pos + (rt * local.x + up3 * local.y + fwd * local.z)

proc camera*(position, forward, up: Vec3) =
  let fwd = safeNormalize(forward, vec3(0, 1, 0), 1e-8)
  let rt = safeNormalize(cross(fwd, up), vec3(0, 1, 0), 1e-8)
  let u = safeNormalize(cross(rt, fwd), vec3(0, 1, 0), 1e-8)
  var p: array[8, Vec3] = default(array[8, Vec3])
  p[0] = camPt(vec3(0.5, 0.5, 1), position, fwd, rt, u)
  p[1] = camPt(vec3(0.5, 0.5, -1), position, fwd, rt, u)
  p[2] = camPt(vec3(-0.5, 0.5, -1), position, fwd, rt, u)
  p[3] = camPt(vec3(-0.5, 0.5, 1), position, fwd, rt, u)
  p[4] = camPt(vec3(0.5, -0.5, 1), position, fwd, rt, u)
  p[5] = camPt(vec3(0.5, -0.5, -1), position, fwd, rt, u)
  p[6] = camPt(vec3(-0.5, -0.5, -1), position, fwd, rt, u)
  p[7] = camPt(vec3(-0.5, -0.5, 1), position, fwd, rt, u)
  for i in 0..<4:
    push(p[i], p[(i + 1) mod 4])
    push(p[i + 4], p[(i + 1) mod 4 + 4])
    push(p[i], p[i + 4])

  let reelR: float32 = 0.25
  let reelDet = 32
  for reel in 0..<2:
    let rz0 = -0.5 + 1 * float32(reel)
    let centre = camPt(vec3(0, 0.5, rz0), position, fwd, rt, u)
    var fromPos = centre
    for i in 0..(reelDet div 2):
      let theta = float32(i) / float32(reelDet div 2) * DdPi
      let ex = -cos(theta)
      let why = sin(theta)
      let to = camPt(vec3(0, 0.5 + why * reelR * 2,
        rz0 + ex * reelR * 2), position, fwd, rt, u)
      push(fromPos, to)
      fromPos = to
    push(fromPos, centre)

  let lo: float32 = 0.2
  let loz: float32 = 0.4
  let loff: float32 = 0.3
  let v0 = camPt(vec3(0.5, 0.5, 1), position, fwd, rt, u)
  let v1 = camPt(vec3(-0.5, 0.5, 1), position, fwd, rt, u)
  let v2 = camPt(vec3(-0.5, -0.5, 1), position, fwd, rt, u)
  let v3 = camPt(vec3(0.5, -0.5, 1), position, fwd, rt, u)
  let l0 = camPt(vec3(0.5 + lo, 0.5 + loff, 1 + loz),
    position, fwd, rt, u)
  let l1 = camPt(vec3(-0.5 - lo, 0.5 + loff, 1 + loz),
    position, fwd, rt, u)
  let l2 = camPt(vec3(-0.5 - lo, -0.5 - loff, 1 + loz),
    position, fwd, rt, u)
  let l3 = camPt(vec3(0.5 + lo, -0.5 - loff, 1 + loz),
    position, fwd, rt, u)
  push(l0, l1)
  push(l1, l2)
  push(l2, l3)
  push(l3, l0)
  push(v0, l0)
  push(v1, l1)
  push(v2, l2)
  push(v3, l3)

proc orientedRing(center, dir: Vec3; radius: float32) =
  let n = normalize(dir)
  let refVec = if abs(n.x) < 0.9: vec3(1, 0, 0)
    else: vec3(0, 1, 0)
  let rt = normalize(cross(refVec, n))
  let up2 = cross(n, rt)
  let segs = 32
  let skip = 3
  var prev3 = Vec3()
  var first = true
  var i = 0
  while i <= segs - skip:
    let t = float32(i + skip div 2) / float32(segs) * DdTau
    let cur = center + (rt * (cos(t) * radius) + up2 * (sin(t) * radius))
    if not first:
      push(prev3, cur)
    first = false
    prev3 = cur
    inc i

proc positionDir*(pos, dir: Vec3; radius: float32) =
  pushColor(if pos.y > 0: DdCyan else: DdMagenta)
  point(pos, 1)
  let ground = vec3(pos.x, 0, pos.z)
  push(ground, pos)
  let h = abs(pos.y)
  var rings = int(h) + 1
  if rings > 10:
    rings = 10
  var r = radius
  var i = 0
  while i < rings:
    if i < 2 and length(dir) > 1e-4:
      orientedRing(ground, dir, r)
    else:
      ring(ground, vec3(1, 0, 0),
        vec3(0, 0, 1), r, 32)
    r *= 0.9
    inc i
  popColors(1)

proc position*(pos: Vec3; radius: float32) =
  positionDir(pos, vec3(0, 1, 0), radius)

proc boid*(position, dir: Vec3) =
  let fwd = safeNormalize(dir, vec3(0, 1, 0), 1e-8)
  let worldUp = vec3(0, 1, 0)
  let rawRt = cross(fwd, worldUp)
  # KIT checks the length of the normalized vector, so its vertical-direction
  # fallback never runs; check the cross product before normalizing.
  var rt =
    if length(rawRt) < 0.001:
      normalize(cross(fwd, vec3(0, 0, 1)))
    else:
      normalize(rawRt)
  let front = position + fwd * 1
  let back = position + fwd * (-0.25)
  let right2 = back + rt * 0.5
  let left2 = back + rt * (-0.5)
  push(front, left2)
  push(left2, position)
  push(position, right2)
  push(right2, front)

proc diamond*(center, up: Vec3; size: float32) =
  let u = safeNormalize(up, vec3(0, 1, 0), 1e-8)
  let refVec = if abs(u.x) < 0.9: vec3(1, 0, 0)
    else: vec3(0, 1, 0)
  let fwd = normalize(cross(refVec, u)) * size
  let rt = safeNormalize(cross(u, fwd), vec3(0, 1, 0), 1e-8) * size
  let top = center + u * size
  let bot = center + u * (-size)
  let a = center + fwd
  let b = center - fwd
  let cr = center + rt
  let d = center - rt
  push(a, cr)
  push(cr, b)
  push(b, d)
  push(d, a)
  push(a, top)
  push(cr, top)
  push(b, top)
  push(d, top)
  push(a, bot)
  push(cr, bot)
  push(b, bot)
  push(d, bot)
