## `ease` — KIT's easing curves (kits/kit.ease/kit.ease.h).
##
## All arithmetic is float32, matching the C float formulas bit for bit.

import std/math
# GAP: float32 sin/cos/pow results can differ by 1 ulp from KIT's C libm
# sinf/cosf/powf at some inputs, because Nimony std/math implements its own
# fdlibm-style float32 routines instead of calling C libm; the tested curve
# values match the C formulas bit for bit.

func easeZero(t: float32): float32 = 0
func easeOne(t: float32): float32 = 1
func easeLinear(t: float32): float32 = t

func easeOutSine(t: float32): float32 =
  sin(t * (float32(PI) * 0.5))
func easeOutQuad(t: float32): float32 =
  -(t * (t - 2))
func easeOutCubic(t: float32): float32 =
  let f = t - 1
  f * f * f + 1
func easeOutQuart(t: float32): float32 =
  let f = t - 1
  f * f * f * (1 - t) + 1
func easeOutQuint(t: float32): float32 =
  let f = t - 1
  f * f * f * f * f + 1
func easeOutExpo(t: float32): float32 =
  if t >= 1: t else: 1 - pow(2, -10 * t)
func easeOutCirc(t: float32): float32 =
  sqrt((2 - t) * t)
func easeOutBack(t: float32): float32 =
  let f = 1 - t
  1 - (f * f * f - f * sin(f * float32(PI)))
func easeOutElastic(t: float32): float32 =
  sin(-13 * (float32(PI) * 0.5) * (t + 1)) *
    pow(2, -10 * t) + 1
func easeOutBounce(t: float32): float32 =
  if t < 4 / 11:
    (121 * t * t) / 16
  elif t < 8 / 11:
    (363 / 40 * t * t) - (99 / 10 * t) + 17 / 5
  elif t < 9 / 10:
    (4356 / 361 * t * t) - (35442 / 1805 * t) +
      16061 / 1805
  else:
    (54 / 5 * t * t) - (513 / 25 * t) + 268 / 25

func easeInSine(t: float32): float32 =
  1 + sin((t - 1) * (float32(PI) * 0.5))
func easeInQuad(t: float32): float32 = t * t
func easeInCubic(t: float32): float32 = t * t * t
func easeInQuart(t: float32): float32 = t * t * t * t
func easeInQuint(t: float32): float32 = t * t * t * t * t
func easeInExpo(t: float32): float32 =
  if t <= 0: t else: pow(2, 10 * (t - 1))
func easeInCirc(t: float32): float32 =
  1 - sqrt(1 - (t * t))
func easeInBack(t: float32): float32 =
  t * t * t - t * sin(t * float32(PI))
func easeInElastic(t: float32): float32 =
  sin(13 * (float32(PI) * 0.5) * t) * pow(2, 10 * (t - 1))
func easeInBounce(t: float32): float32 =
  1 - easeOutBounce(1 - t)

func easeInoutSine(t: float32): float32 =
  0.5 * (1 - cos(t * float32(PI)))
func easeInoutQuad(t: float32): float32 =
  if t < 0.5: 2 * t * t else: (-2 * t * t) + (4 * t) - 1
func easeInoutCubic(t: float32): float32 =
  if t < 0.5:
    4 * t * t * t
  else:
    let f = (2 * t) - 2
    0.5 * f * f * f + 1
func easeInoutQuart(t: float32): float32 =
  if t < 0.5:
    8 * t * t * t * t
  else:
    let f = t - 1
    -8 * f * f * f * f + 1
func easeInoutQuint(t: float32): float32 =
  if t < 0.5:
    16 * t * t * t * t * t
  else:
    let f = (2 * t) - 2
    0.5 * f * f * f * f * f + 1
func easeInoutExpo(t: float32): float32 =
  if t <= 0 or t >= 1:
    t
  elif t < 0.5:
    0.5 * pow(2, (20 * t) - 10)
  else:
    -0.5 * pow(2, (-20 * t) + 10) + 1
func easeInoutCirc(t: float32): float32 =
  if t < 0.5:
    0.5 * (1 - sqrt(1 - 4 * (t * t)))
  else:
    0.5 * (sqrt(-((2 * t) - 3) * ((2 * t) - 1)) + 1)
func easeInoutBack(t: float32): float32 =
  if t < 0.5:
    let f = 2 * t
    0.5 * (f * f * f - f * sin(f * float32(PI)))
  else:
    let f = 1 - (2 * t - 1)
    0.5 * (1 - (f * f * f - f * sin(f * float32(PI)))) + 0.5
func easeInoutElastic(t: float32): float32 =
  if t < 0.5:
    0.5 * sin(13 * (float32(PI) * 0.5) * (2 * t)) *
      pow(2, 10 * ((2 * t) - 1))
  else:
    0.5 * (sin(-13 * (float32(PI) * 0.5) * ((2 * t - 1) + 1)) *
      pow(2, -10 * (2 * t - 1)) + 2)
func easeInoutBounce(t: float32): float32 =
  if t < 0.5: 0.5 * easeInBounce(t * 2)
  else: 0.5 * easeOutBounce(t * 2 - 1) + 0.5
func easeInoutPerlin(t: float32): float32 =
  let t3 = t * t * t
  let t4 = t3 * t
  let t5 = t4 * t
  6 * t5 - 15 * t4 + 10 * t3

type
  Ease* {.pure.} = enum
    Zero, One, Linear,
    OutSine, OutQuad, OutCubic, OutQuart, OutQuint,
    OutExpo, OutCirc, OutBack, OutElastic, OutBounce,
    InSine, InQuad, InCubic, InQuart, InQuint,
    InExpo, InCirc, InBack, InElastic, InBounce,
    InOutSine, InOutQuad, InOutCubic, InOutQuart, InOutQuint,
    InOutExpo, InOutCirc, InOutBack, InOutElastic, InOutBounce,
    InOutPerlin

proc easePing*(t01: float32; fn: Ease): float32 =
  let t: float32 = if t01 < 0: 0 elif t01 > 1: 1 else: t01
  case fn
  of Zero: result = easeZero(t)
  of One: result = easeOne(t)
  of Linear: result = easeLinear(t)
  of OutSine: result = easeOutSine(t)
  of OutQuad: result = easeOutQuad(t)
  of OutCubic: result = easeOutCubic(t)
  of OutQuart: result = easeOutQuart(t)
  of OutQuint: result = easeOutQuint(t)
  of OutExpo: result = easeOutExpo(t)
  of OutCirc: result = easeOutCirc(t)
  of OutBack: result = easeOutBack(t)
  of OutElastic: result = easeOutElastic(t)
  of OutBounce: result = easeOutBounce(t)
  of InSine: result = easeInSine(t)
  of InQuad: result = easeInQuad(t)
  of InCubic: result = easeInCubic(t)
  of InQuart: result = easeInQuart(t)
  of InQuint: result = easeInQuint(t)
  of InExpo: result = easeInExpo(t)
  of InCirc: result = easeInCirc(t)
  of InBack: result = easeInBack(t)
  of InElastic: result = easeInElastic(t)
  of InBounce: result = easeInBounce(t)
  of InOutSine: result = easeInoutSine(t)
  of InOutQuad: result = easeInoutQuad(t)
  of InOutCubic: result = easeInoutCubic(t)
  of InOutQuart: result = easeInoutQuart(t)
  of InOutQuint: result = easeInoutQuint(t)
  of InOutExpo: result = easeInoutExpo(t)
  of InOutCirc: result = easeInoutCirc(t)
  of InOutBack: result = easeInoutBack(t)
  of InOutElastic: result = easeInoutElastic(t)
  of InOutBounce: result = easeInoutBounce(t)
  of InOutPerlin: result = easeInoutPerlin(t)

proc easePong*(t01: float32; fn: Ease): float32 =
  1 - easePing(t01, fn)

proc easePingpong*(t01: float32; fn1, fn2: Ease): float32 =
  if t01 < 0.5:
    easePing(t01 * 2, fn1)
  else:
    easePing(1 - (t01 - 0.5) * 2, fn2)

proc easePongping*(t01: float32; fn1, fn2: Ease): float32 =
  1 - easePingpong(t01, fn1, fn2)
