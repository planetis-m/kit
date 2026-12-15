# Varargs followed by defaulted parameters rejects calls that pass only varargs arguments

Not filed: unverified whether Nim 2 accepts these calls (check before filing). The port no longer hits it: `dialog.prompt` takes `openArray[string]` labels.

Nimony 0.6.5, commit `2efa162f`, Linux amd64, C backend (`nimony c`).

A proc with a `varargs` parameter followed by defaulted parameters rejects a
positional call that passes only arguments for the `varargs` slot:
`prompt(title, message: string; labels: varargs[string]; severity = Info;
callstack = false)` cannot be called as `prompt("Alert", "body", "Ok")`.
Nimony reserves the two trailing parameters for positional arguments even when
their defaults are available, then reports that `"Ok"` is not a `Severity`.
The same call works when `severity` is passed by name.

## Reproduction

Save the file in an empty directory and run the command below.

`varargs_trailing_default.nim`:

```nim
import std/syncio

type Severity {.pure.} = enum
  Info
  Error

proc prompt(title, message: string; labels: varargs[string];
    severity = Info; callstack = false): int =
  echo title, " ", message, " labels=", labels.len,
    " severity=", ord(severity), " callstack=", callstack
  result = labels.len

discard prompt("Alert", "body", "Ok")
discard prompt("Alert", "body", "No", "Yes")
```

`control_named.nim`:

```nim
import std/syncio

type Severity {.pure.} = enum
  Info
  Error

proc prompt(title, message: string; labels: varargs[string];
    severity = Info; callstack = false): int =
  echo title, " ", message, " labels=", labels.len,
    " severity=", ord(severity), " callstack=", callstack
  result = labels.len

discard prompt("Alert", "body", "Ok", severity = Info)
discard prompt("Alert", "body", "No", "Yes", severity = Info)
```

## Actual

```
$ nimony c -r varargs_trailing_default.nim
varargs_trailing_default.nim(13, 15) Error: Type mismatch at [position]
prompt("Alert", "body", "Ok")
[3] expected: Severity but got: string (declared in varargs_trailing_default.nim(7, 1))
varargs_trailing_default.nim(14, 15) Error: Type mismatch at [position]
prompt("Alert", "body", "No", "Yes")
[3] expected: Severity but got: string (declared in varargs_trailing_default.nim(7, 1))
nifmake: command failed (exit code 1): <nimony>/bin/nimsem --base:. --define:nimNativeAlloc --nimcache:<nimcache> --stdcachedir:<stdcache> --optionkey:CD51B1E1FE257BB88A617FD1BF679FE9C6435B6A m --isMain <nimcache>/var22pi7e1.3o3z091.p.nif
FAILURE: <nimony>/bin/nifmake --base:. -j run --done:0,50 <nimcache>/var22pi7e1.build.nif
```

`control_named.nim` builds and prints:

```
Alert body labels=1 severity=0 callstack=false
Alert body labels=2 severity=0 callstack=false
```

## Expected

Both calls compile and print `Alert body labels=1 severity=0 callstack=false`
and `Alert body labels=2 severity=0 callstack=false`. The trailing parameters
have defaults, so all positional arguments after `message` belong to `labels`.

## Cause

`varargsSlotEnd` in `src/nimony/sigmatch.nim` computes
`argsLen - trailingParams`, counting every parameter after the varargs slot
even when it has a default value, instead of only the trailing parameters the
call supplies positionally.

## Workaround

Pass a later parameter by name, for example
`prompt("Alert", "body", "Ok", severity = Info)`.
