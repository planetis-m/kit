## KIT's elapsed-time service, with the first call returning the absolute
## wall-clock value and a module-init call to seed the clock.

{.feature: "assumeSync".}

import std/times

var clockStart: int64 = 0
var clockNow: int64 = 0

proc nowNs(): int64 =
  let t = getTime()
  result = seconds(t) * 1_000_000_000 + int64(nanosecond(t))

proc elapsedDt(): uint64 =
  # KIT bug: the first call returns the absolute clock value instead of a
  # delta.
  if clockStart != 0:
    clockNow = nowNs()
    result = cast[uint64](clockNow - clockStart)
  else:
    clockStart = nowNs()
    result = cast[uint64](clockStart)

proc ns*(): uint64 =
  result = elapsedDt()

proc us*(): uint64 =
  result = ns() div 1000

proc ms*(): float64 =
  result = float64(ns()) / 1e6

proc ss*(): float64 =
  result = float64(ns()) / 1e9

proc mm*(): float64 =
  result = float64(int(ss() / 60) mod 60)

proc hh*(): float64 =
  result = float64(int(ss() / 3600) mod 24)

discard ns()
