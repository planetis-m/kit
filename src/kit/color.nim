## KIT's colour packing and conversion helpers.

func charAt(s: string; i: int): int =
  # KIT reads past the terminator for short inputs; treat the end of the
  # Nim string as NUL.
  result = 0
  if i >= 0 and i < s.len:
    result = ord(s[i])

func arShift6(x: int): int =
  if x >= 0:
    result = x div 64
  else:
    result = -((-x + 63) div 64)

# C computes H(c) with a signed char; reproduce its arithmetic shift.
func hval(s: string; i: int): int =
  let v = charAt(s, i)
  let signed = if v >= 128: v - 256 else: v
  result = (signed and 15) + arShift6(signed) * 9

func packRgba(r, g, b, a: uint8): uint32 =
  result = uint32(r) or (uint32(g) shl 8) or (uint32(b) shl 16) or
    (uint32(a) shl 24)

proc hex*(s: string): uint32 =
  if charAt(s, 0) == ord('#') and
      (charAt(s, 4) == 0 or charAt(s, 5) == 0):
    let r = uint8((hval(s, 1) * 0x11) and 0xFF)
    let g = uint8((hval(s, 2) * 0x11) and 0xFF)
    let b = uint8((hval(s, 3) * 0x11) and 0xFF)
    let a = if charAt(s, 4) != 0:
      uint8((hval(s, 4) * 0x11) and 0xFF)
    else:
      255'u8
    result = packRgba(r, g, b, a)
  elif not (charAt(s, 0) == ord('#') and
      (charAt(s, 7) == 0 or charAt(s, 9) == 0)):
    result = 0'u32
  else:
    let r = uint8((hval(s, 1) * 16 + hval(s, 2)) and 0xFF)
    let g = uint8((hval(s, 3) * 16 + hval(s, 4)) and 0xFF)
    let b = uint8((hval(s, 5) * 16 + hval(s, 6)) and 0xFF)
    let a = if charAt(s, 7) != 0:
      uint8((hval(s, 7) * 16 + hval(s, 8)) and 0xFF)
    else:
      255'u8
    result = packRgba(r, g, b, a)

# C converts a float to uint8_t without a range check (undefined outside
# 0..255); clamp to the nearest valid value and truncate toward zero.
func toByte(x: float32): uint8 =
  if x <= 0.0'f32:
    result = 0'u8
  elif x >= 255.0'f32:
    result = 255'u8
  elif x > 0.0'f32:
    result = uint8(x)
  else:
    result = 0'u8

proc hsva*(h, s, v, a: float32): uint32 =
  let hb = int(toByte(h))
  let sb = int(toByte(s))
  let vb = int(toByte(v))
  let i = hb div 43
  let f = (hb mod 43) * 6
  let p = (vb * (255 - sb)) shr 8
  let q = (vb * (255 - ((sb * f) shr 8))) shr 8
  let t = (vb * (255 - ((sb * (255 - f)) shr 8))) shr 8
  let rr =
    if i == 0 or i == 5: vb
    elif i == 1: q
    elif i == 2 or i == 3: p
    else: t
  let gg =
    if i == 0: t
    elif i == 1 or i == 2: vb
    elif i == 3: q
    else: p
  let bb =
    if i == 0: p
    elif i == 1: p
    elif i == 2: t
    elif i == 3 or i == 4: vb
    else: q
  result = packRgba(uint8(rr), uint8(gg), uint8(bb), toByte(a))

proc hsv*(h, s, v: float32): uint32 =
  result = hsva(h, s, v, 255.0'f32)

proc rgba*(r, g, b, a: float32): uint32 =
  result = packRgba(toByte(r), toByte(g), toByte(b), toByte(a))

proc rgb*(r, g, b: float32): uint32 =
  result = rgba(r, g, b, 255.0'f32)

proc r*(c: uint32): uint8 = uint8(c and 0xFF'u32)
proc g*(c: uint32): uint8 = uint8((c shr 8) and 0xFF'u32)
proc b*(c: uint32): uint8 = uint8((c shr 16) and 0xFF'u32)
proc a*(c: uint32): uint8 = uint8((c shr 24) and 0xFF'u32)
