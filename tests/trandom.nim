import std/[assertions, syncio, math]
import std/random as stdrandom
import kit/random

# KIT's random AUTOTEST (kit.c:728), with a fixed seed so the run is
# deterministic: four coins ORed together, and a float draw that reaches max.
random.seed(1)
let b1 = random.coin()
let b2 = random.coin()
let b3 = random.coin()
let b4 = random.coin()
assert b1 or b2 or b3 or b4
var calls = 0
let maxF: float64 = 5
var last = random.rand(maxF)
inc calls
while last != maxF:
  last = random.rand(maxF)
  inc calls
  assert calls < 100000

# Concrete seeded values from the stdlib generator (seed 12345).
random.seed(12345)
assert not random.coin()
assert random.rand(100) == 3
let ff = random.rand(maxF)
assert abs(ff - 1.112294721981723) < 0.000001
let bounds: Slice[float64] = 1'f64 .. 5'f64
let rr = random.rand(bounds)
assert abs(rr - 4.646138323723295) < 0.000001

# rand(max: float64) draws once and clamps to [0, max]; check it consumes the
# same draws as the stdlib generator would.
random.seed(777)
var refState = stdrandom.initRand(777)
discard stdrandom.next(refState)
let unit: float64 = 1
let limit: float64 = 5
for i in 0 ..< 200:
  let got = random.rand(limit)
  let v = stdrandom.rand(refState, unit) * (limit + 0.1)
  let expected: float64 = if v < 0: 0 elif v > limit: limit else: v
  assert got == expected
let gotInt = random.rand(100)
let expInt = stdrandom.rand(refState, 100)
assert gotInt == expInt

# deterministic sequences for a fixed seed
random.seed(12345)
let ri1 = random.rand(100)
let rf1 = random.rand(limit)
let rb1 = random.coin()
random.seed(12345)
assert random.rand(100) == ri1
assert random.rand(limit) == rf1
assert random.coin() == rb1

# bounds
assert random.rand(0) == 0
assert random.rand(-1) == 0
let lowHigh: Slice[float64] = 1'f64 .. 5'f64
let highLow: Slice[float64] = 5'f64 .. 1'f64
for i in 0 ..< 200:
  let v = random.rand(6)
  assert v >= 0 and v <= 6
  let f = random.rand(limit)
  assert f >= 0 and f <= limit
  let r = random.rand(lowHigh)
  assert r >= 1 and r <= 5
  let r2 = random.rand(highLow)
  assert r2 >= 1 and r2 <= 5
let zero: float64 = 0
let z = random.rand(zero)
assert z == 0
let same: Slice[float64] = 2'f64 .. 2'f64
let r3 = random.rand(same)
assert r3 == 2

var sawTrue = false
var sawFalse = false
for i in 0 ..< 64:
  if random.coin():
    sawTrue = true
  else:
    sawFalse = true
assert sawTrue and sawFalse

echo "ok"
