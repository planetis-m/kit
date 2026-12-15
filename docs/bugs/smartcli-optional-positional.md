# `cliapp` has no optional positional argument

Nimony 0.6.5, commit `2efa162f`, Linux amd64, GCC 16.2.1, C backend (`nimony c`).

`std/smartcli`'s `cliapp` treats every non-variadic entry under `Arguments:`
as required. A positional argument marked optional in `Usage:` still makes
the generated parser call `cliMissingArguments` when it is omitted, so a
program cannot declare an optional single positional argument with a default.

## Reproduction

Save the file in an empty directory and run the command below.

`optional_positional.nim`:

```nim
import std/[assertions, smartcli]

let options = cliapp("""Tool
Usage: tool [FILTER]
Arguments:
  FILTER  Optional filter
""")
assert options.filter == ""
```

Command:

```sh
nimony c -r --nimcache:nimcache optional_positional.nim
```

## Actual

```
[Error] missing arguments
Tool
Usage: tool [FILTER]
Arguments:
  FILTER  Optional filter
FAILURE: <nimcache>/c/<hash>/optional_positional
```

The run exits with status 1.

## Expected

The parser accepts the missing positional argument and leaves
`options.filter` empty, so the program can apply its own default. Providing
`FILTER` should still fill `options.filter`; only omitting it should succeed.

## Notes

- `doc/language.md` and `doc/differences.md` do not mention optional
  positional arguments for `cliapp`.
- `lib/std/deps/smartcli.nim` (`requiredArguments`) counts every
  non-variadic positional as required; there is no spec syntax for an
  optional positional. The existing `tsmartcli_variadic*.nim` tests only
  cover a trailing variadic argument, which accepts zero or more values.
- Workaround used in `demos/demo02_list.nim`: declare `FILTER...` (a
  variadic argument) and use its first element or a default when it is
  empty. This also accepts extra positionals, so the demo rejects more than
  one itself.
