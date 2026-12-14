# Follow-up for w2-ui: bind KIT's C instead of rewriting it

Reviewed; the Nim side is good (and passes on the real Wayland display too).
Three changes:

1. `ffi/c/imgui_notify.c` reimplements `vrealloc`/`vlen`. KIT ships them:
   `kit/kit.alloc.h` (implementation under `KIT_CODE`). Bind, don't port:
   include KIT's own header with what it needs instead of the hand-written
   allocator. If `kit.alloc.h` drags in something that does not compile
   standalone, say exactly what, and keep the smallest glue that makes KIT's
   own code compile (no rewritten logic).
2. The same file replaces `elapsed.ms()` with `SDL_GetTicks()`. KIT's
   `elapsed.ms` counts from its first call (`kit.c` 222–225), which is what
   the ported `src/kit/elapsed.nim` does. Make the notify header use the
   port's clock: e.g. `imgui.open` hands the C side a `{.cdecl.}` function
   pointer that calls `elapsed.ms()`, or another natural way; the C file must
   not keep its own clock.
3. `ui.buttons` with zero labels: the lead's card asked you to test it, which
   was wrong. KIT calls `igColumns(0, "##", false)` there and Dear ImGui
   asserts; keep KIT's behaviour (remove the guard, keep a `# KIT bug:`
   comment saying what happens) and drop the zero-label case from
   `tests/tui.nim`.

Also add `imgui.ini` to `.gitignore`? No: `.gitignore` is the lead's; it is
done. Acceptance unchanged: `sh tests/run.sh timgui tui`. Same rules and
report format as before.
