import std/[syncio, assertions]
import kit/ease

func bits(v: float32): uint32 =
  cast[uint32](v)

const TValues: array[5, float32] = [0, 0.25, 0.5, 0.75, 1]

# Expected float32 bits computed from the C formulas in kit.ease.h.
const Expected: array[34, tuple[fn: Ease, bits: array[5, uint32]]] = [
  (Zero, [0x00000000, 0x00000000, 0x00000000, 0x00000000, 0x00000000]),
  (One, [0x3f800000, 0x3f800000, 0x3f800000, 0x3f800000, 0x3f800000]),
  (Linear, [0x00000000, 0x3e800000, 0x3f000000, 0x3f400000, 0x3f800000]),
  (OutSine, [0x00000000, 0x3ec3ef16, 0x3f3504f3, 0x3f6c835e, 0x3f800000]),
  (OutQuad, [0x00000000, 0x3ee00000, 0x3f400000, 0x3f700000, 0x3f800000]),
  (OutCubic, [0x00000000, 0x3f140000, 0x3f600000, 0x3f7c0000, 0x3f800000]),
  (OutQuart, [0x00000000, 0x3f2f0000, 0x3f700000, 0x3f7f0000, 0x3f800000]),
  (OutQuint, [0x00000000, 0x3f434000, 0x3f780000, 0x3f7fc000, 0x3f800000]),
  (OutExpo, [0x00000000, 0x3f52bec3, 0x3f780000, 0x3f7e95f6, 0x3f800000]),
  (OutCirc, [0x00000000, 0x3f2953fd, 0x3f5db3d7, 0x3f77def6, 0x3f800000]),
  (OutBack, [0xb4000000'u32, 0x3f8de1db, 0x3fb00000, 0x3f94a09e, 0x3f800000]),
  (OutElastic, [0x00000000, 0x3f6eae86, 0x3f82d414, 0x3f80a73d, 0x3f800000]),
  (OutBounce, [0x00000000, 0x3ef20000, 0x3f380004, 0x3f757810, 0x3f800000]),
  (InSine, [0x00000000, 0x3d9be510, 0x3e95f61a, 0x3f1e0875, 0x3f800000]),
  (InQuad, [0x00000000, 0x3d800000, 0x3e800000, 0x3f100000, 0x3f800000]),
  (InCubic, [0x00000000, 0x3c800000, 0x3e000000, 0x3ed80000, 0x3f800000]),
  (InQuart, [0x00000000, 0x3b800000, 0x3d800000, 0x3ea20000, 0x3f800000]),
  (InQuint, [0x00000000, 0x3a800000, 0x3d000000, 0x3e730000, 0x3f800000]),
  (InExpo, [0x00000000, 0x3bb504f3, 0x3d000000, 0x3e3504f3, 0x3f800000]),
  (InCirc, [0x00000000, 0x3d0210a0, 0x3e0930a4, 0x3ead5806, 0x3f800000]),
  (InBack, [0x00000000, 0xbe2504f3'u32, 0xbec00000'u32, 0xbdde1db0'u32, 0x3f800001]),
  (InElastic, [0x00000000, 0xbba73d73'u32, 0xbcb504f7'u32, 0x3d8a8bc8, 0x3f800000]),
  (InBounce, [0x00000000, 0x3d287f00, 0x3e8ffff8, 0x3f070000, 0x3f800000]),
  (InOutSine, [0x00000000, 0x3e15f61a, 0x3f000000, 0x3f5a827a, 0x3f800000]),
  (InOutQuad, [0x00000000, 0x3e000000, 0x3f000000, 0x3f600000, 0x3f800000]),
  (InOutCubic, [0x00000000, 0x3d800000, 0x3f000000, 0x3f700000, 0x3f800000]),
  (InOutQuart, [0x00000000, 0x3d000000, 0x3f000000, 0x3f780000, 0x3f800000]),
  (InOutQuint, [0x00000000, 0x3c800000, 0x3f000000, 0x3f7c0000, 0x3f800000]),
  (InOutExpo, [0x00000000, 0x3c800000, 0x3f000000, 0x3f7c0000, 0x3f800000]),
  (InOutCirc, [0x00000000, 0x3d8930a4, 0x3f000000, 0x3f6ed9ec, 0x3f800000]),
  (InOutBack, [0x00000000, 0xbe400000'u32, 0x3efffffe, 0x3f980000, 0x3f800000]),
  (InOutElastic,
    [0x00000000, 0xbc3504f7'u32, 0x3f000000, 0x3f816a0a, 0x3f800000]),
  (InOutBounce,
    [0x00000000, 0x3e0ffff8, 0x3f000000, 0x3f5c0002, 0x3f800000]),
  (InOutPerlin, [0x00000000, 0x3dd40000, 0x3f000000, 0x3f658000, 0x3f800000])
]

block curves:
  for entry in Expected:
    for i in 0 ..< 5:
      assert bits(ease.ping(TValues[i], entry.fn)) == entry.bits[i]

block clamping:
  assert ease.ping(-0.5, Linear) == 0
  assert ease.ping(1.5, Linear) == 1
  assert bits(ease.ping(-0.5, OutBack)) == 0xb4000000'u32
  assert bits(ease.ping(1.5, InBack)) == 0x3f800001

block combinations:
  assert bits(ease.pong(0.25, OutQuad)) == 0x3f100000
  assert bits(ease.pong(0.5, OutCubic)) == 0x3e000000
  assert bits(ease.pong(0.75, InSine)) == 0x3ec3ef16
  assert bits(ease.pingpong(0, OutCubic, InCubic)) == 0x00000000
  assert bits(ease.pingpong(0.25, OutCubic, InCubic)) == 0x3f600000
  assert bits(ease.pingpong(0.5, OutCubic, InCubic)) == 0x3f800000
  assert bits(ease.pingpong(0.75, OutCubic, InCubic)) == 0x3e000000
  assert bits(ease.pingpong(1, OutCubic, InCubic)) == 0x00000000
  assert bits(ease.pongping(0.25, OutSine, InSine)) == 0x3e95f61a
  assert bits(ease.pongping(0.75, OutSine, InSine)) == 0x3f3504f3

echo "ok"
