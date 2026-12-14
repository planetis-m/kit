# Follow-up for w1-qa: known differences and the progress row

Your reference build is accepted and committed. Lead decision on the two
JSON lines: the port keeps KIT's own `strsep` behaviour (Windows build and
KIT's AUTOTEST give `-3`/`3`); KIT-on-Linux returns 0 only because glibc's
`strsep` emits a trailing empty token. That is a platform difference, not a
port difference.

1. Add `tests/diff/known.txt`: one entry per accepted difference (the probe
   line name, a one-line reason). `tests/diff/compare.sh` drops those names
   from both outputs before diffing and prints how many it skipped, so it
   exits 0 today and still fails on any new difference.
2. Fill `tests/acceptance.md` for everything landed since your last pass:
   `app`, `render.setHandle`/`window.setHandle`, the `nil pointer` signature
   changes (`image.open/close`, `dll.load`, `texture.copy/handle`), and the
   demos (`sh demos/run.sh`).

Acceptance: `sh tests/diff/compare.sh` exits 0 and reports 2 skipped;
`sh tests/run.sh` passes. Same rules and report format as before.
