# Follow-up for w3-demos: restore the skipped lines

Your demos are committed. `SDL_SetRenderDrawBlendMode`, `SDL_BLENDMODE_*`
and `SDL_SetRenderDrawColorFloat` are now in `ffi/sdl_video`. Restore the
lines you skipped with `# MISSING BINDING:` in `demo11_dd.nim` and
`demo11_bvh.nim`. Acceptance: `sh demos/run3.sh`, and one 5-second run of
each on the real display as before. Same rules and report format as before.
