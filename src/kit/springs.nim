## Damped springs: numbers that follow a goal. Steps are exact, not integrated:
## any goal gives the same motion at any rate.

import std/math

type
  Spring* = object
    x*, v*: float32           ## where it is, and how fast it moves
    known: bool

func startAt*(x: float32; v: float32 = 0): Spring = Spring(x: x, v: v, known: true)
  ## Begins there. Without it a `Spring` begins at its first goal.

func follow*(s: var Spring; goal, pace, dt: float32; damping: float32 = 1): float32 {.discardable.} =
  ## Goes on for `dt` seconds and returns `x`. `pace` is in radians a second.
  ## With a `damping` below 1 it swings past the goal before it settles.
  if not s.known:
    s.known = true
    s.x = goal
  let off = s.x - goal
  if damping >= 1:
    let fade = exp(-pace * dt)
    let speed = s.v + pace * off
    s.x = goal + (off + speed * dt) * fade
    s.v = (s.v - speed * pace * dt) * fade
  else:
    let decay = damping * pace
    let fade = exp(-decay * dt)
    let wave = pace * sqrt(1 - damping * damping)
    let aside = (s.v + decay * off) / wave
    let (n, c) = (sin(wave * dt), cos(wave * dt))
    s.x = goal + (off * c + aside * n) * fade
    s.v = ((aside * wave - decay * off) * c - (off * wave + decay * aside) * n) * fade
  result = s.x
