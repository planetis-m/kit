import std/[assertions, syncio]
import kit/[color, palette]

# hex: #rgb, #rgba, #rrggbb, #rrggbbaa
assert color.hex("#102") == 0xFF220011'u32
assert color.hex("#abc") == 0xFFCCBBAA'u32
assert color.hex("#abcd") == 0xDDCCBBAA'u32
assert color.hex("#123456") == 0xFF563412'u32
assert color.hex("#12345678") == 0x78563412
assert color.hex("") == 0
assert color.hex("rgb") == 0
# shorter inputs are read as if NUL-padded (KIT reads past the terminator)
assert color.hex("#12") == 0xFF002211'u32
assert color.hex("#12345") == 0xFF503412'u32
assert color.hex("#1234567") == 0x70563412
assert color.hex("#ggg") == 0xFF101010'u32

# channel extraction
assert color.r(0x11223344) == 0x44
assert color.g(0x11223344) == 0x33
assert color.b(0x11223344) == 0x22
assert color.a(0x11223344) == 0x11
assert color.r(0xFF4D2DD3'u32) == 0xD3
assert color.g(0xFF4D2DD3'u32) == 0x2D
assert color.b(0xFF4D2DD3'u32) == 0x4D
assert color.a(0xFF4D2DD3'u32) == 0xFF

# hsv / hsva uint8 arithmetic
assert color.hsv(0, 0, 255) == 0xFFFEFEFF'u32
assert color.hsv(0, 128, 255) == 0xFF7E7FFF'u32
assert color.hsva(0, 128, 255, 128) == 0x807E7FFF'u32
assert color.hsv(0, 255, 255) == 0xFF0000FF'u32
assert color.hsv(43, 255, 255) == 0xFF00FFFE'u32
assert color.hsv(86, 255, 255) == 0xFF00FF00'u32
assert color.hsv(170, 255, 255) == 0xFFFF0900'u32
assert color.hsv(255, 255, 255) == 0xFF0F00FF'u32

# rgb / rgba
assert color.rgb(255, 128, 0) == 0xFF0080FF'u32
assert color.rgba(255, 128, 0, 0) == 0x000080FF
assert color.rgba(255, 128, 0, 255) == 0xFF0080FF'u32
assert color.rgb(127.5, 63.25, 255) == 0xFFFF3F7F'u32
assert color.rgba(127.5, 63.25, 255, 64.5) == 0x40FF3F7F
assert color.rgb(127, 0, 255) == 0xFFFF007F'u32
# Out-of-range floats are clamped (KIT leaves the conversion undefined).
assert color.rgb(-10, 300, 127.9) == 0xFF7FFF00'u32

# palette
palette.set(0, 0x11223344)
assert palette.get(0) == 0x11223344
palette.set(3, 0xAABBCCDD'u32)
assert palette.get(0) == 0x11223344
assert palette.get(1) == 0
assert palette.get(2) == 0
assert palette.get(3) == 0xAABBCCDD'u32
palette.set(1, 0x01020304)
assert palette.get(1) == 0x01020304
assert palette.get(99) == 0

echo "ok"
