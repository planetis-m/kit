import std/[assertions, syncio]
import kit/types

# units
assert KiB == 1024
assert MiB == 1024 * 1024
assert GiB == 1024 * 1024 * 1024

# constructors and value fields
let v2 = vec2(1, 2.5)
assert v2.x == 1 and v2.y == 2.5
let v3 = vec3(1, 2.5, -3.25)
assert v3.x == 1 and v3.y == 2.5 and v3.z == -3.25
let v4 = vec4(1, 2, 3, 4.5)
assert v4.x == 1 and v4.y == 2 and v4.z == 3 and v4.w == 4.5
let r = rect(1, 2, 3, 4)
assert r.x == 1 and r.y == 2 and r.w == 3 and r.h == 4
let q = quat(1, 2, 3, 4)
assert q.x == 1 and q.y == 2 and q.z == 3 and q.w == 4

# component arithmetic (Vec2/3/4 carry std/deps/avoidtemps)
let v2s = v2 * 2
assert v2s.x == 2 and v2s.y == 5
assert (2 * v2).x == 2 and (2 * v2).y == 5
assert (v2 / 2).x == 0.5 and (v2 / 2).y == 1.25
assert (v2 + vec2(1, 1)).x == 2 and (v2 - vec2(1, 1)).y == 1.5
assert (-v2).x == -1 and (-v2).y == -2.5
var v2v = v2
v2v *= 4
v2v /= 2
v2v += vec2(1, 1)
v2v -= vec2(1, 1)
assert v2v.x == 2 and v2v.y == 5

let v3s = v3 * 2
assert v3s.x == 2 and v3s.z == -6.5
assert (2 * v3).y == 5 and (v3 / 2).z == -1.625
assert (v3 + vec3(1, 1, 1)).z == -2.25
assert (v3 - vec3(1, 1, 1)).y == 1.5
assert (-v3).z == 3.25
var v3v = v3
v3v *= 2
v3v /= 2
v3v += vec3(1, 1, 1)
v3v -= vec3(1, 1, 1)
assert v3v.x == 1 and v3v.z == -3.25

let v4s = v4 * 2
assert v4s.x == 2 and v4s.w == 9
assert (2 * v4).x == 2 and (v4 / 2).w == 2.25
assert (v4 + vec4(1, 1, 1, 1)).z == 4
assert (v4 - vec4(1, 1, 1, 1)).w == 3.5
assert (v4 / vec4(2, 2, 2, 2)).y == 1
assert (-v4).z == -3
var v4v = v4
v4v *= 2
v4v /= 2
v4v += vec4(1, 1, 1, 1)
v4v -= vec4(1, 1, 1, 1)
v4v /= vec4(2, 2, 2, 2)
assert v4v.x == 0.5 and v4v.w == 2.25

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
let s = Sound(4)
assert s == Sound(4) and s != Sound(5) and $s == "4"
let sp = Speaker(5)
assert sp == Speaker(5) and sp != Speaker(6) and $sp == "5"

echo "ok"
