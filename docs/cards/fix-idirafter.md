# Follow-up: SDL headers must come from the system

Your glue compile adds `-I <kitDir>/3rd`. KIT's `3rd/` folder also holds a
vendored `SDL3/` header copy (SDL 3.4.14), so in your glue file
`#include <SDL3/SDL.h>` picks KIT's headers instead of the installed
3.4.20 ones that we link against. Use `-idirafter <kitDir>/3rd` instead of
`-I` (system headers are searched first, KIT's `3rd/` only for what the
system lacks, e.g. the `3rd_*.h` single headers), then verify: build with
`--forcebuild`, and check that no compiler message mentions
`kit/3rd/SDL3/`. Run your acceptance tests. Edit only your own files. Same
rules and report format as before.
