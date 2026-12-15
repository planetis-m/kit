# staticContracts: what not to do (from the rejected w21-contracts run)

The rejected diff is `w21-contracts-rejected.diff` next to this file. It bent
the code to please the prover instead of writing code whose proof falls out.
Every pattern below appeared in it.

1. **Length guards around loops.** `if pts.len > 0:` wrapped around a loop
   over `pts`. `for i in 0 ..< s.len` proves on its own; a guard is needed
   only when the body touches `s[0]`/`s[^1]`. For wrap-around, one guarded
   index: `let j = if i + 1 < pts.len: i + 1 else: 0`.
2. **`while` loops kept or introduced.** Loops over a range prove better
   than hand-counted ones; turn C-style `while i < n` loops into
   `for i in 0 ..< s.len` rather than adding guards to them.
3. **Double conditions.** `while i < pts2.len and i < pts.len`: build the
   second seq with `add` or loop over the one you write, and guard the
   other with one named index.
4. **Clamping and fallback branches.** `if slot >= 0 and slot < N: addr a[slot]
   else: addr a[0]` silently changes behaviour and is a runtime check, not a
   proof. State the bound: `requires` on the leaf proc, prove it at the
   caller (often a static `{.assert: ord(high(E)) < N.}`), or index the array
   by the enum (`array[E, T]`) so nothing is left to prove.
5. **Ranges that are really bools or enums.** `src: range[0..1]` for a
   ping-pong buffer is a `bool` or an enum indexing `array[Side, T]`.
   A range is right for a count (`range[0..MaxPasses]`) or for real indices
   (`range[0..7]` cube corners).
6. **Proof tools unused.** One `requires`/`ensures`/`{.assume.}`/`{.assert.}`
   in the whole diff. Use `requires` on leaf helpers, `{.assert.}` for facts
   the code already ensures (emits no code), `{.assume.}` only for a bound
   the code itself guarantees, never for input-decided values.
7. **Fatal calls as guards.** `if idx < 0 or idx >= fonts.len: fatalDialog(…)`
   followed by `fonts[idx]` doesn't prove (the call doesn't end the path
   unless `{.noreturn.}`) and adds runtime checks; prefer the shapes above.

The bar: after the change the code reads at least as well as before, and
behaviour is unchanged.
