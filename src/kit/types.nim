## KIT's units, value types, 24/53-bit integers and handles.

const
  KiB* = 1024
  MiB* = 1024 * KiB
  GiB* = 1024 * MiB

type
  Vec2* {.plugin: "std/deps/avoidtemps".} = object
    x*, y*: float32

  Vec3* {.plugin: "std/deps/avoidtemps".} = object
    x*, y*, z*: float32

  Vec4* {.plugin: "std/deps/avoidtemps".} = object
    x*, y*, z*, w*: float32

  Rect* = object
    x*, y*, w*, h*: float32

  Quat* = object
    x*, y*, z*, w*: float32

  Uint24* = uint32
  Uint53* = uint64

  Texture* = distinct uint32
  Font* = distinct uint32
  Sound* = distinct uint32
  Speaker* = distinct uint32

const
  Uint24Max*: Uint24 = 0xFFFFFF
  Uint53Max*: Uint53 = 0x1FFFFFFFFFFFFF'u64

proc vec2*(x, y: float32): Vec2 {.inline.} =
  result = Vec2(x: x, y: y)

proc vec3*(x, y, z: float32): Vec3 {.inline.} =
  result = Vec3(x: x, y: y, z: z)

proc vec4*(x, y, z, w: float32): Vec4 {.inline.} =
  result = Vec4(x: x, y: y, z: z, w: w)

proc rect*[TX: SomeNumber; TY: SomeNumber; TW: SomeNumber; TH: SomeNumber](
    x: TX; y: TY; w: TW; h: TH): Rect =
  result = Rect(x: float32(x), y: float32(y), w: float32(w), h: float32(h))

proc quat*[TX: SomeNumber; TY: SomeNumber; TZ: SomeNumber; TW: SomeNumber](
    x: TX; y: TY; z: TZ; w: TW): Quat =
  result = Quat(x: float32(x), y: float32(y), z: float32(z), w: float32(w))

proc `+=`*(a: var Vec2; b: Vec2) {.inline.} =
  a.x += b.x
  a.y += b.y

proc `-=`*(a: var Vec2; b: Vec2) {.inline.} =
  a.x -= b.x
  a.y -= b.y

proc `*=`*(a: var Vec2; s: float32) {.inline.} =
  a.x *= s
  a.y *= s

proc `/=`*(a: var Vec2; s: float32) {.inline.} =
  a.x /= s
  a.y /= s

proc `+`*(a, b: Vec2): Vec2 {.inline.} =
  result = a
  result += b

proc `-`*(a, b: Vec2): Vec2 {.inline.} =
  result = a
  result -= b

proc `*`*(a: Vec2; s: float32): Vec2 {.inline.} =
  result = a
  result *= s

proc `*`*(s: float32; a: Vec2): Vec2 {.inline.} =
  result = a
  result *= s

proc `/`*(a: Vec2; s: float32): Vec2 {.inline.} =
  result = a
  result /= s

proc `-`*(a: Vec2): Vec2 {.inline.} =
  result = Vec2(x: -a.x, y: -a.y)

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

proc `/=`*(a: var Vec4; s: float32) {.inline.} =
  a.x /= s
  a.y /= s
  a.z /= s
  a.w /= s

proc `/=`*(a: var Vec4; b: Vec4) {.inline.} =
  a.x /= b.x
  a.y /= b.y
  a.z /= b.z
  a.w /= b.w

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

proc `/`*(a: Vec4; s: float32): Vec4 {.inline.} =
  result = a
  result /= s

proc `/`*(a, b: Vec4): Vec4 {.inline.} =
  result = a
  result /= b

proc `-`*(a: Vec4): Vec4 {.inline.} =
  result = Vec4(x: -a.x, y: -a.y, z: -a.z, w: -a.w)

func `==`*(a, b: Texture): bool {.borrow.}
func `==`*(a, b: Font): bool {.borrow.}
func `==`*(a, b: Sound): bool {.borrow.}
func `==`*(a, b: Speaker): bool {.borrow.}

func `$`*(x: Texture): string = $uint32(x)
func `$`*(x: Font): string = $uint32(x)
func `$`*(x: Sound): string = $uint32(x)
func `$`*(x: Speaker): string = $uint32(x)
