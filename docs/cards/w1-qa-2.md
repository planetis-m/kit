# Follow-up for w1-qa: a buildable KIT reference

Your harness, matrix and probes are accepted and committed. KIT's `kit.c`
does not compile on Linux as shipped. Make a reference build anyway, without
touching the KIT tree:

- `tools/kitref/build.sh` copies the KIT sources it needs into
  `build/kitref/src/` (fresh copy each run), applies
  `tools/kitref/linux.patch` with `patch -p1`, and builds from the copy.
- The patch fixes **build errors only** and must not change behaviour of
  anything the probe measures. Keep each hunk minimal and put a one-line
  comment in the patch header per hunk saying which compiler error it fixes
  (the `os_async` missing `;`, the `random`/`sleep` clashes with glibc —
  prefer `-D`/`-U` flags or include-order fixes over renaming if they work,
  the C++ `auto` in `3rd_imgui_notify.h`, `strcmpi`, pointer mismatches
  only if they are errors and not warnings, …).
- Functions missing from the installed libraries (SDL3_ttf 3.2.2 lacks
  `TTF_SetFontCharSpacing`/`TTF_GetFontCharSpacing`) go in a separate
  `tools/kitref/shims.c` that is linked in and does nothing; say so in the
  script's output.
- Then build `tools/kitref/probe.c` and run `tests/diff/compare.sh` as far
  as it goes: the Nimony side will not compile yet (most modules are still
  being written). Report the C probe's output (first 40 lines) and anything
  in `probe.c` you had to change.

You own `tools/kitref/*` and `tests/diff/*`. Same rules and report format as
before.
