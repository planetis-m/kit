import std/[assertions, syncio]
import kit/springs

proc near(a, b: float32): bool = abs(a - b) < 1e-4

block never_past:
  var s = default(Spring)
  follow s, 3, 10, 0.1
  assert s.x == 3                      # the first goal is where it begins
  s = startAt(0)
  for i in 0..<60:
    let before = s.x
    follow s, 1, 10, 1'f32 / 60
    assert s.x > before and s.x <= 1   # never past the goal
  assert s.x > 0.99

block any_rate:
  for damping in [0.2'f32, 0.7, 1]:
    var (one, many) = (startAt(2, -3), startAt(2, -3))
    follow one, 5, 8, 0.5, damping
    for i in 0..<50: follow many, 5, 8, 0.01, damping
    assert near(one.x, many.x) and near(one.v, many.v)

block swings:
  var s = startAt(0)
  var most: float32 = 0
  for i in 0..<120: most = max(most, s.follow(1, 10, 1'f32 / 60, 0.2))
  assert most > 1.3                    # past the goal
  for i in 0..<600: follow s, 1, 10, 1'f32 / 60, 0.2
  assert near(s.x, 1) and near(s.v, 0) # and there in the end

echo "ok"
