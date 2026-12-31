import std/[assertions, strutils, syncio]
import kit/private/trace

proc main() {.raises.} =
  assert trace(0) == ""
  # GAP: native traces are empty, because the objects have no unwind tables;
  # not filed.
  when not defined(nimNativeBackend):
    let tr = trace(16)
    assert tr.len > 0
    assert tr.startsWith("001: 0x")
    assert tr[tr.len - 1] == '\n'
    assert trace(-16).len > 0
    assert trace(-1000).len > 0
  # One frame is trace's own, which is skipped.
  assert trace(1) == ""
  assert trace(-1) == ""
  # Depths past the 96-frame buffer are clamped to it.
  assert count(trace(1000), '\n') <= 95
  assert count(trace(-1000), '\n') <= 95
  echo "ok"

try:
  main()
except:
  quit "FAILURE: ttrace"
