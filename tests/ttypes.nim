import std/[assertions, syncio]
import kit/[types, asserts]
import kit/ffi/sdl_runtime

# units and KIT's P(0xRRGGBB) colours
assert KiB == 1024
assert MiB == 1024 * 1024
assert GiB == 1024 * 1024 * 1024
assert kitBlack == 0xFF000000'u32
assert kitGray1 == 0xFF505050'u32
assert kitGray2 == 0xFFB0B0B0'u32
assert kitWhite == 0xFFCCF5FF'u32
assert kitNavy == 0xFF773724'u32
assert kitPurple == 0xFF8C0089'u32
assert kitTeal == 0xFF508700'u32
assert kitBrown == 0xFF001E80'u32
assert kitBlue == 0xFFCC0000'u32
assert kitRed == 0xFF0000CC'u32
assert kitGreen == 0xFF00CC00'u32
assert kitOrange == 0xFF0080FF'u32
assert kitCyan == 0xFFFF8800'u32
assert kitPink == 0xFF5000FF'u32
assert kitAqua == 0xFF84F000'u32
assert kitYellow == 0xFF00E6FF'u32

# constructors and value fields
let i2 = int2(1, 2)
assert i2.x == 1'i32 and i2.y == 2'i32
let i2f = int2(3.9, -4.9)
assert i2f.x == 3'i32 and i2f.y == -4'i32

let f2 = float2(1, 2.5)
assert f2.x == 1.0'f32 and f2.y == 2.5'f32
let f3 = float3(1, 2.5, -3.25)
assert f3.x == 1.0'f32 and f3.y == 2.5'f32 and f3.z == -3.25'f32
let f4 = float4(1, 2, 3, 4.5)
assert f4.x == 1.0'f32 and f4.y == 2.0'f32 and f4.z == 3.0'f32 and
  f4.w == 4.5'f32
let r = rect(1, 2, 3, 4)
assert r.x == 1.0'f32 and r.y == 2.0'f32 and r.w == 3.0'f32 and r.h == 4.0'f32
let q = quat(1, 2, 3, 4)
assert q.x == 1.0'f32 and q.y == 2.0'f32 and q.z == 3.0'f32 and q.w == 4.0'f32

# union aliases
var a2 = float2(1, 2)
assert a2.r == 1.0'f32 and a2.g == 2.0'f32
assert a2.w == 1.0'f32 and a2.h == 2.0'f32
a2.r = 7.0'f32
assert a2.x == 7.0'f32
a2.h = 9.0'f32
assert a2.y == 9.0'f32

var a3 = float3(1, 2, 3)
assert a3.r == 1.0'f32 and a3.g == 2.0'f32 and a3.b == 3.0'f32
assert a3.w == 1.0'f32 and a3.h == 2.0'f32 and a3.d == 3.0'f32
a3.b = 8.0'f32
assert a3.z == 8.0'f32
a3.d = 11.0'f32
assert a3.z == 11.0'f32

var a4 = float4(1, 2, 3, 4)
assert a4.r == 1.0'f32 and a4.g == 2.0'f32 and a4.b == 3.0'f32 and
  a4.a == 4.0'f32
a4.a = 12.0'f32
assert a4.w == 12.0'f32

# 24/53-bit integers
assert uint24Max == 0xFFFFFF'u32
assert uint24(0x123456'u64) == 0x123456'u32
assert uint24(0xFFFFFFFF'u64) == 0xFFFFFF'u32
assert uint53Max == 0x1FFFFFFFFFFFFF'u64
assert uint53(0x123456789ABC'u64) == 0x123456789ABC'u64
assert uint53(0xFFFFFFFFFFFFFFFF'u64) == 0x1FFFFFFFFFFFFF'u64

# handles: equality and text
let t1 = Texture(1'u32)
let t2 = Texture(2'u32)
assert t1 == Texture(1'u32)
assert t1 != t2
assert $t1 == "1"
let fh = Font(3'u32)
assert fh == Font(3'u32) and fh != Font(4'u32) and $fh == "3"
let s = Sample(4'u32)
assert s == Sample(4'u32) and s != Sample(5'u32) and $s == "4"
let sp = Speaker(5'u32)
assert sp == Speaker(5'u32) and sp != Speaker(6'u32) and $sp == "5"

# asserts service
assert asserts.debug(true)
assert asserts.release(true)
when defined(release) or defined(danger):
  assert not asserts.enabled()
else:
  assert asserts.enabled()

# SDL math bindings used by the demos
assert cast[uint64](SDL_PI_D) == 0x400921FB54442D18'u64
assert cast[uint32](SDL_PI_F) == 0x40490FDB'u32
assert SDL_sin(0.0'f64) == 0.0'f64
assert SDL_cos(0.0'f64) == 1.0'f64
assert SDL_sinf(0.0'f32) == 0.0'f32
assert SDL_cosf(0.0'f32) == 1.0'f32

echo "ok"
