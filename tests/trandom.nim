import std/[assertions, syncio, math]
import std/random as stdrandom
import kit/random

# KIT's random AUTOTEST (kit.c:728), with a fixed seed so the run is
# deterministic: four booleans ORed together, and a floating(5) that reaches 5.
random.seed(1)
let b1 = random.boolean()
let b2 = random.boolean()
let b3 = random.boolean()
let b4 = random.boolean()
assert b1 or b2 or b3 or b4
var calls = 0
var last = random.floating(5)
inc calls
while last != 5:
  last = random.floating(5)
  inc calls
  assert calls < 100000

# Concrete seeded values from the stdlib generator (seed 12345).
random.seed(12345)
assert not random.boolean()
assert random.integer(100) == 3
let ff = random.floating(5)
assert abs(ff - 1.112294721981723) < 0.000001
let rr = random.range(1, 5)
assert abs(rr - 4.646138323723295) < 0.000001

# floating() draws once and clamps to [0, max]; check it consumes the same
# draws as the stdlib generator would.
random.seed(777)
var refState = stdrandom.initRand(777)
discard stdrandom.next(refState)
let unit: float64 = 1
let limit: float64 = 5
for i in 0 ..< 200:
  let got = random.floating(limit)
  let v = stdrandom.rand(refState, unit) * (limit + 0.1)
  let expected = if v < 0: 0.0 elif v > limit: limit else: v
  assert got == expected
let gotInt = random.integer(100)
let expInt = stdrandom.rand(refState, 100)
assert gotInt == expInt

# deterministic sequences for a fixed seed
random.seed(12345)
let ri1 = random.integer(100)
let rf1 = random.floating(5)
let rb1 = random.boolean()
random.seed(12345)
assert random.integer(100) == ri1
assert random.floating(5) == rf1
assert random.boolean() == rb1

# bounds
assert random.integer(0) == 0
assert random.integer(-1) == 0
for i in 0 ..< 200:
  let v = random.integer(6)
  assert v >= 0 and v <= 6
  let f = random.floating(5)
  assert f >= 0 and f <= 5
  let r = random.range(1, 5)
  assert r >= 1 and r <= 5
  let r2 = random.range(5, 1)
  assert r2 >= 1 and r2 <= 5
let z = random.floating(0)
assert z == 0
let r3 = random.range(2, 2)
assert r3 == 2

var sawTrue = false
var sawFalse = false
for i in 0 ..< 64:
  if random.boolean():
    sawTrue = true
  else:
    sawFalse = true
assert sawTrue and sawFalse

echo "ok"
