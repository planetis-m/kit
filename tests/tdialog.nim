import std/[assertions, syncio]
import kit/dialog

proc main() {.raises.} =
  # prompt rejects no labels or more than five before showing anything
  assert prompt("Alert", "body", []) == 0
  assert prompt("Alert", "body", ["1", "2", "3", "4", "5", "6"]) == 0
  assert prompt("Fatal", "body", [], Error, callstack = true) == 0
  echo "ok"

try:
  main()
except:
  quit "FAILURE: tdialog"
