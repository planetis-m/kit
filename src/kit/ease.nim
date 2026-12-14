## `ease` — KIT's easing curves (kits/kit.ease/kit.ease.h).
##
## All arithmetic is float32, matching the C float formulas bit for bit.

import std/math
# GAP: float32 sin/cos/pow results can differ by 1 ulp from KIT's C libm
# sinf/cosf/powf at some inputs, because Nimony std/math implements its own
# fdlibm-style float32 routines instead of calling C libm; the tested curve
# values match the C formulas bit for bit.

const C_PI = 3.1415926535897932384626433832795'f32

func easeZero(t: float32): float32 = 0'f32
func easeOne(t: float32): float32 = 1'f32
func easeLinear(t: float32): float32 = t

func easeOutSine(t: float32): float32 =
  sin(t * (C_PI * 0.5'f32))
func easeOutQuad(t: float32): float32 =
  -(t * (t - 2'f32))
func easeOutCubic(t: float32): float32 =
  let f = t - 1'f32
  f * f * f + 1'f32
func easeOutQuart(t: float32): float32 =
  let f = t - 1'f32
  f * f * f * (1'f32 - t) + 1'f32
func easeOutQuint(t: float32): float32 =
  let f = t - 1'f32
  f * f * f * f * f + 1'f32
func easeOutExpo(t: float32): float32 =
  if t >= 1'f32: t else: 1'f32 - pow(2'f32, -10'f32 * t)
func easeOutCirc(t: float32): float32 =
  sqrt((2'f32 - t) * t)
func easeOutBack(t: float32): float32 =
  let f = 1'f32 - t
  1'f32 - (f * f * f - f * sin(f * C_PI))
func easeOutElastic(t: float32): float32 =
  sin(-13'f32 * (C_PI * 0.5'f32) * (t + 1'f32)) *
    pow(2'f32, -10'f32 * t) + 1'f32
func easeOutBounce(t: float32): float32 =
  if t < 4'f32 / 11'f32:
    (121'f32 * t * t) / 16'f32
  elif t < 8'f32 / 11'f32:
    (363'f32 / 40'f32 * t * t) - (99'f32 / 10'f32 * t) + 17'f32 / 5'f32
  elif t < 9'f32 / 10'f32:
    (4356'f32 / 361'f32 * t * t) - (35442'f32 / 1805'f32 * t) +
      16061'f32 / 1805'f32
  else:
    (54'f32 / 5'f32 * t * t) - (513'f32 / 25'f32 * t) + 268'f32 / 25'f32

func easeInSine(t: float32): float32 =
  1'f32 + sin((t - 1'f32) * (C_PI * 0.5'f32))
func easeInQuad(t: float32): float32 = t * t
func easeInCubic(t: float32): float32 = t * t * t
func easeInQuart(t: float32): float32 = t * t * t * t
func easeInQuint(t: float32): float32 = t * t * t * t * t
func easeInExpo(t: float32): float32 =
  if t <= 0'f32: t else: pow(2'f32, 10'f32 * (t - 1'f32))
func easeInCirc(t: float32): float32 =
  1'f32 - sqrt(1'f32 - (t * t))
func easeInBack(t: float32): float32 =
  t * t * t - t * sin(t * C_PI)
func easeInElastic(t: float32): float32 =
  sin(13'f32 * (C_PI * 0.5'f32) * t) * pow(2'f32, 10'f32 * (t - 1'f32))
func easeInBounce(t: float32): float32 =
  1'f32 - easeOutBounce(1'f32 - t)

func easeInoutSine(t: float32): float32 =
  0.5'f32 * (1'f32 - cos(t * C_PI))
func easeInoutQuad(t: float32): float32 =
  if t < 0.5'f32: 2'f32 * t * t else: (-2'f32 * t * t) + (4'f32 * t) - 1'f32
func easeInoutCubic(t: float32): float32 =
  if t < 0.5'f32:
    4'f32 * t * t * t
  else:
    let f = (2'f32 * t) - 2'f32
    0.5'f32 * f * f * f + 1'f32
func easeInoutQuart(t: float32): float32 =
  if t < 0.5'f32:
    8'f32 * t * t * t * t
  else:
    let f = t - 1'f32
    -8'f32 * f * f * f * f + 1'f32
func easeInoutQuint(t: float32): float32 =
  if t < 0.5'f32:
    16'f32 * t * t * t * t * t
  else:
    let f = (2'f32 * t) - 2'f32
    0.5'f32 * f * f * f * f * f + 1'f32
func easeInoutExpo(t: float32): float32 =
  if t <= 0'f32 or t >= 1'f32:
    t
  elif t < 0.5'f32:
    0.5'f32 * pow(2'f32, (20'f32 * t) - 10'f32)
  else:
    -0.5'f32 * pow(2'f32, (-20'f32 * t) + 10'f32) + 1'f32
func easeInoutCirc(t: float32): float32 =
  if t < 0.5'f32:
    0.5'f32 * (1'f32 - sqrt(1'f32 - 4'f32 * (t * t)))
  else:
    0.5'f32 * (sqrt(-((2'f32 * t) - 3'f32) * ((2'f32 * t) - 1'f32)) + 1'f32)
func easeInoutBack(t: float32): float32 =
  if t < 0.5'f32:
    let f = 2'f32 * t
    0.5'f32 * (f * f * f - f * sin(f * C_PI))
  else:
    let f = 1'f32 - (2'f32 * t - 1'f32)
    0.5'f32 * (1'f32 - (f * f * f - f * sin(f * C_PI))) + 0.5'f32
func easeInoutElastic(t: float32): float32 =
  if t < 0.5'f32:
    0.5'f32 * sin(13'f32 * (C_PI * 0.5'f32) * (2'f32 * t)) *
      pow(2'f32, 10'f32 * ((2'f32 * t) - 1'f32))
  else:
    0.5'f32 * (sin(-13'f32 * (C_PI * 0.5'f32) * ((2'f32 * t - 1'f32) + 1'f32)) *
      pow(2'f32, -10'f32 * (2'f32 * t - 1'f32)) + 2'f32)
func easeInoutBounce(t: float32): float32 =
  if t < 0.5'f32: 0.5'f32 * easeInBounce(t * 2'f32)
  else: 0.5'f32 * easeOutBounce(t * 2'f32 - 1'f32) + 0.5'f32
func easeInoutPerlin(t: float32): float32 =
  let t3 = t * t * t
  let t4 = t3 * t
  let t5 = t4 * t
  6'f32 * t5 - 15'f32 * t4 + 10'f32 * t3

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
  let t = if t01 < 0'f32: 0'f32 elif t01 > 1'f32: 1'f32 else: t01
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
  1'f32 - ping(t01, fn)

proc pingpong*(t01: float32; fn1, fn2: string): float32 =
  if t01 < 0.5'f32:
    ping(t01 * 2'f32, fn1)
  else:
    ping(1'f32 - (t01 - 0.5'f32) * 2'f32, fn2)

proc pongping*(t01: float32; fn1, fn2: string): float32 =
  1'f32 - pingpong(t01, fn1, fn2)
