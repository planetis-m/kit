## KIT's backtrace helper: the Linux `backtrace`/`backtrace_symbols` path.

import std/strutils
import kit/ffi/sdl_runtime

func pad3(n: int): string =
  result = ""
  if n < 10:
    result.add "00"
  elif n < 100:
    result.add '0'
  result.addInt n

func hexLower(v: uint64): string =
  const digits = "0123456789abcdef"
  if v == 0'u64:
    result = "0"
  else:
    result = ""
    var x = v
    while x != 0'u64:
      result.add digits[int(x and 0xF'u64)]
      x = x shr 4
    var i = 0
    var j = result.len - 1
    while i < j:
      let tmp = result[i]
      result[i] = result[j]
      result[j] = tmp
      inc i
      dec j

proc appendEntry(buf: var string; number: int; frame: nil pointer; sym: ptr cchar) =
  let rawSym = if sym == nil: "??" else: $cast[cstring](sym)
  # KIT truncates each symbol after the first ')'; if there is none it
  # dereferences NULL. Keep the whole symbol in that case.
  var shortSym = rawSym
  let close = rawSym.find(')')
  if close >= 0:
    shortSym = substr(rawSym, 0, close)
  buf.add pad3(number)
  buf.add ": 0x"
  buf.add hexLower(cast[uint64](frame))
  buf.add ' '
  buf.add shortSym
  buf.add '\n'

proc trace*(depth: int): string =
  result = ""
  when defined(linux):
    const maxTraces = 96
    var traces = depth
    var reverse = false
    if traces < 0:
      traces = -traces
      reverse = true
    if traces != 0:
      if traces > maxTraces:
        traces = maxTraces
      var stacks = default(array[maxTraces + 1, nil pointer])
      let actual = int(backtrace(addr stacks[0], cint(traces)))
      if actual > 0:
        let symbols = backtrace_symbols(addr stacks[0], cint(actual))
        if symbols != nil:
          var number = 0
          if not reverse:
            for i in 1 ..< actual:
              if symbols[i] != nil:
                inc number
                appendEntry(result, number, stacks[i], symbols[i])
          else:
            var i = actual - 1
            while i >= 1:
              if symbols[i] != nil:
                inc number
                appendEntry(result, number, stacks[i], symbols[i])
              dec i
          free(cast[nil pointer](symbols))
