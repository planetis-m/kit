import std/[assertions, strutils, syncio]
import kit/private/trace

proc main() {.raises.} =
  assert trace(0) == ""
  let tr = trace(16)
  assert tr.len > 0
  assert tr.startsWith("001: 0x")
  assert tr[tr.len - 1] == '\n'
  assert trace(-16).len > 0
  echo "ok"

try:
  main()
except:
  quit "FAILURE: ttrace"
