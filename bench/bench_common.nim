## Deterministic inputs and timing harness shared by the vector benchmarks.

import std/[monotimes, syncio]

const
  Count* = 4096
  WarmupRuns* = 3
  MeasuredRuns* = 31
  CpuWarmupNs*: int64 = 500_000_000

proc component*(i, k: int): float32 =
  let n = (i * 53 + k * 97 + 11) mod 199
  result = float32(n - 99) / 64

proc mouseX*(i: int): float32 =
  let n = (i * 29 + 7) mod 201
  result = float32(n - 100) / 100

proc mouseY*(i: int): float32 =
  let n = (i * 31 + 3) mod 203
  result = float32(n - 101) / 101

proc ringAngle*(i: int): float32 =
  let n = (i * 37) mod 628
  result = float32(n) / 100

proc ringRadius*(i: int): float32 =
  let n = (i * 13 + 5) mod 33
  result = float32(n) / 16 + 0.5

proc cpuWarmup*() =
  let start = getMonoTime().ticks
  var now = start
  while now - start < CpuWarmupNs:
    now = getMonoTime().ticks

proc sortSamples(a: var array[MeasuredRuns, int64]) =
  for i in 0 ..< MeasuredRuns - 1:
    var minIdx = i
    for j in i + 1 ..< MeasuredRuns:
      if a[j] < a[minIdx]:
        minIdx = j
    if minIdx != i:
      let tmp = a[i]
      a[i] = a[minIdx]
      a[minIdx] = tmp

template measureKernel*(name: string; elems: int; body: untyped) =
  block:
    var checksum: float32 = 0
    for rep in 0 ..< WarmupRuns:
      checksum += body
    var samples: array[MeasuredRuns, int64] =
      default(array[MeasuredRuns, int64])
    for rep in 0 ..< MeasuredRuns:
      let t0 = getMonoTime().ticks
      let value: float32 = body
      let t1 = getMonoTime().ticks
      samples[rep] = t1 - t0
      checksum += value
    sortSamples(samples)
    let minNs = float64(samples[0]) / float64(elems)
    let medNs = float64(samples[MeasuredRuns div 2]) / float64(elems)
    let maxNs = float64(samples[MeasuredRuns - 1]) / float64(elems)
    echo name, "  median_ns=", medNs, "  min_ns=", minNs,
      "  max_ns=", maxNs, "  checksum=", checksum
