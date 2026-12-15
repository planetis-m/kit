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
  assert hsv(0, 0, 255) == Color(0xFFFEFEFF)
  assert hsv(0, 128, 255) == Color(0xFF7F7EFF)
  assert hsva(0, 128, 255, 128) == Color(0xFF7F7E80)
  assert hsv(0, 255, 255) == Color(0xFF0000FF)
  assert hsv(43, 255, 255) == Color(0xFEFF00FF)
  assert hsv(86, 255, 255) == Color(0x00FF00FF)
  assert hsv(170, 255, 255) == Color(0x0009FFFF)
  assert hsv(255, 255, 255) == Color(0xFF000FFF)

  # rgb / rgba (uint8 stdlib and float conversion)
  assert rgb(255, 128, 0) == Color(0xFF8000FF)
  assert rgba(255'u8, 128'u8, 0'u8, 0'u8) == Color(0xFF800000)
  assert rgba(255'u8, 128'u8, 0'u8, 255'u8) == Color(0xFF8000FF)
  let r127: float32 = 127.5
  let g63: float32 = 63.25
  let b255: float32 = 255
  let a64: float32 = 64.5
  assert rgba(r127, g63, b255, 255) == Color(0x7F3FFFFF)
  assert rgba(r127, g63, b255, a64) == Color(0x7F3FFF40)
  let g0: float32 = 0
  assert rgba(127, g0, 255, 255) == Color(0x7F00FFFF)
  # Out-of-range floats are clamped (KIT leaves the conversion undefined).
  let rNeg: float32 = -10
  let gHigh: float32 = 300
  let bFrac: float32 = 127.9
  assert rgba(rNeg, gHigh, bFrac, 255) == Color(0x00FF7FFF)

  # palette
  setPaletteColor(0, Color(0x11223344))
  assert paletteColor(0) == Color(0x11223344)
  setPaletteColor(3, Color(0xAABBCCDD'u32))
  assert paletteColor(0) == Color(0x11223344)
  assert paletteColor(1) == Color(0)
  assert paletteColor(2) == Color(0)
  assert paletteColor(3) == Color(0xAABBCCDD'u32)
  setPaletteColor(1, Color(0x01020304))
  assert paletteColor(1) == Color(0x01020304)
  assert paletteColor(99) == Color(0)

  echo "ok"

try:
  main()
except:
  quit "FAILURE: tcolor"
