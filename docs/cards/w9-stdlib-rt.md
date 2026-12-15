# Task card: w9-stdlib-rt (time, random, threads, byte swaps, helpers on the stdlib)

You are `w9-stdlib-rt`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the *Errors*
and *State and globals* sections and the first bullet of *FFI rules* ("SDL
only for what the Nimony stdlib cannot do": your rule). Then the skills
`nimony-porting`, `nimony-nim2-differences`, `nim-style-guide` and
`nim-string-parsing`. Read the stdlib modules you use in
`/home/ageralis/Projects/nimony/lib/std/` (`times.nim`, `monotimes.nim`,
`random.nim`, `endians.nim`, `bitops.nim`, `rawthreads.nim`,
`cpuinfo.nim`, `parseutils.nim`); never write there.

## Problem

These modules call SDL for things the Nimony stdlib does directly.

## Deliverable

Convert, keeping each public signature:

| File | SDL today | Use |
|---|---|---|
| `src/kit/random.nim` | `SDL_rand`, `SDL_randf`, `SDL_rand_bits`, `SDL_srand`, seeded from `SDL_GetPerformanceCounter` | `std/random` with a module `Rand` state seeded at import, as KIT's AUTORUN seeds. Keep the `# KIT bug` about `SDL_clamp` evaluating its argument up to three times: reproduce the same draws-per-call behaviour with the stdlib generator. The sequence itself changes: Gaps row. |
| `src/kit/elapsed.nim` | `SDL_GetCurrentTime` | `std/times` or `std/monotimes`: pick what matches KIT's meaning (wall clock or monotonic) and resolution |
| `src/kit/locale.nim` | `SDL_GetCurrentTime` | `std/times`; `SDL_GetDateTimeLocalePreferences` stays SDL |
| `src/kit/input.nim` | `SDL_GetTicks` | `std/monotimes` (milliseconds) |
| `src/kit/endian.nim` | `SDL_Swap16/32/64`, `SDL_SwapFloat` | `std/endians` / `std/bitops`; if the stdlib only offers the pointer-based `swapEndianN`, use it as is |
| `src/kit/thread.nim` | `SDL_CreateThread`, `SDL_GetCurrentThreadID`, `SDL_GetThreadName`, `SDL_GetNumLogicalCPUCores`, `SDL_CPUPauseInstruction` | `countProcessors` (`std/cpuinfo`); threads through `std/rawthreads` if it covers what KIT's `thread` service exposes (names, ids, detach/wait); whatever it doesn't cover stays SDL — and if the threads must then stay SDL as a whole, keep them all on SDL and say so. `SDL_CPUPauseInstruction`: stdlib equivalent if one exists (`cpuRelax`?), otherwise keep. |
| `src/kit/font.nim` | `SDL_atoi` | `parseutils.parseInt` with KIT's atoi semantics (leading number, 0 on garbage) |
| `src/kit/json.nim` | `SDL_strdup` | a Nim `string` if the copy is only used from Nim; if it is handed to C that frees it, keep it and say so |
| `demos/demo01_vsync.nim` | `SDL_GetPerformanceCounter/Frequency` | `std/monotimes` |
| `demos/demo11_bvh.nim`, `demos/demo11_dd.nim` | `SDL_GetTicks`, `SDL_GetTicksNS` | `std/monotimes` |
| `tests/trandom.nim` | `SDL_randf` | the stdlib, or drop the SDL-specific check |

Delays stay SDL (`sleep.nim` `SDL_DelayNS`, `kitapi.nim`
`SDL_DelayPrecise`): nanosecond precision the stdlib's millisecond `sleep`
lacks. Don't touch them.

Also update the tests of these modules (`trandom`, `ttime`, `tthread`,
`tendian` or whatever covers them; find them) where they call SDL directly
or depend on a changed detail (e.g. a fixed random sequence).

## You own

`src/kit/{random,elapsed,locale,input,endian,thread,font,json}.nim` (only
the calls listed; `input.nim` only `SDL_GetTicks`), `demos/demo01_vsync.nim`,
`demos/demo11_bvh.nim`, `demos/demo11_dd.nim` (only those calls), the tests
of your modules, the `ffi/` bindings that become unused, and Gaps rows in
`docs/PORTING.md`.

## Rules

- Follow `nimony-porting`: natural code, no workarounds, no hand-rolled
  replacements for something the stdlib lacks. If a stdlib proc misbehaves or
  is missing, keep SDL for that call, mark `# GAP: …`, add a Gaps row in
  `docs/PORTING.md` and draft a report with `nimony-bug-reporting` if it is a
  bug.
- Public procs keep their signatures and do not raise: catch a raising
  stdlib call in the public proc and return KIT's failure value (see the
  *Errors* section). Keep KIT's `SDL_Log` lines where KIT logs.
- Keep observable behaviour. Where the stdlib differs visibly (another
  random sequence, millisecond instead of nanosecond resolution, a
  different trailing separator on a path), decide by the brief: keep SDL if
  the stdlib lacks the feature, otherwise use the stdlib and add a Gaps row.
  Say which in the report.
- After converting, delete an `ffi/` binding only if nothing in `src/`,
  `demos/` or `tests/` uses it any more (`tests/tspike.nim` deliberately
  tests raw SDL bindings: leave it and the bindings it uses alone).
- Another agent is converting other modules at the same time; touch only
  your files. Both of you may add Gaps rows to `docs/PORTING.md`: edit
  only that table, re-read the file right before you write it.
- Don't run `tests/run.sh` or the demo scripts (shared nimcaches); the lead
  runs them. Don't commit.

## Acceptance

```sh
for t in <each test file of your modules>; do
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w9-stdlib-rt -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w9-stdlib-rt-rel -p:src tests/$t.nim
done
for d in demo01_vsync demo11_bvh demo11_dd; do nimony c --nimcache:nimcache/w9-stdlib-rt -p:src demos/$d.nim; done
grep -rnE 'SDL_(rand|randf|rand_bits|srand|GetCurrentTime|GetTicks|GetTicksNS|GetPerformanceCounter|GetPerformanceFrequency|Swap16|Swap32|Swap64|SwapFloat|CreateThread|GetCurrentThreadID|GetThreadName|GetNumLogicalCPUCores|atoi|strdup)\(' --include=*.nim src demos tests | grep -v tspike   # only calls you kept, with a reason
```

Report: each converted call (old → new), calls kept on SDL and why, Gaps
rows, bindings deleted, and the exact commands with their output.
