import std/[assertions, syncio]
import kit/endian

# Running on the Linux amd64 reference platform (little endian).
assert endian.little()
assert not endian.big()

assert endian.swap16(0x1234) == 0x3412
assert endian.swap16(0x00FF) == 0xFF00
assert endian.swap32(0x12345678) == 0x78563412
assert endian.swap64(0x0102030405060708'u64) == 0x0807060504030201'u64
assert cast[uint32](endian.swapf(1)) == 0x0000803F
assert cast[uint32](endian.swapf(0)) == 0x00000000
assert cast[uint32](endian.swapf(-2.5)) == 0x000020C0

echo "ok"
