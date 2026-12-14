import std/[assertions, syncio]
import kit/[color, palette]

# hex: #rgb, #rgba, #rrggbb, #rrggbbaa
assert color.hex("#102") == 0xFF220011'u32
assert color.hex("#abc") == 0xFFCCBBAA'u32
assert color.hex("#abcd") == 0xDDCCBBAA'u32
assert color.hex("#123456") == 0xFF563412'u32
assert color.hex("#12345678") == 0x78563412'u32
assert color.hex("") == 0'u32
assert color.hex("rgb") == 0'u32
# shorter inputs are read as if NUL-padded (KIT reads past the terminator)
assert color.hex("#12") == 0xFF002211'u32
assert color.hex("#12345") == 0xFF503412'u32
assert color.hex("#1234567") == 0x70563412'u32
assert color.hex("#ggg") == 0xFF101010'u32

# channel extraction
assert color.r(0x11223344'u32) == 0x44'u8
assert color.g(0x11223344'u32) == 0x33'u8
assert color.b(0x11223344'u32) == 0x22'u8
assert color.a(0x11223344'u32) == 0x11'u8
assert color.r(0xFF4D2DD3'u32) == 0xD3'u8
assert color.g(0xFF4D2DD3'u32) == 0x2D'u8
assert color.b(0xFF4D2DD3'u32) == 0x4D'u8
assert color.a(0xFF4D2DD3'u32) == 0xFF'u8

# hsv / hsva uint8 arithmetic
assert color.hsv(0.0'f32, 0.0'f32, 255.0'f32) == 0xFFFEFEFF'u32
assert color.hsv(0.0'f32, 128.0'f32, 255.0'f32) == 0xFF7E7FFF'u32
assert color.hsva(0.0'f32, 128.0'f32, 255.0'f32, 128.0'f32) == 0x807E7FFF'u32
assert color.hsv(0.0'f32, 255.0'f32, 255.0'f32) == 0xFF0000FF'u32
assert color.hsv(43.0'f32, 255.0'f32, 255.0'f32) == 0xFF00FFFE'u32
assert color.hsv(86.0'f32, 255.0'f32, 255.0'f32) == 0xFF00FF00'u32
assert color.hsv(170.0'f32, 255.0'f32, 255.0'f32) == 0xFFFF0900'u32
assert color.hsv(255.0'f32, 255.0'f32, 255.0'f32) == 0xFF0F00FF'u32

# rgb / rgba
assert color.rgb(255.0'f32, 128.0'f32, 0.0'f32) == 0xFF0080FF'u32
assert color.rgba(255.0'f32, 128.0'f32, 0.0'f32, 0.0'f32) == 0x000080FF'u32
assert color.rgba(255.0'f32, 128.0'f32, 0.0'f32, 255.0'f32) == 0xFF0080FF'u32
assert color.rgb(127.5'f32, 63.25'f32, 255.0'f32) == 0xFFFF3F7F'u32
assert color.rgba(127.5'f32, 63.25'f32, 255.0'f32, 64.5'f32) == 0x40FF3F7F'u32
assert color.rgb(127.0'f32, 0.0'f32, 255.0'f32) == 0xFFFF007F'u32
# Out-of-range floats are clamped (KIT leaves the conversion undefined).
assert color.rgb(-10.0'f32, 300.0'f32, 127.9'f32) == 0xFF7FFF00'u32

# palette
palette.set(0'u32, 0x11223344'u32)
assert palette.get(0'u32) == 0x11223344'u32
palette.set(3'u32, 0xAABBCCDD'u32)
assert palette.get(0'u32) == 0x11223344'u32
assert palette.get(1'u32) == 0'u32
assert palette.get(2'u32) == 0'u32
assert palette.get(3'u32) == 0xAABBCCDD'u32
palette.set(1'u32, 0x01020304'u32)
assert palette.get(1'u32) == 0x01020304'u32
assert palette.get(99'u32) == 0'u32

echo "ok"
