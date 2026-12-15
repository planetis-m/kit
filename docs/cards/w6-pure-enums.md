# Task card: w6-pure-enums (prefixed enums to pure enums)

You are `w6-pure-enums`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md` (its enum bullet is your rule), then the
skills `nim-style-guide` (naming: pure enums use PascalCase values) and
`nimony-porting`.

## Problem

The port's enums are non-pure with prefixed values. The rule is now
`{.pure.}` enums with unprefixed PascalCase values, written unqualified at
the use site.

## Conversions (ordinals unchanged)

| File | Enum | Old values → new |
|---|---|---|
| `src/kit/ddgizmo.nim` | `GizmoAxis*` | `ddGizmoAxisNone, …X, …Y, …Z, …Xy, …Xz, …Yz, …All, …View` → `None, X, Y, Z, Xy, Xz, Yz, All, View` (keep the explicit `= 0 … = 8` and the comments) |
| `src/kit/xml.nim` | `PathKind` | `pkNone, pkNode, pkText` → `None, Node, Text` |
| `tests/tddcore.nim` | `Backend` | `bkC, bkNim, bkDebug` → `C, Nim, Debug` |
| `tests/tddgizmo.nim` | `UpdateKind` | `ukTranslate, ukTranslate2D, ukRotate, ukRotate2D, ukScale` → `Translate, Translate2D, Rotate, Rotate2D, Scale` |

Add `{.pure.}` to each (`GizmoAxis* {.pure.} = enum`) and rename every use,
including comments that name the value.

## Unqualified vs qualified

Write the bare value (`X`, `Node`) wherever Nimony knows the expected type:
a proc parameter, an object field, a typed `var`/`let`, a `case` subject,
a comparison with a typed operand. Write `GizmoAxis.X` only where nothing
gives the type (`let a = GizmoAxis.X`, `for a in GizmoAxis`, an array
literal's first element). Another agent is adding pure enums `Key`,
`MouseInput` and `GamepadInput` to `src/kit/input.nim` right now; they also
have values named `X` and `Y`, so a bare `X` with no type context will
become ambiguous in files that `import kit` (`demos/demo11_dd.nim`). Don't wait for them: just follow the rule above
strictly, and a bare value will stay unambiguous.

If a rename collides with something else in scope ("ambiguous", "redefinition"
or a local/proc of the same name) and the expected type doesn't settle it,
qualify that use and list it in your report. Don't rename the other thing.
If Nimony rejects a form the rule says should work, write it naturally, mark
`# GAP: …`, add a Gaps row in `docs/PORTING.md`, draft a report with
`nimony-bug-reporting`, and tell the lead.

No behaviour change and no other edits.

## You own

- `src/kit/ddgizmo.nim`, `src/kit/xml.nim`, `tests/tddcore.nim`,
  `tests/tddgizmo.nim`, `demos/demo11_dd.nim` (enum uses only)

Not yours: `src/kit/input.nim`, `keyboard.nim`, `mouse.nim`, `gamepad.nim`,
`tests/tinput.nim`, `tests/tkit.nim` (another agent is editing them). If
`demos/demo11_dd.nim` won't build because of their in-progress change,
build the tests and `ddgizmo`/`xml` users only and say so.

## Build

Use `--nimcache:nimcache/w6-pure-enums` (`-rel` for release).

## Acceptance

```sh
for t in tddgizmo tddcore txml; do
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w6-pure-enums -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w6-pure-enums-rel -p:src tests/$t.nim
done
nimony c --nimcache:nimcache/w6-pure-enums -p:src demos/demo11_dd.nim
grep -rnE '\b(ddGizmoAxis[A-Za-z]+|pk(None|Node|Text)|bk(C|Nim|Debug)|uk[A-Z][A-Za-z0-9]*)\b' src demos tests   # no hits
```

Report: each file's qualified uses and why, any collisions or gaps, and the
exact commands above with their output.
