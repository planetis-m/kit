# Follow-up for w2-fx: the test must hold on a real display too

Reviewed: the code looks right, but `tests/tfx.nim` hard-codes the dummy
driver. Line 68 asserts `not fx.open()`; this machine has a Wayland display
(`DISPLAY=:0`, `WAYLAND_DISPLAY=wayland-0`) and Vulkan drivers, and run
without `SDL_VIDEO_DRIVER=dummy` the test aborts there, so the guarded
real-GPU block never runs.

1. Make the test decide from what `fx.open()` actually does: if it returns
   false, run the no-device checks; if it returns true, run the real pass
   chain (and the invalid-argument checks that still apply with a device).
   No assertion may depend on which driver is in use.
2. Run it both ways and report both outputs:
   `sh tests/run.sh tfx` (dummy driver), and directly on the real display:
   `SDL_AUDIO_DRIVER=dummy nimony c -r --nimcache:nimcache/w2-fx -p:src tests/tfx.nim`
   and the same with `-d:release` (`nimcache/w2-fx-rel`). Print one line
   saying which path ran. If the real chain exposes bugs in `fx.nim`, fix
   them (keeping KIT behaviour, marking KIT's own bugs).

Same rules and report format as before.
