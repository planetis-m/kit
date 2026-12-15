import std/[assertions, syncio]
import kit/color

proc rejects(s: string): bool =
  try:
    discard parseColor(s)
    result = false
  except ErrorCode as e:
    result = e == ValueError

proc main() {.raises.} =
  # std/colors parseColor replaces KIT's permissive color.hex: #rgb, #rgba,
  # #rrggbb and #rrggbbaa, invalid strings raise ValueError.
  assert parseColor("#102") == Color(0x110022FF)
  assert parseColor("#abc") == Color(0xAABBCCFF)
  assert parseColor("#abcd") == Color(0xAABBCCDD)
  assert parseColor("#123456") == Color(0x123456FF)
  assert parseColor("#12345678") == Color(0x12345678)

  assert rejects("")
  assert rejects("rgb")
  assert rejects("#12")
  assert rejects("#12345")
  assert rejects("#1234567")
  assert rejects("#ggg")

  # channel extraction (Color is 0xRRGGBBAA)
  assert r(Color(0x11223344)) == 0x11
  assert g(Color(0x11223344)) == 0x22
  assert b(Color(0x11223344)) == 0x33
  assert a(Color(0x11223344)) == 0x44
  assert r(Color(0xFF4D2DD3'u32)) == 0xFF
  assert g(Color(0xFF4D2DD3'u32)) == 0x4D
  assert b(Color(0xFF4D2DD3'u32)) == 0x2D
  assert a(Color(0xFF4D2DD3'u32)) == 0xD3

  # hsv / hsva uint8 arithmetic
  assert hsvColor(0, 0, 255) == Color(0xFFFEFEFF)
  assert hsvColor(0, 128, 255) == Color(0xFF7F7EFF)
  assert hsvaColor(0, 128, 255, 128) == Color(0xFF7F7E80)
  assert hsvColor(0, 255, 255) == Color(0xFF0000FF)
  assert hsvColor(43, 255, 255) == Color(0xFEFF00FF)
  assert hsvColor(86, 255, 255) == Color(0x00FF00FF)
  assert hsvColor(170, 255, 255) == Color(0x0009FFFF)
  assert hsvColor(255, 255, 255) == Color(0xFF000FFF)

  # rgb / rgba (uint8 stdlib and float conversion)
  assert rgb(255, 128, 0) == Color(0xFF8000FF)
  assert rgba(255'u8, 128'u8, 0'u8, 0'u8) == Color(0xFF800000)
  assert rgba(255'u8, 128'u8, 0'u8, 255'u8) == Color(0xFF8000FF)
  const R127: float32 = 127.5
  const G63: float32 = 63.25
  const B255: float32 = 255
  const A64: float32 = 64.5
  assert rgbaColor(R127, G63, B255, 255) == Color(0x7F3FFFFF)
  assert rgbaColor(R127, G63, B255, A64) == Color(0x7F3FFF40)
  const G0: float32 = 0
  assert rgbaColor(127, G0, 255, 255) == Color(0x7F00FFFF)
  # Out-of-range floats are clamped (KIT leaves the conversion undefined).
  const RNeg: float32 = -10
  const GHigh: float32 = 300
  const BFrac: float32 = 127.9
  assert rgbaColor(RNeg, GHigh, BFrac, 255) == Color(0x00FF7FFF)

  # palette
  paletteColor(0, Color(0x11223344))
  assert paletteColor(0) == Color(0x11223344)
  paletteColor(3, Color(0xAABBCCDD'u32))
  assert paletteColor(0) == Color(0x11223344)
  assert paletteColor(1) == Color(0)
  assert paletteColor(2) == Color(0)
  assert paletteColor(3) == Color(0xAABBCCDD'u32)
  paletteColor(1, Color(0x01020304))
  assert paletteColor(1) == Color(0x01020304)
  assert paletteColor(99) == Color(0)

  echo "ok"

try:
  main()
except:
  quit "FAILURE: tcolor"
