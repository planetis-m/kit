# Follow-up for w1-graphics: contract fix and import cycle

Your work is accepted and committed. Two changes in your files:

1. The manifest was wrong to use non-nil `pointer` for values KIT allows to
   be NULL; it now says `texture.copy(pixels: nil pointer; …)` and
   `texture.handle(t): nil pointer`. Change your signatures and drop every
   `cast[pointer](nil)` in your files and tests. (`image.open` changes to
   `nil pointer` in parallel, done by `w1-media`; adjust `texture.open` to
   it: it may not compile until that lands, so do this part last and re-run.)
2. `render.nim` and `kitapi.nim` import each other with `{.cyclic.}`. Remove
   the cycle: move the frame-timing state (`kit_fps`, `kit_dt`,
   `kit_frequency`) and its helpers into `kitapi.nim`, which then no longer
   imports `render`; `render.nim` imports `kitapi` for `vsync`, `fps`,
   `delta`, `version` and `backends`. Keep behaviour identical.

Acceptance: `sh tests/run.sh tdisplay twindow ttexture` passes. Same rules
and report format as before.
