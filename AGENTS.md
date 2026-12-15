# KIT → Nimony port

This repository ports KIT (C toolkit, source of truth: /home/ageralis/Projects/kit, read-only) to Nimony (`nimony` on PATH; compiler checkout /home/ageralis/Projects/nimony, never build or write inside it).

Before writing or reviewing code, read the installed skills that fit your task (in `.pi/skills`, `.claude/skills` or `.agents/skills`):

- Everyone: `nimony-porting`, `nimony-nim2-differences`, `nimony-error-handling`, `nim-code-organization`, `nim-style-guide`, `nim-testing`, `nimony-bug-reporting`.
- API/contract work: also `nim-api-design`.
- C bindings (SDL3, SDL3_ttf, SDL3_net, cimgui, MojoAL, decoders): also `nim-c-bindings`, `nim-c-wrappers`, `nimony-sso-strings`.
- Parsing/strings/data: also `nim-string-parsing`, `nimony-sso-strings`.

Rules that override habits:

- Follow `docs/STYLE.md` (names, number types, literals) in all Nim code.
- Follow `docs/PORTING.md` (written by the lead in Wave 0) as your brief. Edit only the paths your task card says you own.
- No workarounds for Nimony gaps or bugs: write the natural code, mark `# GAP: ...`, add a row to the Gaps table in `docs/PORTING.md`, draft a bug report with `nimony-bug-reporting`.
- Build with your own `--nimcache:nimcache/<your-agent-name>`.
- Report back: exported API, gaps, test commands run and their results.
