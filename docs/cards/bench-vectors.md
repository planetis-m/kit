# Task card: bench-vectors (microbenchmark: our Vec3 vs std/vectors)

You are `bench-vectors`, one of the agents working on the KIT → Nimony port.
Read `AGENTS.md`, `docs/STYLE.md`, the *Vector math (w16)* section of
`docs/PORTING.md`, and the skills `nim-style-guide` and `nim-testing`. In
/home/ageralis/Projects/nimony (read-only; never build or write there) read
`lib/std/vectors.nim`, `lib/std/broadcast.nim` and
`lib/std/deps/avoidtemps.nim`.

## Question

Is `std/vectors`' `Vec3[float32]` slower, the same or faster than our own
`Vec3` (`src/kit/ddcore.nim` in the working tree: plain `x, y, z: float32`
fields, `{.plugin: "std/deps/avoidtemps".}`, operators written as
`result = a; result op= b`)?

## Deliverable

Under `bench/` (create it; you own only this folder):

1. A self-contained copy of our vector type and the operations it needs
   (copy the code from `src/kit/ddcore.nim`; don't import `kit`), in two
   variants: with the plugin and without it (to show what the plugin buys).
2. The same kernels written against `std/vectors` (`*!`/`/!` for scalars,
   `import std/math` as it needs).
3. Kernels, each run over arrays of a few thousand vectors so the work is
   not constant-folded away:
   - chain: `a + b*s - c` and a longer one (`a + b*s + c*t - d`);
   - `dot`, `cross`, `length`, `normalize`;
   - `lerp`;
   - a realistic one taken from `ddgizmo` (the mouse ray:
     `normalize(fwd + (right * x + up * y))`) and from `ddcore` (sphere ring
     points: `center + right*cos(a)*r + up*sin(a)*r`).
4. Timing with `std/monotimes`: warm-up, then several repetitions, report
   the median and min ns per element. Accumulate a checksum from every
   result and print it, so the compiler cannot drop the work; checksums of
   the variants must agree (within float tolerance) or explain why not.
5. Build and run with `-d:release` and with `-d:danger`, each with its own
   `--nimcache:nimcache/bench-vectors-<mode>`. Also note compile time of
   each variant.
6. If you can, look at the generated C of the chain kernel for each variant
   (in the nimcache) and say how many temporaries each makes.
7. A `bench/README.md` with the commands and the results table.

## Rules

- Only `bench/` and the nimcache folders above. Don't edit `src/`, `tests/`,
  `demos/` or `docs/`. Don't commit.
- Natural code, no tricks that favour one side. If `std/vectors` fails to
  compile natural code, record the error with a minimal repro in the README
  and say what you did instead.
- Run each benchmark at least three times; report the spread.

## Report

The results table (ns/element, median and min, release and danger) for
plugin-ours, no-plugin-ours and std/vectors, compile times, temporaries
seen in the C, checksums, any std/vectors problems, and your conclusion in
two or three sentences.
