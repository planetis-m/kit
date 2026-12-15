# Task card: w9-stdlib-fs (files, folders, environment, dll on the stdlib)

You are `w9-stdlib-fs`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, then in `docs/PORTING.md` the *Errors*
section and the first bullet of *FFI rules* ("SDL only for what the Nimony
stdlib cannot do": your rule). Then the skills `nimony-porting`,
`nimony-error-handling`, `nim-style-guide` and `nimony-sso-strings`. Read
the stdlib modules you use in `/home/ageralis/Projects/nimony/lib/std/`
(`os.nim`, `syncio.nim`, `files.nim`, `paths.nim`, `envvars.nim`,
`dynlib.nim`); never write there.

## Problem

These modules call SDL for things the Nimony stdlib does directly.

## Deliverable

Convert, keeping each public signature:

| File | SDL today | Use |
|---|---|---|
| `src/kit/folder.nim` | `working`: `SDL_GetCurrentDirectory`; `install`: `SDL_GetBasePath` | `getCurrentDir`, `getAppDir` (`std/os`). SDL returns both with a trailing separator; check what KIT callers rely on and keep the trailing separator if they do. `userFolder`/`storage` (`SDL_GetUserFolder`, `SDL_GetPrefPath`) stay SDL: the stdlib has no equivalent. |
| `src/kit/image.nim` | `SDL_GetBasePath` prefix | the same as `folder.install` |
| `src/kit/file.nim` | `SDL_LoadFile`, `SDL_SaveFile`, `SDL_GetPathInfo` | `readFile`/`writeFile`, `fileExists`, `getFileSize` |
| `src/kit/app.nim` | `SDL_getenv` | `getEnv`/`existsEnv` (`std/envvars`) |
| `src/kit/dll.nim` | `SDL_LoadObject`, `SDL_LoadFunction`, `SDL_UnloadObject` | `std/dynlib` (`loadLib`, `symAddr`, `unloadLib`); keep the KIT cache table and `SDL_Log` lines |
| `src/kit/os.nim` | `SDL_GetPlatform` | `hostOS`, mapped to the names SDL returns (`"Linux"`, `"Windows"`, `"macOS"`, …) if KIT callers compare against them; report the mapping |
| `tests/timage.nim` | `SDL_GetBasePath` | as above |

Also update the tests of these modules (`tests/tfile.nim`, `tfolder`,
`tdll`, `tos`, `tapp` or whatever covers them; find them) only where
they call SDL directly or depend on a changed detail.

## You own

`src/kit/{folder,image,file,app,dll,os}.nim`, the tests of those modules,
the `ffi/` bindings that become unused, and Gaps rows in `docs/PORTING.md`.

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
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w9-stdlib-fs -p:src tests/$t.nim
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy nimony c -r -d:release --nimcache:nimcache/w9-stdlib-fs-rel -p:src tests/$t.nim
done
grep -rnE 'SDL_(GetCurrentDirectory|GetBasePath|LoadFile|SaveFile|GetPathInfo|getenv|LoadObject|LoadFunction|UnloadObject|GetPlatform)\(' --include=*.nim src tests | grep -v tspike   # only calls you kept, with a reason
```

Report: each converted call (old → new), calls kept on SDL and why, Gaps
rows, bindings deleted, and the exact commands with their output.
