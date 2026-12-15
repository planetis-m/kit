# Vec3 microbenchmark: ddcore copy vs `std/vectors`

Question: is `std/vectors`' `Vec3[float32]` slower, the same or faster than
our own `Vec3` from `src/kit/ddcore.nim` (plain `x, y, z: float32`, the
`avoidtemps` plugin, and operators written as `result = a; result op= b`)?

## Files

- `ours_plugin.nim` — self-contained copy of the `Vec3` type and operators
  from `src/kit/ddcore.nim`, with `{.plugin: "std/deps/avoidtemps".}`.
- `ours_noplugin.nim` — identical copy, with the plugin pragma removed.
- `bench_common.nim` — deterministic inputs, `std/monotimes` timing harness,
  median/min statistics, and a short CPU-frequency warm-up.
- `bench_ours_plugin.nim`, `bench_ours_noplugin.nim`, `bench_std.nim` — the
  same nine kernels over arrays of 4096 vectors. `bench_std.nim` imports
  `std/vectors` and uses `*!` for scalars.
- `lerp` is not in `ddcore.nim`; both ours variants define
  `result = a + (b - a) * t`, matching `std/vectors.lerp`'s formula.
  `normalize` is copied verbatim, including KIT's zero-length fallback;
  the benchmark inputs are non-zero so that branch is never taken.

Kernels: `chain_short` (`a + b*s - c`), `chain_long`
(`a + b*s + c*t - d`), `dot`, `cross`, `length`, `normalize`, `lerp`,
`mouse_ray` (`normalize(fwd + (right*x + up*y))`), and `sphere_ring`
(`center + (right*(cos(a)*r) + up*(sin(a)*r))`). The last two mirror the
expressions in `ddgizmo.nim` and `ddcore.nim`.

## Commands

Build each variant into the two mode caches (from the repository root):

```sh
for mode in release danger; do
  for b in bench_ours_plugin bench_ours_noplugin bench_std; do
    nimony c -d:$mode --nimcache:nimcache/bench-vectors-$mode bench/$b.nim
  done
done
```

Nimony puts each executable under
`nimcache/bench-vectors-<mode>/c/<modhash>/<variant>`. In this run the
directories were `benayglzf1`, `ben50xxo11`, and `benjxpsti`:

```sh
taskset -c 4 nimcache/bench-vectors-release/c/benayglzf1/bench_ours_plugin
taskset -c 4 nimcache/bench-vectors-release/c/ben50xxo11/bench_ours_noplugin
taskset -c 4 nimcache/bench-vectors-release/c/benjxpsti/bench_std
```

The same commands work for `bench-vectors-danger`.

Each binary:

1. spins for 500 ms (`cpuWarmup`) so the host's `powersave` governor settles,
2. builds the input arrays,
3. runs 3 warm-up passes and 31 measured repetitions per kernel,
4. prints the median and min ns/element plus a float32 checksum accumulated
   from every result (so no result can be dropped).

The tables below are from 9 process runs per variant per mode, pinned to
CPU 4 and rotated in order to avoid thermal/order bias. A cell is
`median (min..max of the 9 run medians) / min`. The host is a shared
Intel Ultra 5 225H running `powersave`; occasional preemption/frequency
dips show up as isolated high run medians (notably `chain_short` without
plugin).

## Results (ns per element)

### Release (`-d:release`)

| kernel | ours + plugin | ours, no plugin | std/vectors |
|---|---:|---:|---:|
| chain_short | 3.1150 (3.1125–3.1272) / 3.1023 | 2.8179 (2.8154–8.4062) / 2.8013 | 1.0854 (1.0840–1.0864) / 1.0784 |
| chain_long | 4.9045 (4.9021–4.9673) / 4.8909 | 4.2151 (4.2129–4.2266) / 4.2012 | 1.3555 (1.3545–1.3562) / 1.3308 |
| dot | 0.5269 (0.5264–0.5293) / 0.5212 | 0.5288 (0.5269–0.5295) / 0.5232 | 0.5273 (0.5264–0.5293) / 0.5239 |
| cross | 0.9612 (0.9600–0.9624) / 0.9556 | 0.9609 (0.9597–0.9629) / 0.9529 | 0.9548 (0.9539–0.9563) / 0.9492 |
| length | 0.5034 (0.5017–0.5117) / 0.4978 | 0.5103 (0.5090–0.5110) / 0.5034 | 0.5283 (0.5137–0.5300) / 0.5083 |
| normalize | 2.9893 (2.9883–2.9902) / 2.9790 | 2.9915 (2.9883–3.0012) / 2.9807 | 1.5706 (1.5613–1.5854) / 1.5540 |
| lerp | 2.4666 (2.4653–2.4722) / 2.4482 | 2.4690 (2.4675–2.4802) / 2.4519 | 1.0083 (1.0066–1.0093) / 1.0007 |
| mouse_ray | 6.9221 (6.9180–6.9492) / 6.9038 | 6.0334 (6.0303–6.0767) / 6.0132 | 1.9231 (1.9209–1.9243) / 1.9082 |
| sphere_ring | 14.2812 (14.2720–14.2903) / 14.2500 | 14.0691 (14.0476–14.0847) / 14.0317 | 11.9531 (11.9294–11.9624) / 11.9121 |

### Danger (`-d:danger`)

| kernel | ours + plugin | ours, no plugin | std/vectors |
|---|---:|---:|---:|
| chain_short | 3.1165 (3.1130–3.1221) / 3.1025 | 2.8232 (2.8142–8.4124) / 2.7969 | 1.0862 (1.0837–1.0864) / 1.0769 |
| chain_long | 4.9055 (4.9023–4.9189) / 4.8918 | 4.2192 (4.2158–4.2522) / 4.1965 | 1.3474 (1.3162–1.3491) / 1.3101 |
| dot | 0.5332 (0.5305–0.5349) / 0.5278 | 0.5344 (0.5330–0.5354) / 0.5276 | 0.5271 (0.5261–0.5295) / 0.5215 |
| cross | 0.9714 (0.9707–0.9724) / 0.9646 | 0.9717 (0.9705–0.9736) / 0.9644 | 0.9636 (0.9622–0.9651) / 0.9570 |
| length | 0.5037 (0.5027–0.5054) / 0.4990 | 0.5042 (0.5017–0.5049) / 0.4980 | 0.5137 (0.5093–0.5151) / 0.5071 |
| normalize | 2.9897 (2.9883–2.9907) / 2.9790 | 2.9895 (2.9878–2.9900) / 2.9773 | 1.5688 (1.5515–1.5710) / 1.5481 |
| lerp | 2.4666 (2.4583–2.4761) / 2.4314 | 2.4639 (2.4546–2.4836) / 2.4253 | 1.0034 (1.0024–1.0054) / 0.9963 |
| mouse_ray | 6.9199 (6.9175–6.9463) / 6.9045 | 6.0354 (6.0305–6.0593) / 6.0186 | 1.9277 (1.9260–1.9299) / 1.9116 |
| sphere_ring | 14.0466 (14.0420–14.0520) / 14.0254 | 13.9080 (13.8926–13.9871) / 13.8792 | 12.1047 (12.0996–12.1089) / 12.0781 |

Release and danger are within noise of each other in every kernel; the
generated C for release has the expected bounds checks, which GCC removes
or hoists after inlining the kernel into `main`'s translation unit.

## Compile times

Fresh `--nimcache` before each compile, three builds per cell; wall time
in ms, median (range). The shared Nimony stdlib cache was already warm.

| variant | release | danger |
|---|---:|---:|
| ours + plugin | 872 (824–923) | 830 (817–836) |
| ours, no plugin | 823 (802–823) | 832 (818–861) |
| std/vectors | 903 (888–973) | 899 (893–927) |

## Temporaries in the generated C

Files inspected:
`nimcache/bench-vectors-<mode>/c/<hash>/<hash>.c` and the corresponding
vector-module C file. Counts are expression temporaries inside the loop
besides the three/four input element loads. All three variants bind each
array element to a local (`let a0 = a[i]`) before the chain, identically;
`avoidtemps` only starts rewriting from a local, parameter, or constructor,
not from an array-index expression. Release and danger have the same
temporaries; danger just omits the bounds-check branches.

| kernel | ours + plugin | ours, no plugin | std/vectors |
|---|---|---|---|
| chain_short | 2: result copy (`r = a`) + temp for `b*s` | 3: temp for `b*s`, `plus` result, `minus` result | 2: result copy + temp for `b *! s` |
| chain_long | 3: result copy + two scalar-product temps | 5: two scalar-product temps + three add/sub results | 3: result copy + two `*!` temps |

For `chain_short`, ours with the plugin emits
`r = a; r += b*s; r -= c` (via `plusQeQ(&r, ...)` and
`minusQeQ(&r, ...)`); without the plugin it emits nested
`minusQ(plusQ(a, b*s), c)`. So the plugin does eliminate the
intermediate `plus`/`minus` temporaries (2 vs 3 for the short chain,
3 vs 5 for the long one).

The timing difference does not come from temporary count: in our build the
non-generic vector operators live in a separate C translation unit and are
called out of line (`plusQeQ_0_...`, `minusQeQ_0_...`, `normalize_0_...`,
`lerp_0_...`), while `std/vectors`' generic `+=`/`-=`/`*!` loops are
instantiated into the benchmark's own C file, where GCC inlines and
scalarizes them. `dot`, `cross`, and `length` were inlined into the caller
for all three variants, which is why those three kernels tie.

## Checksums

Checksums are float32 sums over every result from all 34 passes (3 warm-up
+ 31 measured) over 4096 elements, and were identical across all 9 runs of
each variant:

| kernel | ours + plugin | ours, no plugin | std/vectors |
|---|---:|---:|---:|
| chain_short | -46948.734 | -46948.734 | -46948.734 |
| chain_long | -86035.484 | -86035.484 | -86035.484 |
| dot | -165453.05 | -165453.05 | -165453.05 |
| cross | -33369.137 | -33369.137 | -33369.137 |
| length | 213381.33 | 213381.33 | 213381.33 |
| normalize | -38.087746 | -38.087746 | -38.08645 |
| lerp | 96810.22 | 96810.22 | 96810.22 |
| mouse_ray | 12831.371 | 12831.371 | 12831.371 |
| sphere_ring | -1087.8823 | -1087.8823 | -1087.8823 |

Only `normalize` differs between ours and `std/vectors`: absolute
difference 0.001296, relative 3.4e-5. Ours follows KIT's
`a * (1 / l)`; `std/vectors.normalize` uses component-wise division
`v /! v.length`. The other checksums match to the last printed digit.

## `std/vectors` compile problem

Natural code with only `std/vectors` and `std/math` does not compile
because `std/vectors` does not re-export `std/broadcast`'s scalar
operators `*!` / `/!`:

```nim
import std/[math, vectors]

let a = vec3(1'f32, 2, 3)
let b = vec3(4'f32, 5, 6)
let c = vec3(0.5'f32, 0.5, 0.5)
let s: float32 = 2
let r = a + b *! s - c
echo r.x
```

Error:

```text
repro.nim(9, 17) Error: undeclared identifier: '*!'
repro.nim(10, 3) Trace: instantiation from here
repro.nim(10, 9) Error: undeclared field: 'x' for type auto
```

Workaround used in `bench_std.nim`: explicitly
`import std/[broadcast, math, syncio, vectors]`. With that import the same
code compiles and runs.

## Conclusion

`std/vectors` is 2–3x faster than our ddcore `Vec3` for arithmetic chains,
`normalize`, `lerp`, and the mouse ray, about 1.15x faster for the sphere
ring, and essentially tied for `dot`, `cross`, and `length`. The
`avoidtemps` plugin does cut temporaries (2 vs 3 for the short chain,
3 vs 5 for the long one), but in this module layout our concrete operators
stay out of line in `ddcore`'s C file while `std/vectors`' generic
operators are emitted into the caller's translation unit and inlined; that
inlining difference, not the type or the plugin, dominates the timings
(plugin and no-plugin are otherwise within ~0–15%, with no-plugin slightly
faster on chains because of the in-place pointer-call shape).
