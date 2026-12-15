## Golden probe test for color and ease.
##
## Expected `name<TAB>value` lines were recorded from the reference C
## implementation on 2026-12-15 and live in tests/data/probe_expected.txt.

import std/[assertions, bitops, strutils, syncio]
import kit/[color, ease]

{.feature: "assumeSync".}

const ExpectedPath = "tests/data/probe_expected.txt"

var expectedLines: seq[string] = @[]
var expectedIndex = 0

proc loadExpected() {.raises.} =
  expectedLines = @[]
  expectedIndex = 0
  let content = readFile(ExpectedPath)
  for line in splitLines(content):
    if line.len == 0 or line[0] == '#':
      continue
    expectedLines.add line

proc putStr(name, value: string) =
  assert expectedIndex < expectedLines.len,
    &("missing expected value for ", name)
  let line = &(name, "\t", value)
  let expected = expectedLines[expectedIndex]
  inc expectedIndex
  assert line == expected,
    &("probe mismatch: got `", line, "` expected `", expected, "`")

proc putInt(name: string; value: int) =
  putStr(name, $value)

proc putU32(name: string; value: uint32) =
  putStr(name, $value)

proc putU64(name: string; value: uint64) =
  putStr(name, $value)

proc putBool(name: string; value: bool) =
  putStr(name, if value: "1" else: "0")

proc fmt9(x: float32): string =
  ## C `%.9g` equivalent for a float32 value.
  let s = formatFloat(float64(x), ffDefault, 9)
  let e = s.find('e')
  var endPos = s.len
  if e >= 0:
    endPos = e
  var dot = -1
  var i = 0
  while i < endPos:
    if s[i] == '.':
      dot = i
      i = endPos
    else:
      inc i
  var res = s
  if dot >= 0:
    var last = endPos
    while last > dot + 1 and s[last - 1] == '0':
      dec last
    if last == dot + 1:
      dec last
    res = s.substr(0, last - 1)
    if endPos < s.len:
      res.add s.substr(endPos, s.len - 1)
  result = res

proc putFloat(name: string; value: float32) =
  putStr(name, fmt9(value))

func legacyColor(x: uint32): Color =
  result = rgba(uint8(x and 0xFF), uint8((x shr 8) and 0xFF),
    uint8((x shr 16) and 0xFF), uint8((x shr 24) and 0xFF))

func legacyPack(c: Color): uint32 =
  result = uint32(r(c)) or (uint32(g(c)) shl 8) or
    (uint32(b(c)) shl 16) or (uint32(a(c)) shl 24)

proc probeHex(s: string) =
  var c = Color(0)
  try:
    c = parseColor(s)
  except ErrorCode as e:
    discard e
  putU32(&("color.hex(", s, ")"), legacyPack(c))

proc probeColorQueries() =
  probeHex("#abc")
  probeHex("#abcd")
  probeHex("#123456")
  probeHex("#12345678")

  let colors = [0x00000000'u32, 0x11223344, 0xFF4D2DD3'u32, 0xFFFFFFFF'u32]
  let names = ["0x00000000", "0x11223344", "0xFF4D2DD3", "0xFFFFFFFF"]
  for i in 0 ..< colors.len:
    let c = legacyColor(colors[i])
    putU32(&("color.r(", names[i], ")"), uint32(r(c)))
    putU32(&("color.g(", names[i], ")"), uint32(g(c)))
    putU32(&("color.b(", names[i], ")"), uint32(b(c)))
    putU32(&("color.a(", names[i], ")"), uint32(a(c)))

proc probeColorGrid() =
  let hs = [0, 43, 86, 170, 255]
  let ss = [0, 128, 255]
  let vs = [0, 128, 255]
  for hi in 0 ..< hs.len:
    for si in 0 ..< ss.len:
      for vi in 0 ..< vs.len:
        let h = hs[hi]
        let s = ss[si]
        let v = vs[vi]
        let n1 = &("color.hsv(", h, ",", s, ",", v, ")")
        putU32(n1, legacyPack(hsvColor(float32(h), float32(s), float32(v))))
        let n2 = &("color.hsva(", h, ",", s, ",", v, ",128)")
        putU32(n2, legacyPack(hsvaColor(float32(h), float32(s), float32(v), 128)))

  let cs = [0, 127, 255]
  for ri in 0 ..< cs.len:
    for gi in 0 ..< cs.len:
      for bi in 0 ..< cs.len:
        let rv = cs[ri]
        let gv = cs[gi]
        let bv = cs[bi]
        let n1 = &("color.rgb(", rv, ",", gv, ",", bv, ")")
        putU32(n1, legacyPack(rgb(uint8(rv), uint8(gv), uint8(bv))))
        let n2 = &("color.rgba(", rv, ",", gv, ",", bv, ",128)")
        putU32(n2, legacyPack(rgba(uint8(rv), uint8(gv), uint8(bv),
          uint8(128))))

  const R127: float32 = 127.5
  const G63: float32 = 63.25
  const B255: float32 = 255
  const A64: float32 = 64.5
  putU32("color.rgb(127.5,63.25,255)",
    legacyPack(rgbaColor(R127, G63, B255, 255)))
  putU32("color.rgba(127.5,63.25,255,64.5)",
    legacyPack(rgbaColor(R127, G63, B255, A64)))
  const R255: float32 = 255
  const G128: float32 = 128
  const B0: float32 = 0
  putU32("color.rgba(255,128,0,0)", legacyPack(rgbaColor(R255, G128, B0, 0)))
  putU32("color.rgba(255,128,0,255)", legacyPack(rgbaColor(R255, G128, B0, 255)))

proc probeEndian() =
  when defined(bigEndian):
    putBool("endian.big", true)
    putBool("endian.little", false)
  else:
    putBool("endian.big", false)
    putBool("endian.little", true)
  # `endian` is gone: std/bitops byteSwap covers the integer swaps.
  putU32("endian.swapBytes(0x1234)",
    uint32(byteSwap(0x1234'u16)))
  putU32("endian.swapBytes(0x12345678)",
    byteSwap(0x12345678'u32))
  putU64("endian.swapBytes(0x0102030405060708)",
    byteSwap(0x0102030405060708'u64))
  putFloat("endian.swapBytes(1)",
    cast[float32](byteSwap(cast[uint32](1'f32))))
  putFloat("endian.swapBytes(0)",
    cast[float32](byteSwap(cast[uint32](0'f32))))
  putFloat("endian.swapBytes(-2.5)",
    cast[float32](byteSwap(cast[uint32](-2.5'f32))))

proc probeEase() =
  let curves: array[34, tuple[name: string, fn: Ease]] = [
    ("zero", Zero), ("one", One), ("linear", Linear),
    ("out.sine", OutSine), ("out.quad", OutQuad), ("out.cubic", OutCubic),
    ("out.quart", OutQuart), ("out.quint", OutQuint),
    ("out.expo", OutExpo), ("out.circ", OutCirc), ("out.back", OutBack),
    ("out.elastic", OutElastic), ("out.bounce", OutBounce),
    ("in.sine", InSine), ("in.quad", InQuad), ("in.cubic", InCubic),
    ("in.quart", InQuart), ("in.quint", InQuint),
    ("in.expo", InExpo), ("in.circ", InCirc), ("in.back", InBack),
    ("in.elastic", InElastic), ("in.bounce", InBounce),
    ("inout.sine", InOutSine), ("inout.quad", InOutQuad),
    ("inout.cubic", InOutCubic), ("inout.quart", InOutQuart),
    ("inout.quint", InOutQuint),
    ("inout.expo", InOutExpo), ("inout.circ", InOutCirc),
    ("inout.back", InOutBack), ("inout.elastic", InOutElastic),
    ("inout.bounce", InOutBounce), ("inout.perlin", InOutPerlin)
  ]
  for i in 0 ..< curves.len:
    for tenth in 0 .. 10:
      let t = float32(tenth) / 10
      let line = &("ease.ping(", curves[i].name, ",", tenth, ")")
      putFloat(line, easePing(t, curves[i].fn))

proc main() {.raises.} =
  loadExpected()
  probeColorQueries()
  probeColorGrid()
  probeEndian()
  probeEase()
  assert expectedIndex == expectedLines.len,
    &("unused expected values: ", expectedLines.len - expectedIndex)
  echo "ok"

try:
  main()
except:
  quit "FAILURE: tprobe"
