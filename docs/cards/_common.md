
## Rules (all agents)

- Follow `nimony-porting`: write natural Nimony code with what the compiler
  and stdlib provide. No workarounds, fallbacks, hand-rolled replacements of
  missing stdlib features, or third-party Nim packages. If a Nimony gap or bug
  makes the result less accurate than KIT, write the natural code, mark
  `# GAP: <what is inaccurate>, because <why>`, add a row to the Gaps table in
  `docs/PORTING.md`, and draft a suspected compiler/stdlib bug with
  `nimony-bug-reporting` as `docs/bugs/<short-name>.md`.
- Keep KIT's behaviour, including its bugs: mark each with
  `# KIT bug: <what>` instead of fixing it. Do not port dead code (`#if 0`,
  commented-out code). C undefined behaviour that Nimony cannot express gets
  the nearest defined behaviour plus a row in *C undefined behaviour* in
  `docs/PORTING.md`.
- Bind C, don't port it. Where the Nimony stdlib does the job, use it.
- Implement the signatures in the API manifest of `docs/PORTING.md` exactly.
  If one looks wrong, implement your best reading and say so in the report.
- Never build or write inside `/home/ageralis/Projects/kit` or
  `/home/ageralis/Projects/nimony`. Read `/home/ageralis/Projects/nimony/lib/std`
  to learn what the stdlib offers.
- Build only with your own nimcache (`nimcache/<you>` and
  `nimcache/<you>-rel`). If a build fails and a solo rebuild passes, say so.
- Edit only the files you own. You may append rows to the Gaps and C
  undefined behaviour tables of `docs/PORTING.md`, and create new files in
  `docs/bugs/`. Do not commit.
- Every test ends by printing `ok`, passes in debug and release, and uses
  `SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy`.

## Report back

1. Files created, and the exported API of each module.
2. Gaps recorded (copy the rows) and bug drafts written.
3. KIT bugs kept and UB rows added.
4. The exact acceptance commands you ran and the last lines of their output.
5. Anything outside your files that you think needs changing.
