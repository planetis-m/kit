## KIT's elapsed-time service, seeded at module import.

{.feature: "assumeSync".}

import std/times

var clockStart: int64 = 0

proc nowNs(): int64 =
  let t = getTime()
  result = seconds(t) * 1_000_000_000 + int64(nanosecond(t))

proc elapsedDt(): uint64 =
  if clockStart != 0:
    result = cast[uint64](nowNs() - clockStart)
  else:
    # KIT returns the absolute clock value on the first call.
    clockStart = nowNs()
    result = 0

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
