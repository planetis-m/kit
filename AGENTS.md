# kit

kit is a Nimony toolkit for games and small apps: windows and rendering,
input, audio, fonts, images, Dear ImGui widgets, post-processing and debug
drawing, over SDL3, SDL3_ttf, SDL3_net, cimgui and MojoAL/OpenAL. Programs
`import kit` and call every service without a module qualifier. The library
code is in `src/kit/`, raw C bindings in `src/kit/ffi/`, vendored C in
`vendor/`. `nimony` is on PATH.

## Build and test

- All tests, debug and release: `sh tests/run.sh`; selected tests:
  `sh tests/run.sh tcolor tinput`. A test passes when it exits 0 and prints
  `ok` last; `skip: <reason>` counts as skipped.
- One test by hand:
  ```sh
  SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy \
    nimony c -r --nimcache:nimcache/<name> -p:src tests/t<module>.nim
  ```
  Release: add `-d:release` and use `--nimcache:nimcache/<name>-rel`.
- Demo smoke runs (build debug and release, run each for a few seconds on
  the dummy drivers): `sh demos/run.sh [name ...]`, `sh demos/run2.sh [name
  ...]`, `sh demos/run3.sh [name ...]`.
- Every agent builds with its own `--nimcache:nimcache/<your-agent-name>`.

## Skills

Before writing or reviewing code, read the installed skills that fit the
task (in `.pi/skills`, `.claude/skills` or `.agents/skills`):

- Everyone: `nimony-nim2-differences`, `nimony-error-handling`,
  `nim-code-organization`, `nim-style-guide`, `nim-testing`,
  `nimony-bug-reporting`.
- API work: also `nim-api-design`.
- C bindings (SDL3, SDL3_ttf, SDL3_net, cimgui, MojoAL, decoders): also
  `nim-c-bindings`, `nim-c-wrappers`, `nimony-sso-strings`.
- Parsing, strings, data: also `nim-string-parsing`, `nimony-sso-strings`.
- Hot loops and modules under `staticContracts`: also
  `nimony-static-contracts`.
- Doc comments and the README: `nim-doc-comments`.

## Rules

- Follow `docs/STYLE.md` (names, number types, literals) and
  `docs/DESIGN.md` (API shape, errors, modules, contracts) in all Nim code.
- What is common and useful belongs in kit: if most games or tools of a kind
  would want it, add it, even when only one program uses it today. What knows
  one program's own types or rules stays in that program.
- No workarounds for Nimony gaps or bugs: write the natural code, mark it
  `# GAP: <what is inaccurate>, because <what is missing>; <issue URL>`, and
  add it to *Known Nimony gaps* in `docs/DESIGN.md`. Confirm and draft the
  issue with `nimony-bug-reporting`; gaps are filed in
  `planetis-m/nimony-bugs-llms`, never `nim-lang/nimony`.
- Don't commit unless asked.
- Report back: API changes, gaps found or fixed, the test commands you ran
  and their results.
