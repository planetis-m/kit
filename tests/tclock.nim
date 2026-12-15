import std/[assertions, syncio, times]
import kit/clock

# The module started its clock at import (KIT's AUTORUN), so elapsed() is
# measured from that point instead of the absolute wall clock.
let elapsed0 = clock.elapsed()
assert initDuration() <= elapsed0
assert elapsed0 <= initDuration(seconds = 60)
let seconds0 = clock.seconds()
assert seconds0 >= 0 and seconds0 < 60
assert inNanoseconds(elapsed0) > 0
assert inMilliseconds(elapsed0) >= 0
assert inMicroseconds(elapsed0) < 60_000_000

# sleep advances both elapsed() and seconds()
let beforeNs = clock.elapsed()
clock.sleep(initDuration(nanoseconds = 1_000_000))
assert beforeNs <= clock.elapsed()

let beforeMs = clock.elapsed()
clock.sleep(initDuration(milliseconds = 3))
let afterMs = clock.elapsed()
assert beforeMs <= afterMs
assert inNanoseconds(afterMs) - inNanoseconds(beforeMs) >= 1_000_000

let beforeUs = clock.elapsed()
clock.sleep(initDuration(microseconds = 1000))
assert beforeUs <= clock.elapsed()

let beforeSs = clock.seconds()
clock.sleep(initDuration(milliseconds = 2))
assert clock.seconds() >= beforeSs

# non-positive sleeps yield the CPU instead of sleeping
clock.sleep(initDuration())
clock.sleep(initDuration(milliseconds = -1))
clock.sleep(initDuration(microseconds = -1))
clock.sleep(initDuration(seconds = -1))

echo "ok"
