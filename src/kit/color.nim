## KIT's colour helpers and palette. `std/colors` supplies `Color`,
## `rgb`/`rgba` (uint8), `parseColor`, CSS names and `r`/`g`/`b`/`a`; this
## module re-exports it and keeps KIT's HSV and float-RGBA conversions and
## the palette.

{.feature: "assumeSync".}

import std/colors
export colors

# C converts a float to uint8_t without a range check (undefined outside
# 0..255); clamp to the nearest valid value and truncate toward zero.
func toByte(x: float32): uint8 =
  if x <= 0:
    result = 0
  elif x >= 255:
    result = 255
  elif x > 0:
    result = uint8(x)
  else:
    result = 0

func packRgba(r, g, b, a: uint8): Color =
  result = Color((uint32(r) shl 24) or (uint32(g) shl 16) or
    (uint32(b) shl 8) or uint32(a))

proc hsva*(h, s, v, a: float32): Color =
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

proc hsv*(h, s, v: float32): Color =
  result = hsva(h, s, v, 255)

proc rgba*(r, g, b, a: float32): Color =
  result = packRgba(toByte(r), toByte(g), toByte(b), toByte(a))

var paletteStore: seq[Color] = @[]

proc setPaletteColor*(index: uint32; c: Color) =
  let idx = int(index)
  if idx >= paletteStore.len:
    # KIT resizes the array to `index` and then writes palette_[index], one
    # past the end; resize to index + 1 and write the requested slot.
    paletteStore.setLen(idx + 1)
  paletteStore[idx] = c

proc paletteColor*(index: uint32): Color =
  let idx = int(index)
  # KIT reads palette_[index] without a bounds check.
  result = Color(0)
  if idx >= 0 and idx < paletteStore.len:
    result = paletteStore[idx]
