import std/[assertions, syncio]
import kit/endian

# Running on the Linux amd64 reference platform (little endian).
assert endian.little()
assert not endian.big()

assert endian.swapBytes(0x1234'u16) == 0x3412
assert endian.swapBytes(0x00FF'u16) == 0xFF00
assert endian.swapBytes(0x12345678'u32) == 0x78563412
assert endian.swapBytes(0x0102030405060708'u64) == 0x0807060504030201'u64
assert cast[uint32](endian.swapBytes(1'f32)) == 0x0000803F
assert cast[uint32](endian.swapBytes(0'f32)) == 0x00000000
assert cast[uint32](endian.swapBytes(-2.5'f32)) == 0x000020C0

echo "ok"
