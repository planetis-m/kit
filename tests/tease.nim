import std/[syncio, assertions]
import kit/ease

func bits(v: float32): uint32 =
  cast[uint32](v)

const TValues: array[5, float32] = [0, 0.25, 0.5, 0.75, 1]

# Expected float32 bits computed from the C formulas in kit.ease.h.
const Expected: array[34, tuple[name: string, bits: array[5, uint32]]] = [
  ("zero", [0x00000000, 0x00000000, 0x00000000, 0x00000000, 0x00000000]),
  ("one", [0x3f800000, 0x3f800000, 0x3f800000, 0x3f800000, 0x3f800000]),
  ("linear", [0x00000000, 0x3e800000, 0x3f000000, 0x3f400000, 0x3f800000]),
  ("out.sine", [0x00000000, 0x3ec3ef16, 0x3f3504f3, 0x3f6c835e, 0x3f800000]),
  ("out.quad", [0x00000000, 0x3ee00000, 0x3f400000, 0x3f700000, 0x3f800000]),
  ("out.cubic", [0x00000000, 0x3f140000, 0x3f600000, 0x3f7c0000, 0x3f800000]),
  ("out.quart", [0x00000000, 0x3f2f0000, 0x3f700000, 0x3f7f0000, 0x3f800000]),
  ("out.quint", [0x00000000, 0x3f434000, 0x3f780000, 0x3f7fc000, 0x3f800000]),
  ("out.expo", [0x00000000, 0x3f52bec3, 0x3f780000, 0x3f7e95f6, 0x3f800000]),
  ("out.circ", [0x00000000, 0x3f2953fd, 0x3f5db3d7, 0x3f77def6, 0x3f800000]),
  ("out.back", [0xb4000000'u32, 0x3f8de1db, 0x3fb00000, 0x3f94a09e, 0x3f800000]),
  ("out.elastic", [0x00000000, 0x3f6eae86, 0x3f82d414, 0x3f80a73d, 0x3f800000]),
  ("out.bounce", [0x00000000, 0x3ef20000, 0x3f380004, 0x3f757810, 0x3f800000]),
  ("in.sine", [0x00000000, 0x3d9be510, 0x3e95f61a, 0x3f1e0875, 0x3f800000]),
  ("in.quad", [0x00000000, 0x3d800000, 0x3e800000, 0x3f100000, 0x3f800000]),
  ("in.cubic", [0x00000000, 0x3c800000, 0x3e000000, 0x3ed80000, 0x3f800000]),
  ("in.quart", [0x00000000, 0x3b800000, 0x3d800000, 0x3ea20000, 0x3f800000]),
  ("in.quint", [0x00000000, 0x3a800000, 0x3d000000, 0x3e730000, 0x3f800000]),
  ("in.expo", [0x00000000, 0x3bb504f3, 0x3d000000, 0x3e3504f3, 0x3f800000]),
  ("in.circ", [0x00000000, 0x3d0210a0, 0x3e0930a4, 0x3ead5806, 0x3f800000]),
  ("in.back", [0x00000000, 0xbe2504f3'u32, 0xbec00000'u32, 0xbdde1db0'u32, 0x3f800001]),
  ("in.elastic", [0x00000000, 0xbba73d73'u32, 0xbcb504f7'u32, 0x3d8a8bc8, 0x3f800000]),
  ("in.bounce", [0x00000000, 0x3d287f00, 0x3e8ffff8, 0x3f070000, 0x3f800000]),
  ("inout.sine", [0x00000000, 0x3e15f61a, 0x3f000000, 0x3f5a827a, 0x3f800000]),
  ("inout.quad", [0x00000000, 0x3e000000, 0x3f000000, 0x3f600000, 0x3f800000]),
  ("inout.cubic", [0x00000000, 0x3d800000, 0x3f000000, 0x3f700000, 0x3f800000]),
  ("inout.quart", [0x00000000, 0x3d000000, 0x3f000000, 0x3f780000, 0x3f800000]),
  ("inout.quint", [0x00000000, 0x3c800000, 0x3f000000, 0x3f7c0000, 0x3f800000]),
  ("inout.expo", [0x00000000, 0x3c800000, 0x3f000000, 0x3f7c0000, 0x3f800000]),
  ("inout.circ", [0x00000000, 0x3d8930a4, 0x3f000000, 0x3f6ed9ec, 0x3f800000]),
  ("inout.back", [0x00000000, 0xbe400000'u32, 0x3efffffe, 0x3f980000, 0x3f800000]),
  ("inout.elastic",
    [0x00000000, 0xbc3504f7'u32, 0x3f000000, 0x3f816a0a, 0x3f800000]),
  ("inout.bounce",
    [0x00000000, 0x3e0ffff8, 0x3f000000, 0x3f5c0002, 0x3f800000]),
  ("inout.perlin", [0x00000000, 0x3dd40000, 0x3f000000, 0x3f658000, 0x3f800000])
]

block curves:
  for entry in Expected:
    for i in 0 ..< 5:
      assert bits(ease.ping(TValues[i], entry.name)) == entry.bits[i]

block clamping:
  assert ease.ping(-0.5, "linear") == 0
  assert ease.ping(1.5, "linear") == 1
  assert bits(ease.ping(-0.5, "out.back")) == 0xb4000000'u32
  assert bits(ease.ping(1.5, "in.back")) == 0x3f800001
  assert ease.ping(-0.5, "bogus") == -0.5
  assert ease.ping(0.25, "bogus") == 0.25
  assert ease.ping(0.25, "") == 0.25
  assert ease.ping(0.25, "i") == 0.25

block combinations:
  assert bits(ease.pong(0.25, "out.quad")) == 0x3f100000
  assert bits(ease.pong(0.5, "out.cubic")) == 0x3e000000
  assert bits(ease.pong(0.75, "in.sine")) == 0x3ec3ef16
  assert bits(ease.pingpong(0, "out.cubic", "in.cubic")) == 0x00000000
  assert bits(ease.pingpong(0.25, "out.cubic", "in.cubic")) == 0x3f600000
  assert bits(ease.pingpong(0.5, "out.cubic", "in.cubic")) == 0x3f800000
  assert bits(ease.pingpong(0.75, "out.cubic", "in.cubic")) == 0x3e000000
  assert bits(ease.pingpong(1, "out.cubic", "in.cubic")) == 0x00000000
  assert bits(ease.pongping(0.25, "out.sine", "in.sine")) == 0x3e95f61a
  assert bits(ease.pongping(0.75, "out.sine", "in.sine")) == 0x3f3504f3

echo "ok"
