## KIT's units, packed colours, value types, 24/53-bit integers and handles.

const
  KiB* = 1024
  MiB* = 1024 * KiB
  GiB* = 1024 * MiB

# KIT's P(0xRRGGBB): alpha 0xFF, then R in the low byte, G, B.
const
  Black* = 0xFF000000'u32
  Gray1* = 0xFF505050'u32
  Gray2* = 0xFFB0B0B0'u32
  White* = 0xFFCCF5FF'u32
  Navy* = 0xFF773724'u32
  Purple* = 0xFF8C0089'u32
  Teal* = 0xFF508700'u32
  Brown* = 0xFF001E80'u32
  Blue* = 0xFFCC0000'u32
  Red* = 0xFF0000CC'u32
  Green* = 0xFF00CC00'u32
  Orange* = 0xFF0080FF'u32
  Cyan* = 0xFFFF8800'u32
  Pink* = 0xFF5000FF'u32
  Aqua* = 0xFF84F000'u32
  Yellow* = 0xFF00E6FF'u32

type
  Int2* = object
    x*, y*: int32

  Float2* {.plugin: "std/deps/avoidtemps".} = object
    x*, y*: float32

  Float3* = object
    x*, y*, z*: float32

  Float4* {.plugin: "std/deps/avoidtemps".} = object
    x*, y*, z*, w*: float32

  Rect* = object
    x*, y*, w*, h*: float32

  Quat* = object
    x*, y*, z*, w*: float32

  Uint24* = uint32
  Uint53* = uint64

  Texture* = distinct uint32
  Font* = distinct uint32
  Sample* = distinct uint32
  Speaker* = distinct uint32

# KIT's union field aliases.
template r*(v: Float2): float32 = v.x
template `r=`*(v: var Float2; value: float32) = v.x = value
template g*(v: Float2): float32 = v.y
template `g=`*(v: var Float2; value: float32) = v.y = value
template w*(v: Float2): float32 = v.x
template `w=`*(v: var Float2; value: float32) = v.x = value
template h*(v: Float2): float32 = v.y
template `h=`*(v: var Float2; value: float32) = v.y = value

template r*(v: Float3): float32 = v.x
template `r=`*(v: var Float3; value: float32) = v.x = value
template g*(v: Float3): float32 = v.y
template `g=`*(v: var Float3; value: float32) = v.y = value
template b*(v: Float3): float32 = v.z
template `b=`*(v: var Float3; value: float32) = v.z = value
template w*(v: Float3): float32 = v.x
template `w=`*(v: var Float3; value: float32) = v.x = value
template h*(v: Float3): float32 = v.y
template `h=`*(v: var Float3; value: float32) = v.y = value
template d*(v: Float3): float32 = v.z
template `d=`*(v: var Float3; value: float32) = v.z = value

template r*(v: Float4): float32 = v.x
template `r=`*(v: var Float4; value: float32) = v.x = value
template g*(v: Float4): float32 = v.y
template `g=`*(v: var Float4; value: float32) = v.y = value
template b*(v: Float4): float32 = v.z
template `b=`*(v: var Float4; value: float32) = v.z = value
template a*(v: Float4): float32 = v.w
template `a=`*(v: var Float4; value: float32) = v.w = value

const
  Uint24Max*: Uint24 = 0xFFFFFF
  Uint53Max*: Uint53 = 0x1FFFFFFFFFFFFF'u64

proc int2*[TX: SomeNumber; TY: SomeNumber](x: TX; y: TY): Int2 =
  result = Int2(x: int32(x), y: int32(y))

proc float2*[TX: SomeNumber; TY: SomeNumber](x: TX; y: TY): Float2 =
  result = Float2(x: float32(x), y: float32(y))

proc float3*[TX: SomeNumber; TY: SomeNumber; TZ: SomeNumber](
    x: TX; y: TY; z: TZ): Float3 =
  result = Float3(x: float32(x), y: float32(y), z: float32(z))

proc float4*[TX: SomeNumber; TY: SomeNumber; TZ: SomeNumber; TW: SomeNumber](
    x: TX; y: TY; z: TZ; w: TW): Float4 =
  result = Float4(x: float32(x), y: float32(y), z: float32(z), w: float32(w))

proc rect*[TX: SomeNumber; TY: SomeNumber; TW: SomeNumber; TH: SomeNumber](
    x: TX; y: TY; w: TW; h: TH): Rect =
  result = Rect(x: float32(x), y: float32(y), w: float32(w), h: float32(h))

proc quat*[TX: SomeNumber; TY: SomeNumber; TZ: SomeNumber; TW: SomeNumber](
    x: TX; y: TY; z: TZ; w: TW): Quat =
  result = Quat(x: float32(x), y: float32(y), z: float32(z), w: float32(w))

proc `+=`*(a: var Float2; b: Float2) {.inline.} =
  a.x += b.x
  a.y += b.y

proc `-=`*(a: var Float2; b: Float2) {.inline.} =
  a.x -= b.x
  a.y -= b.y

proc `*=`*(a: var Float2; s: float32) {.inline.} =
  a.x *= s
  a.y *= s

proc `/=`*(a: var Float2; s: float32) {.inline.} =
  a.x /= s
  a.y /= s

proc `+`*(a, b: Float2): Float2 {.inline.} =
  result = a
  result += b

proc `-`*(a, b: Float2): Float2 {.inline.} =
  result = a
  result -= b

proc `*`*(a: Float2; s: float32): Float2 {.inline.} =
  result = a
  result *= s

proc `*`*(s: float32; a: Float2): Float2 {.inline.} =
  result = a
  result *= s

proc `/`*(a: Float2; s: float32): Float2 {.inline.} =
  result = a
  result /= s

proc `-`*(a: Float2): Float2 {.inline.} =
  result = Float2(x: -a.x, y: -a.y)

proc `+=`*(a: var Float4; b: Float4) {.inline.} =
  a.x += b.x
  a.y += b.y
  a.z += b.z
  a.w += b.w

proc `-=`*(a: var Float4; b: Float4) {.inline.} =
  a.x -= b.x
  a.y -= b.y
  a.z -= b.z
  a.w -= b.w

proc `*=`*(a: var Float4; s: float32) {.inline.} =
  a.x *= s
  a.y *= s
  a.z *= s
  a.w *= s

proc `/=`*(a: var Float4; s: float32) {.inline.} =
  a.x /= s
  a.y /= s
  a.z /= s
  a.w /= s

proc `/=`*(a: var Float4; b: Float4) {.inline.} =
  a.x /= b.x
  a.y /= b.y
  a.z /= b.z
  a.w /= b.w

proc `+`*(a, b: Float4): Float4 {.inline.} =
  result = a
  result += b

proc `-`*(a, b: Float4): Float4 {.inline.} =
  result = a
  result -= b

proc `*`*(a: Float4; s: float32): Float4 {.inline.} =
  result = a
  result *= s

proc `*`*(s: float32; a: Float4): Float4 {.inline.} =
  result = a
  result *= s

proc `/`*(a: Float4; s: float32): Float4 {.inline.} =
  result = a
  result /= s

proc `/`*(a, b: Float4): Float4 {.inline.} =
  result = a
  result /= b

proc `-`*(a: Float4): Float4 {.inline.} =
  result = Float4(x: -a.x, y: -a.y, z: -a.z, w: -a.w)

func `==`*(a, b: Texture): bool {.borrow.}
func `==`*(a, b: Font): bool {.borrow.}
func `==`*(a, b: Sample): bool {.borrow.}
func `==`*(a, b: Speaker): bool {.borrow.}

func `$`*(x: Texture): string = $uint32(x)
func `$`*(x: Font): string = $uint32(x)
func `$`*(x: Sample): string = $uint32(x)
func `$`*(x: Speaker): string = $uint32(x)
