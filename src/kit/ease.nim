## `ease` — KIT's easing curves (kits/kit.ease/kit.ease.h).
##
## All arithmetic is float32, matching the C float formulas bit for bit.

import std/math
# GAP: float32 sin/cos/pow results can differ by 1 ulp from KIT's C libm
# sinf/cosf/powf at some inputs, because Nimony std/math implements its own
# fdlibm-style float32 routines instead of calling C libm; the tested curve
# values match the C formulas bit for bit.

const C_PI: float32 = 3.1415926535897932384626433832795

func easeZero(t: float32): float32 = 0
func easeOne(t: float32): float32 = 1
func easeLinear(t: float32): float32 = t

func easeOutSine(t: float32): float32 =
  sin(t * (C_PI * 0.5))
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
  1 - (f * f * f - f * sin(f * C_PI))
func easeOutElastic(t: float32): float32 =
  sin(-13 * (C_PI * 0.5) * (t + 1)) *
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
  1 + sin((t - 1) * (C_PI * 0.5))
func easeInQuad(t: float32): float32 = t * t
func easeInCubic(t: float32): float32 = t * t * t
func easeInQuart(t: float32): float32 = t * t * t * t
func easeInQuint(t: float32): float32 = t * t * t * t * t
func easeInExpo(t: float32): float32 =
  if t <= 0: t else: pow(2, 10 * (t - 1))
func easeInCirc(t: float32): float32 =
  1 - sqrt(1 - (t * t))
func easeInBack(t: float32): float32 =
  t * t * t - t * sin(t * C_PI)
func easeInElastic(t: float32): float32 =
  sin(13 * (C_PI * 0.5) * t) * pow(2, 10 * (t - 1))
func easeInBounce(t: float32): float32 =
  1 - easeOutBounce(1 - t)

func easeInoutSine(t: float32): float32 =
  0.5 * (1 - cos(t * C_PI))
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
    0.5 * (f * f * f - f * sin(f * C_PI))
  else:
    let f = 1 - (2 * t - 1)
    0.5 * (1 - (f * f * f - f * sin(f * C_PI))) + 0.5
func easeInoutElastic(t: float32): float32 =
  if t < 0.5:
    0.5 * sin(13 * (C_PI * 0.5) * (2 * t)) *
      pow(2, 10 * ((2 * t) - 1))
  else:
    0.5 * (sin(-13 * (C_PI * 0.5) * ((2 * t - 1) + 1)) *
      pow(2, -10 * (2 * t - 1)) + 2)
func easeInoutBounce(t: float32): float32 =
  if t < 0.5: 0.5 * easeInBounce(t * 2)
  else: 0.5 * easeOutBounce(t * 2 - 1) + 0.5
func easeInoutPerlin(t: float32): float32 =
  let t3 = t * t * t
  let t4 = t3 * t
  let t5 = t4 * t
  6 * t5 - 15 * t4 + 10 * t3

# KIT's ease_ping table. Empty names are its NULL sentinels; the start index
# shortcut skips directly to the out.*, in.* or inout.* group.
const EaseNames: array[38, string] = [
  "zero", "one", "linear", "",
  "out.sine", "out.quad", "out.cubic", "out.quart", "out.quint",
  "out.expo", "out.circ", "out.back", "out.elastic", "out.bounce", "",
  "in.sine", "in.quad", "in.cubic", "in.quart", "in.quint",
  "in.expo", "in.circ", "in.back", "in.elastic", "in.bounce", "",
  "inout.sine", "inout.quad", "inout.cubic", "inout.quart", "inout.quint",
  "inout.expo", "inout.circ", "inout.back", "inout.elastic", "inout.bounce",
  "inout.perlin", ""
]

func evalEase(index: int; t: float32): float32 =
  case index
  of 0: easeZero(t)
  of 1: easeOne(t)
  of 2: easeLinear(t)
  of 4: easeOutSine(t)
  of 5: easeOutQuad(t)
  of 6: easeOutCubic(t)
  of 7: easeOutQuart(t)
  of 8: easeOutQuint(t)
  of 9: easeOutExpo(t)
  of 10: easeOutCirc(t)
  of 11: easeOutBack(t)
  of 12: easeOutElastic(t)
  of 13: easeOutBounce(t)
  of 15: easeInSine(t)
  of 16: easeInQuad(t)
  of 17: easeInCubic(t)
  of 18: easeInQuart(t)
  of 19: easeInQuint(t)
  of 20: easeInExpo(t)
  of 21: easeInCirc(t)
  of 22: easeInBack(t)
  of 23: easeInElastic(t)
  of 24: easeInBounce(t)
  of 26: easeInoutSine(t)
  of 27: easeInoutQuad(t)
  of 28: easeInoutCubic(t)
  of 29: easeInoutQuart(t)
  of 30: easeInoutQuint(t)
  of 31: easeInoutExpo(t)
  of 32: easeInoutCirc(t)
  of 33: easeInoutBack(t)
  of 34: easeInoutElastic(t)
  of 35: easeInoutBounce(t)
  of 36: easeInoutPerlin(t)
  else: t

proc ping*(t01: float32; fn: string): float32 =
  let t: float32 = if t01 < 0: 0 elif t01 > 1: 1 else: t01
  # KIT reads fn[2] without a length check; treat a short name as not "inout".
  var i = 0
  if fn.len >= 2 and fn[0] == 'o' and fn[1] == 'u':
    i = 4
  elif fn.len >= 1 and fn[0] == 'i':
    if fn.len >= 3 and fn[2] == 'o':
      i = 26
    else:
      i = 15
  result = t01
  var searching = true
  while i < EaseNames.len and searching:
    if EaseNames[i].len == 0:
      searching = false
    elif EaseNames[i] == fn:
      result = evalEase(i, t)
      searching = false
    else:
      inc i

proc pong*(t01: float32; fn: string): float32 =
  1 - ping(t01, fn)

proc pingpong*(t01: float32; fn1, fn2: string): float32 =
  if t01 < 0.5:
    ping(t01 * 2, fn1)
  else:
    ping(1 - (t01 - 0.5) * 2, fn2)

proc pongping*(t01: float32; fn1, fn2: string): float32 =
  1 - pingpong(t01, fn1, fn2)
