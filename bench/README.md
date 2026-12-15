# Vec3 microbenchmark: ddcore copy vs `std/vectors`

Question: is `std/vectors`' `Vec3[float32]` slower, the same or faster than
our own `Vec3` from `src/kit/ddcore.nim` (plain `x, y, z: float32`, the
`avoidtemps` plugin, and operators written as `result = a; result op= b`)?

## Files

- `ours_plugin.nim` — self-contained copy of the `Vec3` type and operators
  from `src/kit/ddcore.nim` (with `{.inline.}` on every vector proc), with
  `{.plugin: "std/deps/avoidtemps".}`.
- `ours_noplugin.nim` — identical copy, with the plugin pragma removed.
- `bench_common.nim` — deterministic inputs, `std/monotimes` timing harness,
  median/min statistics, and a short CPU-frequency warm-up.
- `bench_ours_plugin.nim`, `bench_ours_noplugin.nim`, `bench_std.nim` — the
  same nine kernels over arrays of 4096 vectors. `bench_std.nim` imports
  `std/vectors` and uses `*!` for scalars.
- `lerp` is not in `ddcore.nim`; both ours variants define
  `result = a + (b - a) * t`, matching `std/vectors.lerp`'s formula.
  `normalize` is the w19 copy: component-wise `a / length(a)` with no
  zero-length fallback (the benchmark inputs are non-zero); both copies also
  carry `safeNormalize`.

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
dips show up as isolated high run medians in any variant.

## Results (ns per element)

### Release (`-d:release`)

| kernel | ours + plugin | ours, no plugin | std/vectors |
|---|---:|---:|---:|
| chain_short | 1.0813 (1.0796–1.0884) / 1.0728 | 1.0850 (1.0793–1.0874) / 1.0715 | 1.0852 (1.0840–1.2991) / 1.0764 |
| chain_long | 1.3499 (1.3352–1.3906) / 1.3088 | 1.3533 (1.3311–1.3965) / 1.3071 | 1.3557 (1.3542–1.6692) / 1.3372 |
| dot | 0.5288 (0.5266–0.5525) / 0.5232 | 0.5276 (0.5261–0.5293) / 0.5229 | 0.5269 (0.5264–0.6292) / 0.5232 |
| cross | 0.9553 (0.9492–1.0769) / 0.9424 | 0.9558 (0.9465–0.9575) / 0.9429 | 0.9558 (0.9543–1.1116) / 0.9495 |
| length | 0.5037 (0.5007–0.5044) / 0.4961 | 0.5037 (0.5015–0.5049) / 0.4929 | 0.5278 (0.5125–0.6482) / 0.5076 |
| normalize | 1.5715 (1.5659–1.5781) / 1.5605 | 1.5720 (1.5620–1.5791) / 1.5564 | 1.5769 (1.5603–1.8655) / 1.5527 |
| lerp | 1.0117 (1.0100–1.0168) / 1.0015 | 1.0127 (1.0120–1.0298) / 1.0029 | 1.0088 (1.0068–1.2029) / 1.0002 |
| mouse_ray | 1.9307 (1.9280–2.0723) / 1.9153 | 1.9324 (1.9299–1.9626) / 1.9141 | 1.9243 (1.9211–2.2983) / 1.9065 |
| sphere_ring | 11.9573 (11.9097–15.7651) / 11.8838 | 11.9590 (11.9043–15.0391) / 11.8821 | 11.9561 (11.9478–15.0203) / 11.8984 |

### Danger (`-d:danger`)

| kernel | ours + plugin | ours, no plugin | std/vectors |
|---|---:|---:|---:|
| chain_short | 1.0833 (1.0813–1.2249) / 1.0728 | 1.0820 (1.0801–1.2271) / 1.0754 | 1.0857 (1.0847–1.1912) / 1.0759 |
| chain_long | 1.3562 (1.3540–1.5710) / 1.3455 | 1.3560 (1.3547–1.5081) / 1.3333 | 1.3479 (1.3174–1.4678) / 1.3118 |
| dot | 0.5359 (0.5322–0.6211) / 0.5283 | 0.5332 (0.5327–0.6052) / 0.5295 | 0.5281 (0.5259–0.5803) / 0.5227 |
| cross | 0.9556 (0.9463–1.1082) / 0.9395 | 0.9553 (0.9541–1.1716) / 0.9495 | 0.9639 (0.9624–1.0593) / 0.9565 |
| length | 0.5039 (0.5020–0.5540) / 0.4973 | 0.5029 (0.5020–0.5835) / 0.4978 | 0.5134 (0.5093–0.5762) / 0.5054 |
| normalize | 1.5732 (1.5659–1.7346) / 1.5608 | 1.5723 (1.5615–1.8042) / 1.5566 | 1.5686 (1.5588–1.6882) / 1.5549 |
| lerp | 1.0056 (1.0039–1.0811) / 0.9980 | 1.0061 (1.0037–1.1692) / 0.9983 | 1.0039 (1.0029–1.1055) / 0.9976 |
| mouse_ray | 1.9299 (1.9260–2.2495) / 1.9133 | 1.9285 (1.9253–2.2444) / 1.9080 | 1.9287 (1.9280–2.1292) / 1.9102 |
| sphere_ring | 12.2107 (12.0947–13.0945) / 12.0725 | 12.1223 (12.1006–17.0295) / 12.0769 | 12.1060 (12.0950–15.1819) / 12.0730 |

Release and danger are within noise of each other in every kernel; the
generated C for release has the expected bounds checks, which GCC removes
or hoists after inlining the kernel into `main`'s translation unit.

## Compile times

Fresh `--nimcache` before each compile, three builds per cell; wall time
in ms, median (range). The shared Nimony stdlib cache was already warm.

| variant | release | danger |
|---|---:|---:|
| ours + plugin | 867 (808–926) | 847 (839–896) |
| ours, no plugin | 839 (822–876) | 871 (821–886) |
| std/vectors | 979 (976–1013) | 898 (889–979) |

## Temporaries in the generated C

Files inspected: `nimcache/bench-vectors-<mode>/c/<hash>/<hash>.c` (the
benchmark's own C file, which now also carries the static-inline vector
procs). Counts are expression temporaries inside the loop
besides the three/four input element loads. All three variants bind each
array element to a local (`let a0 = a[i]`) before the chain, identically;
`avoidtemps` only starts rewriting from a local, parameter, or constructor,
not from an array-index expression. Release and danger have the same
temporaries; danger just omits the bounds-check branches.

| kernel | ours + plugin | ours, no plugin | std/vectors |
|---|---|---|---|
| chain_short | 2: result copy (`r = a`) + temp for `b*s` | 3: temp for `b*s`, `plus` result, `minus` result | 2: result copy + temp for `b *! s` |
| chain_long | 3: result copy + two scalar-product temps | 5: two scalar-product temps + three add/sub results | 3: result copy + two `*!` temps |

For `chain_short`, ours with the plugin emits in-place steps on one result
copy (`r = a`, then `r += b*s`, `r -= c`); without the plugin each binary
operator produces its own result copy. So the plugin does eliminate the
intermediate `plus`/`minus` temporaries (2 vs 3 for the short chain,
3 vs 5 for the long one).

After w19 put `{.inline.}` on every vector proc, Nimony emits our operators
as `static inline` functions in the benchmark's own C file (like
`std/vectors`' generic instantiations), so GCC inlines and scalarizes all
three variants. The earlier 2–3x gap from out-of-line calls in a separate C
translation unit is gone; temporary count no longer shows up in timing.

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
| normalize | -38.08645 | -38.08645 | -38.08645 |
| lerp | 96810.22 | 96810.22 | 96810.22 |
| mouse_ray | 12831.371 | 12831.371 | 12831.371 |
| sphere_ring | -1087.8823 | -1087.8823 | -1087.8823 |

All three variants match to the last printed digit on every kernel. Ours
now divides component-wise (`a / length(a)`), the same arithmetic as
`std/vectors.normalize`'s `v /! v.length`; KIT's `a * (1 / l)` and the
zero-length fallback are gone (w19).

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

With `{.inline.}` on the ddcore copy's vector procs, all three variants are
within run-to-run noise on every kernel (chains, `normalize`, `lerp`, and
`mouse_ray` dropped 2–3x from the previous run; `sphere_ring` from ~14 to
~12 ns). The `avoidtemps` plugin still cuts temporaries (2 vs 3 for the short
chain, 3 vs 5 for the long one), but no longer affects timing measurably in
this layout.
