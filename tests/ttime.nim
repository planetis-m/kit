import std/[assertions, syncio]
import kit/[elapsed, sleep]

# The module called elapsed.ns() at import (KIT's AUTORUN), so the clock starts
# near zero instead of returning the absolute SDL_GetCurrentTime value.
let ss0 = elapsed.ss()
assert ss0 >= 0.0'f64 and ss0 < 60.0'f64
assert elapsed.ms() >= 0.0'f64
assert elapsed.us() <= 60000000'u64
assert elapsed.ns() > 0'u64
assert elapsed.mm() >= 0.0'f64 and elapsed.mm() < 60.0'f64
assert elapsed.hh() >= 0.0'f64 and elapsed.hh() < 24.0'f64

# sleep.ns/us/ms/ss advance the clock
let before = elapsed.ns()
sleep.ns(1000000.0'f64)
let afterNs = elapsed.ns()
assert afterNs >= before

let beforeMs = elapsed.ns()
sleep.ms(3.0'f64)
let afterMs = elapsed.ns()
assert afterMs >= beforeMs
assert float64(afterMs - beforeMs) >= 1000000.0'f64

let beforeUs = elapsed.ns()
sleep.us(1000.0'f64)
assert elapsed.ns() >= beforeUs

let beforeSs = elapsed.ns()
sleep.ss(0.002'f64)
assert elapsed.ns() >= beforeSs

# non-positive sleeps yield the CPU instead of sleeping
sleep.ns(0.0'f64)
sleep.us(-1.0'f64)
sleep.ms(0.0'f64)
sleep.ss(-0.5'f64)

echo "ok"
