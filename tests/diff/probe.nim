# Nimony twin of tools/kitref/probe.c. Prints the same `name<TAB>value` lines.
import std/[strutils, syncio]
import kit/[types, color, strings, endian, ease, json, xml, os]

proc putStr(name, value: string) =
  echo &(name, "\t", value)

proc putInt(name: string; value: int) =
  echo &(name, "\t", value)

proc putU32(name: string; value: uint32) =
  echo &(name, "\t", value)

proc putU64(name: string; value: uint64) =
  echo &(name, "\t", value)

proc putBool(name: string; value: bool) =
  if value:
    echo &(name, "\t1")
  else:
    echo &(name, "\t0")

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

proc probeHex(s: string) =
  putU32(&("color.hex(", s, ")"), color.hex(s))

proc probeMatch(insensitive: bool; s, pat: string) =
  let prefix = if insensitive: "strmatchi" else: "strmatch"
  let name = &(prefix, "(\"", s, "\",\"", pat, "\")")
  if insensitive:
    putBool(name, strings.matchi(s, pat))
  else:
    putBool(name, strings.match(s, pat))

proc probeCount(s: string; ch: char) =
  putInt(&("strcnt(\"", s, "\",'", ch, "')"), strings.count(s, ch))

proc probeHash(s: string) =
  putU64(&("hash(\"", s, "\")"), strings.hash(s))

proc probeColorQueries() =
  probeHex("#abc")
  probeHex("#abcd")
  probeHex("#123456")
  probeHex("#12345678")
  probeHex("")
  probeHex("rgb")
  probeHex("#12")
  probeHex("#12345")
  probeHex("#1234567")
  probeHex("#ggg")

  let colors = [0x00000000'u32, 0x11223344'u32, 0xFF4D2DD3'u32, 0xFFFFFFFF'u32]
  let names = ["0x00000000", "0x11223344", "0xFF4D2DD3", "0xFFFFFFFF"]
  for i in 0 ..< colors.len:
    let c = colors[i]
    putU32(&("color.r(", names[i], ")"), uint32(color.r(c)))
    putU32(&("color.g(", names[i], ")"), uint32(color.g(c)))
    putU32(&("color.b(", names[i], ")"), uint32(color.b(c)))
    putU32(&("color.a(", names[i], ")"), uint32(color.a(c)))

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
        putU32(n1, color.hsv(float32(h), float32(s), float32(v)))
        let n2 = &("color.hsva(", h, ",", s, ",", v, ",128)")
        putU32(n2, color.hsva(float32(h), float32(s), float32(v), 128'f32))

  let cs = [0, 127, 255]
  for ri in 0 ..< cs.len:
    for gi in 0 ..< cs.len:
      for bi in 0 ..< cs.len:
        let r = cs[ri]
        let g = cs[gi]
        let b = cs[bi]
        let n1 = &("color.rgb(", r, ",", g, ",", b, ")")
        putU32(n1, color.rgb(float32(r), float32(g), float32(b)))
        let n2 = &("color.rgba(", r, ",", g, ",", b, ",128)")
        putU32(n2, color.rgba(float32(r), float32(g), float32(b), 128'f32))

  putU32("color.rgb(127.5,63.25,255)", color.rgb(127.5'f32, 63.25'f32, 255'f32))
  putU32("color.rgba(127.5,63.25,255,64.5)",
    color.rgba(127.5'f32, 63.25'f32, 255'f32, 64.5'f32))
  putU32("color.rgba(255,128,0,0)", color.rgba(255'f32, 128'f32, 0'f32, 0'f32))
  putU32("color.rgba(255,128,0,255)", color.rgba(255'f32, 128'f32, 0'f32, 255'f32))

proc probeConstants() =
  putU32("KIT_BLACK", kitBlack)
  putU32("KIT_GRAY1", kitGray1)
  putU32("KIT_GRAY2", kitGray2)
  putU32("KIT_WHITE", kitWhite)
  putU32("KIT_NAVY", kitNavy)
  putU32("KIT_PURPLE", kitPurple)
  putU32("KIT_TEAL", kitTeal)
  putU32("KIT_BROWN", kitBrown)
  putU32("KIT_BLUE", kitBlue)
  putU32("KIT_RED", kitRed)
  putU32("KIT_GREEN", kitGreen)
  putU32("KIT_ORANGE", kitOrange)
  putU32("KIT_CYAN", kitCyan)
  putU32("KIT_PINK", kitPink)
  putU32("KIT_AQUA", kitAqua)
  putU32("KIT_YELLOW", kitYellow)

proc probeStrings() =
  let ss = ["", "", "", "abc", "abc", "a.c", "abc", "abc", "abc",
            "abc", "abc", "ab", "abc", "abc", "abc", "abc", "AbC",
            "AbC", "a.c", "aXc", "abc", "abc"]
  let ps = ["*", "", "?", "abc", "a?c", "a?c", "a*c", "*", "*b*",
            "a**c", "ab", "abc", "a?d", "a*d", "abc*", "*abc", "abc",
            "a?c", "a.c", "a.c", "A*C", "a.c"]
  for i in 0 ..< ss.len:
    probeMatch(false, ss[i], ps[i])
    probeMatch(true, ss[i], ps[i])

  probeCount("banana", 'a')
  probeCount("", 'a')
  probeCount("a,b,,c", ',')
  probeCount("aaaa", 'a')

  probeHash("")
  probeHash("a")
  probeHash("hello")
  probeHash("KIT")
  probeHash("#rgb")

proc probeEndian() =
  putBool("endian.big", endian.big())
  putBool("endian.little", endian.little())
  putU32("endian.swap16(0x1234)", uint32(endian.swap16(0x1234'u16)))
  putU32("endian.swap32(0x12345678)", endian.swap32(0x12345678'u32))
  putU64("endian.swap64(0x0102030405060708)",
    endian.swap64(0x0102030405060708'u64))
  putFloat("endian.swapf(1)", endian.swapf(1.0'f32))
  putFloat("endian.swapf(0)", endian.swapf(0.0'f32))
  putFloat("endian.swapf(-2.5)", endian.swapf(-2.5'f32))

proc probeEase() =
  let names = ["zero", "one", "linear",
    "out.sine", "out.quad", "out.cubic", "out.quart", "out.quint",
    "out.expo", "out.circ", "out.back", "out.elastic", "out.bounce",
    "in.sine", "in.quad", "in.cubic", "in.quart", "in.quint",
    "in.expo", "in.circ", "in.back", "in.elastic", "in.bounce",
    "inout.sine", "inout.quad", "inout.cubic", "inout.quart", "inout.quint",
    "inout.expo", "inout.circ", "inout.back", "inout.elastic", "inout.bounce",
    "inout.perlin"]
  for i in 0 ..< names.len:
    for tenth in 0 .. 10:
      let t = float32(tenth) / 10.0'f32
      let line = &("ease.ping(", names[i], ",", tenth, ")")
      putFloat(line, ease.ping(t, names[i]))

proc probeJson() =
  let doc = &("{\"abc\": 42.5, \"integer\": 256, \"hello\": \"world\", ",
              "\"nullv\": null, \"children\": {\"a\": 1, \"b\": 2, \"c\": 3}, ",
              "\"array\": [1, 2, -3, 4, 5]}")
  putBool("json.push", json.push(doc))
  putBool("json.node(/children/a)", json.node("/children/a"))
  putInt("json.integer(/integer)", json.integer("/integer"))
  putFloat("json.floating(/abc)", float32(json.floating("/abc")))
  putFloat("json.floating(/integer)", float32(json.floating("/integer")))
  putStr("json.str(/hello)", json.str("/hello"))
  putStr("json.str(/nullv)", json.str("/nullv"))
  putInt("json.count(/children)", json.count("/children"))
  putInt("json.count(/array)", json.count("/array"))
  putInt("json.integer(/array[2])", json.integer("/array[2]"))
  putInt("json.integer(/children.b)", json.integer("/children.b"))
  putInt("json.integer(/children[c])", json.integer("/children[c]"))
  putInt("json.integer(/missing)", json.integer("/missing"))
  putBool("json.node(/missing)", json.node("/missing"))
  putBool("json.pop", json.pop())
  putBool("json.pop_empty", json.pop())

proc probeXml() =
  let doc = &("<person created=\"2006-11-11T19:23\" modified=\"2006-12-31T23:59\">",
              "<firstName>Robert</firstName>",
              "<lastName>Smith</lastName>",
              "<address type=\"home\">",
              "<street>12345 Sixth Ave</street>",
              "<city>Anytown</city>",
              "<state>CA</state>",
              "<postalCode>98765-4321</postalCode>",
              "</address>",
              "<answer>42</answer><ratio>3.5</ratio>",
              "</person>")
  putBool("xml.push", xml.push(doc))
  putStr("xml.str(/person/firstName/$)", xml.str("/person/firstName/$"))
  putStr("xml.str(/person/address/@type)", xml.str("/person/address/@type"))
  putStr("xml.str(/person/address/city/$)", xml.str("/person/address/city/$"))
  putInt("xml.count(/person)", xml.count("/person"))
  putInt("xml.integer(/person/answer/$)", xml.integer("/person/answer/$"))
  putFloat("xml.floating(/person/ratio/$)",
    float32(xml.floating("/person/ratio/$")))
  putStr("xml.str(/person/missing/$)", xml.str("/person/missing/$"))
  xml.pop()

proc probeArgs() =
  putInt("os.argc", os.argc())
  putStr("os.argv(1)", os.argv(1))
  putStr("os.arg(--flag)", os.arg("--flag"))
  putStr("os.arg(--missing)", os.arg("--missing"))
  putStr("os.arg(--key=default)", os.arg("--key=default"))
  putStr("os.arg(--key)", os.arg("--key"))
  putStr("os.arg(--test=yes)", os.arg("--test=yes"))
  putStr("os.arg(--plain=fallback)", os.arg("--plain=fallback"))
  putStr("os.arg(--empty=fallback)", os.arg("--empty=fallback"))
  putStr("os.arg(--empty)", os.arg("--empty"))

probeColorQueries()
probeColorGrid()
probeConstants()
probeStrings()
probeEndian()
probeEase()
probeJson()
probeXml()
probeArgs()
