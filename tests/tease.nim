import std/[syncio, assertions]
import kit/ease

func bits(v: float32): uint32 =
  cast[uint32](v)

const TValues: array[5, float32] = [0'f32, 0.25'f32, 0.5'f32, 0.75'f32, 1'f32]

# Expected float32 bits computed from the C formulas in kit.ease.h.
const Expected: array[34, tuple[name: string, bits: array[5, uint32]]] = [
  ("zero", [0x00000000'u32, 0x00000000'u32, 0x00000000'u32, 0x00000000'u32, 0x00000000'u32]),
  ("one", [0x3f800000'u32, 0x3f800000'u32, 0x3f800000'u32, 0x3f800000'u32, 0x3f800000'u32]),
  ("linear", [0x00000000'u32, 0x3e800000'u32, 0x3f000000'u32, 0x3f400000'u32, 0x3f800000'u32]),
  ("out.sine", [0x00000000'u32, 0x3ec3ef16'u32, 0x3f3504f3'u32, 0x3f6c835e'u32, 0x3f800000'u32]),
  ("out.quad", [0x00000000'u32, 0x3ee00000'u32, 0x3f400000'u32, 0x3f700000'u32, 0x3f800000'u32]),
  ("out.cubic", [0x00000000'u32, 0x3f140000'u32, 0x3f600000'u32, 0x3f7c0000'u32, 0x3f800000'u32]),
  ("out.quart", [0x00000000'u32, 0x3f2f0000'u32, 0x3f700000'u32, 0x3f7f0000'u32, 0x3f800000'u32]),
  ("out.quint", [0x00000000'u32, 0x3f434000'u32, 0x3f780000'u32, 0x3f7fc000'u32, 0x3f800000'u32]),
  ("out.expo", [0x00000000'u32, 0x3f52bec3'u32, 0x3f780000'u32, 0x3f7e95f6'u32, 0x3f800000'u32]),
  ("out.circ", [0x00000000'u32, 0x3f2953fd'u32, 0x3f5db3d7'u32, 0x3f77def6'u32, 0x3f800000'u32]),
  ("out.back", [0xb4000000'u32, 0x3f8de1db'u32, 0x3fb00000'u32, 0x3f94a09e'u32, 0x3f800000'u32]),
  ("out.elastic", [0x00000000'u32, 0x3f6eae86'u32, 0x3f82d414'u32, 0x3f80a73d'u32, 0x3f800000'u32]),
  ("out.bounce", [0x00000000'u32, 0x3ef20000'u32, 0x3f380004'u32, 0x3f757810'u32, 0x3f800000'u32]),
  ("in.sine", [0x00000000'u32, 0x3d9be510'u32, 0x3e95f61a'u32, 0x3f1e0875'u32, 0x3f800000'u32]),
  ("in.quad", [0x00000000'u32, 0x3d800000'u32, 0x3e800000'u32, 0x3f100000'u32, 0x3f800000'u32]),
  ("in.cubic", [0x00000000'u32, 0x3c800000'u32, 0x3e000000'u32, 0x3ed80000'u32, 0x3f800000'u32]),
  ("in.quart", [0x00000000'u32, 0x3b800000'u32, 0x3d800000'u32, 0x3ea20000'u32, 0x3f800000'u32]),
  ("in.quint", [0x00000000'u32, 0x3a800000'u32, 0x3d000000'u32, 0x3e730000'u32, 0x3f800000'u32]),
  ("in.expo", [0x00000000'u32, 0x3bb504f3'u32, 0x3d000000'u32, 0x3e3504f3'u32, 0x3f800000'u32]),
  ("in.circ", [0x00000000'u32, 0x3d0210a0'u32, 0x3e0930a4'u32, 0x3ead5806'u32, 0x3f800000'u32]),
  ("in.back", [0x00000000'u32, 0xbe2504f3'u32, 0xbec00000'u32, 0xbdde1db0'u32, 0x3f800001'u32]),
  ("in.elastic", [0x00000000'u32, 0xbba73d73'u32, 0xbcb504f7'u32, 0x3d8a8bc8'u32, 0x3f800000'u32]),
  ("in.bounce", [0x00000000'u32, 0x3d287f00'u32, 0x3e8ffff8'u32, 0x3f070000'u32, 0x3f800000'u32]),
  ("inout.sine", [0x00000000'u32, 0x3e15f61a'u32, 0x3f000000'u32, 0x3f5a827a'u32, 0x3f800000'u32]),
  ("inout.quad", [0x00000000'u32, 0x3e000000'u32, 0x3f000000'u32, 0x3f600000'u32, 0x3f800000'u32]),
  ("inout.cubic", [0x00000000'u32, 0x3d800000'u32, 0x3f000000'u32, 0x3f700000'u32, 0x3f800000'u32]),
  ("inout.quart", [0x00000000'u32, 0x3d000000'u32, 0x3f000000'u32, 0x3f780000'u32, 0x3f800000'u32]),
  ("inout.quint", [0x00000000'u32, 0x3c800000'u32, 0x3f000000'u32, 0x3f7c0000'u32, 0x3f800000'u32]),
  ("inout.expo", [0x00000000'u32, 0x3c800000'u32, 0x3f000000'u32, 0x3f7c0000'u32, 0x3f800000'u32]),
  ("inout.circ", [0x00000000'u32, 0x3d8930a4'u32, 0x3f000000'u32, 0x3f6ed9ec'u32, 0x3f800000'u32]),
  ("inout.back", [0x00000000'u32, 0xbe400000'u32, 0x3efffffe'u32, 0x3f980000'u32, 0x3f800000'u32]),
  ("inout.elastic",
    [0x00000000'u32, 0xbc3504f7'u32, 0x3f000000'u32, 0x3f816a0a'u32, 0x3f800000'u32]),
  ("inout.bounce",
    [0x00000000'u32, 0x3e0ffff8'u32, 0x3f000000'u32, 0x3f5c0002'u32, 0x3f800000'u32]),
  ("inout.perlin", [0x00000000'u32, 0x3dd40000'u32, 0x3f000000'u32, 0x3f658000'u32, 0x3f800000'u32])
]

block curves:
  for entry in Expected:
    for i in 0 ..< 5:
      assert bits(ease.ping(TValues[i], entry.name)) == entry.bits[i]

block clamping:
  assert ease.ping(-0.5'f32, "linear") == 0.0'f32
  assert ease.ping(1.5'f32, "linear") == 1.0'f32
  assert bits(ease.ping(-0.5'f32, "out.back")) == 0xb4000000'u32
  assert bits(ease.ping(1.5'f32, "in.back")) == 0x3f800001'u32
  assert ease.ping(-0.5'f32, "bogus") == -0.5'f32
  assert ease.ping(0.25'f32, "bogus") == 0.25'f32
  assert ease.ping(0.25'f32, "") == 0.25'f32
  assert ease.ping(0.25'f32, "i") == 0.25'f32

block combinations:
  assert bits(ease.pong(0.25'f32, "out.quad")) == 0x3f100000'u32
  assert bits(ease.pong(0.5'f32, "out.cubic")) == 0x3e000000'u32
  assert bits(ease.pong(0.75'f32, "in.sine")) == 0x3ec3ef16'u32
  assert bits(ease.pingpong(0'f32, "out.cubic", "in.cubic")) == 0x00000000'u32
  assert bits(ease.pingpong(0.25'f32, "out.cubic", "in.cubic")) == 0x3f600000'u32
  assert bits(ease.pingpong(0.5'f32, "out.cubic", "in.cubic")) == 0x3f800000'u32
  assert bits(ease.pingpong(0.75'f32, "out.cubic", "in.cubic")) == 0x3e000000'u32
  assert bits(ease.pingpong(1'f32, "out.cubic", "in.cubic")) == 0x00000000'u32
  assert bits(ease.pongping(0.25'f32, "out.sine", "in.sine")) == 0x3e95f61a'u32
  assert bits(ease.pongping(0.75'f32, "out.sine", "in.sine")) == 0x3f3504f3'u32

echo "ok"
