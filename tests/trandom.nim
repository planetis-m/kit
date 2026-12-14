import std/[assertions, syncio, math]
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
var last = random.floating(5.0)
inc calls
while last != 5.0:
  last = random.floating(5.0)
  inc calls
  assert calls < 100000
assert calls == 8

# Concrete seeded values from the C source (seed 12345).
random.seed(12345)
assert random.boolean()
assert random.integer(100) == 4
let ff = random.floating(5.0)
assert abs(ff - 0.276055187'f64) < 0.000001'f64
let rr = random.range(1.0, 5.0)
assert abs(rr - 3.54821824'f64) < 0.000001'f64

# deterministic sequences for a fixed seed
random.seed(12345)
let ri1 = random.integer(100)
let rf1 = random.floating(5.0)
let rb1 = random.boolean()
random.seed(12345)
assert random.integer(100) == ri1
assert random.floating(5.0) == rf1
assert random.boolean() == rb1

# bounds
assert random.integer(0) == 0
for i in 0 ..< 200:
  let v = random.integer(6)
  assert v >= 0 and v <= 6
  # KIT bug: SDL_clamp evaluates SDL_randf() up to three times, so the
  # returned value can exceed max by less than 0.1 (but never negative here).
  let f = random.floating(5.0)
  assert f >= 0.0 and f < 5.1
  let r = random.range(1.0, 5.0)
  assert r >= 1.0 and r < 5.1
  let r2 = random.range(5.0, 1.0)
  assert r2 >= 1.0 and r2 < 5.1
let z = random.floating(0.0)
assert z >= 0.0 and z < 0.1
let r3 = random.range(2.0, 2.0)
assert r3 >= 2.0 and r3 < 2.1

var sawTrue = false
var sawFalse = false
for i in 0 ..< 64:
  if random.boolean():
    sawTrue = true
  else:
    sawFalse = true
assert sawTrue and sawFalse

echo "ok"
