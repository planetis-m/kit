import std/[assertions, syncio]
import kit/types

# units and KIT's P(0xRRGGBB) colours
assert KiB == 1024
assert MiB == 1024 * 1024
assert GiB == 1024 * 1024 * 1024
assert Black == 0xFF000000'u32
assert Gray1 == 0xFF505050'u32
assert Gray2 == 0xFFB0B0B0'u32
assert White == 0xFFCCF5FF'u32
assert Navy == 0xFF773724'u32
assert Purple == 0xFF8C0089'u32
assert Teal == 0xFF508700'u32
assert Brown == 0xFF001E80'u32
assert Blue == 0xFFCC0000'u32
assert Red == 0xFF0000CC'u32
assert Green == 0xFF00CC00'u32
assert Orange == 0xFF0080FF'u32
assert Cyan == 0xFFFF8800'u32
assert Pink == 0xFF5000FF'u32
assert Aqua == 0xFF84F000'u32
assert Yellow == 0xFF00E6FF'u32

# constructors and value fields
let i2 = int2(1, 2)
assert i2.x == 1 and i2.y == 2
let i2f = int2(3.9, -4.9)
assert i2f.x == 3 and i2f.y == -4

let f2 = float2(1, 2.5)
assert f2.x == 1 and f2.y == 2.5
let f3 = float3(1, 2.5, -3.25)
assert f3.x == 1 and f3.y == 2.5 and f3.z == -3.25
let f4 = float4(1, 2, 3, 4.5)
assert f4.x == 1 and f4.y == 2 and f4.z == 3 and
  f4.w == 4.5
let r = rect(1, 2, 3, 4)
assert r.x == 1 and r.y == 2 and r.w == 3 and r.h == 4
let q = quat(1, 2, 3, 4)
assert q.x == 1 and q.y == 2 and q.z == 3 and q.w == 4

# union aliases
var a2 = float2(1, 2)
assert a2.r == 1 and a2.g == 2
assert a2.w == 1 and a2.h == 2
a2.r = 7
assert a2.x == 7
a2.h = 9
assert a2.y == 9

var a3 = float3(1, 2, 3)
assert a3.r == 1 and a3.g == 2 and a3.b == 3
assert a3.w == 1 and a3.h == 2 and a3.d == 3
a3.b = 8
assert a3.z == 8
a3.d = 11
assert a3.z == 11

var a4 = float4(1, 2, 3, 4)
assert a4.r == 1 and a4.g == 2 and a4.b == 3 and
  a4.a == 4
a4.a = 12
assert a4.w == 12

# component arithmetic (Float2/Float4 carry std/deps/avoidtemps)
let f2s = f2 * 2
assert f2s.x == 2 and f2s.y == 5
assert (2 * f2).x == 2 and (f2 / 2).y == 1.25
assert (f2 + float2(1, 1)).x == 2 and (f2 - float2(1, 1)).y == 1.5
assert (-f2).x == -1 and (-f2).y == -2.5
var f2v = f2
f2v *= 4
f2v /= 2
f2v += float2(1, 1)
f2v -= float2(1, 1)
assert f2v.x == 2 and f2v.y == 5

let f4s = f4 * 2
assert f4s.x == 2 and f4s.w == 9
assert (2 * f4).x == 2 and (f4 / 2).w == 2.25
assert (f4 + float4(1, 1, 1, 1)).z == 4
assert (f4 - float4(1, 1, 1, 1)).w == 3.5
assert (f4 / float4(2, 2, 2, 2)).y == 1
assert (-f4).z == -3
var f4v = f4
f4v *= 2
f4v /= 2
f4v += float4(1, 1, 1, 1)
f4v -= float4(1, 1, 1, 1)
f4v /= float4(2, 2, 2, 2)
assert f4v.x == 0.5 and f4v.w == 2.25

# 24/53-bit integer aliases and maxima
assert Uint24Max == 0xFFFFFF
let mask24: Uint24 = Uint24Max
assert mask24 == 0xFFFFFF
assert Uint53Max == 0x1FFFFFFFFFFFFF'u64
let mask53: Uint53 = Uint53Max
assert mask53 == 0x1FFFFFFFFFFFFF'u64

# handles: equality and text
let t1 = Texture(1)
let t2 = Texture(2)
assert t1 == Texture(1)
assert t1 != t2
assert $t1 == "1"
let fh = Font(3)
assert fh == Font(3) and fh != Font(4) and $fh == "3"
let s = Sample(4)
assert s == Sample(4) and s != Sample(5) and $s == "4"
let sp = Speaker(5)
assert sp == Speaker(5) and sp != Speaker(6) and $sp == "5"

echo "ok"
