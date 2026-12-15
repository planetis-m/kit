# Task card: w4-unqualify-tests (drop needless module qualifiers, tests)

You are `w4-unqualify-tests`, one of several agents working on the KIT →
Nimony port. Read `AGENTS.md`, then in `docs/PORTING.md` the sections *Names
and service access* and *Layer 4: dd, debugdraw* (both just updated; they
are your rule), then the skills `nim-style-guide`, `nim-testing` and
`nimony-porting`.

## Problem

Tests qualify debug-draw names that need no qualifier: `tests/tkit.nim`
writes `dd.color(dd.ddRed)`, `dd.line(dd.dd3(0, 0, 0), …)`,
`dd.createContext`, …; `tests/tddcore.nim` writes `ddcore.setViewport`,
`ddcore.setStyle`, `ddcore.setGroup`, … The lead checked on this Nimony that
types, constants, helpers and most procs compile unqualified. Only the 24
procs that `src/kit/debugdraw.nim` also exports (`aabb aabbCorners axes boid
box camera capsule circle cone diamond frustum grid line lineDashed normal
obb point position positionDir prism ray sphere sphereEx triangle`) give
"ambiguous call" unqualified.

## You own

- `tests/tkit.nim`, `tests/tddcore.nim`, `tests/tddgizmo.nim`

## Do

- Remove every module qualifier on `dd`/`ddcore`/`ddgizmo` names that the
  compiler does not need. The compiler decides: if you are unsure about a
  name, try it unqualified and keep the qualifier only when you get
  "ambiguous call".
- Exception for readability: `tddcore` draws each scene through two
  back ends (`of bkCore: ddcore.line(…)` / `of bkDebug: debugdraw.line(…)`).
  Keep both qualifiers in those parallel pairs. The contrast is the point of
  the test. Keep `debugdraw.` everywhere, since that is KIT's service name.
- Leave KIT service qualifiers alone (`render.`, `color.r`, `imgui.`,
  `kit.`, …).
- `import kit/dd  # GAP: …` in `tkit.nim` stays only while a `dd.` call is
  left in that file. If none is left, delete that import line.
- No behaviour change: assertions and drawn scenes stay identical. Don't
  touch `src/`.

## Acceptance

```sh
sh tests/run.sh tkit tddcore tddgizmo
grep -noE '\b(dd|ddcore|ddgizmo)\.[A-Za-z0-9]+' tests/tkit.nim tests/tddcore.nim tests/tddgizmo.nim
```

`run.sh` must report 6 passed (it builds in `nimcache/qa*`; that is fine, as
no one else uses it now). Every remaining `grep` hit must be either one of
the 24 procs or half of a `bkCore`/`bkDebug` pair. Put the count before and
after in the report.
