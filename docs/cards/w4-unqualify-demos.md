# Task card: w4-unqualify-demos (drop needless module qualifiers, demos)

You are `w4-unqualify-demos`, one of several agents working on the KIT →
Nimony port. Read `AGENTS.md`, then in `docs/PORTING.md` the sections *Names
and service access* and *Layer 4: dd, debugdraw* (both just updated; they
are your rule), then the skills `nim-style-guide` and `nimony-porting`.

## Problem

The Wave 3 demos write `dd.` on every debug-draw name: `dd.Vec3`,
`dd.Camera`, `dd.GizmoDesc`, `dd.ddCyan`, `dd.ddPi`, `dd.dd3`, `dd.add3`,
`dd.color`, `dd.rgba`, `dd.label`, … The lead checked on this Nimony that
types, constants, helpers and most procs compile unqualified through
`import kit`. Only the 24 procs that `src/kit/debugdraw.nim` also exports
(`aabb aabbCorners axes boid box camera capsule circle cone diamond frustum
grid line lineDashed normal obb point position positionDir prism ray sphere
sphereEx triangle`) give "ambiguous call" unqualified.

## You own

- `demos/demo11_dd.nim`, `demos/demo11_bvh.nim`
- `demos/ddconsole.nim` and `demos/meshdemo.nim` if they exist and carry the
  same pattern

## Do

- Remove every `dd.` qualifier the compiler does not need. Keep `dd.` only
  where the unqualified call is ambiguous, which should be the 24 procs
  above. The compiler decides: if you are unsure about a name, try it
  unqualified and keep the qualifier only when you get "ambiguous call".
- Readability matters as much as the count. Where removing the qualifier
  makes a name unclear in context (a local variable or parameter shadows it,
  or a generic name like `color`/`label` reads wrong at that spot), say so in
  the report. Don't invent a workaround or rename anything.
- Leave KIT's own service qualifiers alone (`render.`, `app.`, `mouse.`,
  `keyboard.`, `mesh.`, `syncio.quit`, `stdrandom.`, …). Those mirror KIT's
  C struct calls.
- `import kit/dd  # GAP: …` stays in a file only while that file still has a
  `dd.` call. If none is left, delete that import line.
- No behaviour change: this is a pure rename at call sites. Don't touch
  `src/`.

## Acceptance

```sh
sh demos/run3.sh
grep -noE '\bdd\.[A-Za-z0-9]+' demos/demo11_dd.nim demos/demo11_bvh.nim
```

`run3.sh` must report 4 passed (it builds in `nimcache/w3-demos*`; that is
fine, as no one else uses it now). Every remaining `grep` hit must be one of
the 24 procs. Put the count before and after in the report.
