import std/[assertions, syncio]
import kit/ffi/vendor

{.passC: "-I" & KitDir & "/3rd".}
{.passL: "-lm".}
{.compile: KitDir & "/../kit-nimony/tests/c/tspike_glue.c".}

proc stbi_failure_reason(): nil cstring {.importc: "stbi_failure_reason", cdecl.}

let reason = stbi_failure_reason()
assert reason == nil
echo "ok"
