import std/[assertions, syncio]
import kit/ffi/[sdl_core, ttf, vendor]
import kit/[font, types]

let regular = KitDir & "/demos/res/B612Regular.ttf"
let boldItalic = KitDir & "/demos/res/B612BoldItalic.ttf"

assert TTF_Version() > 0

let f = font.open(24, regular)
assert f != Font(0)
assert $f == "1"
assert font.handle(f) != nil

# size get/set
assert font.size(f) == 24
assert font.size(f, 30) == 30
assert font.size(f) == 30
assert font.size(f, -1) == 30

# style toggles and queries
assert not font.bold(f)
assert font.bold(f, true)
assert font.bold(f)
assert not font.bold(f, false)
assert not font.bold(f)

assert not font.italic(f)
assert font.italic(f, true)
assert font.italic(f)
assert not font.italic(f, false)
assert not font.italic(f)

assert not font.strike(f)
assert font.strike(f, true)
assert font.strike(f)
assert not font.strike(f, false)
assert not font.strike(f)

assert not font.underline(f)
assert font.underline(f, true)
assert font.underline(f)
assert not font.underline(f, false)
assert not font.underline(f)

# outline
assert font.outline(f) == 0
assert font.outline(f, 2) == 2
assert font.outline(f) == 2
assert font.outline(f, 0) == 0
assert font.outline(f) == 0

# align round trips
assert font.align(f) == Left
font.align(f, Center)
assert font.align(f) == Center
font.align(f, Right)
assert font.align(f) == Right
font.align(f, Left)
assert font.align(f) == Left

# direction round trips
assert font.direction(f) == Ltr
font.direction(f, Rtl)
assert font.direction(f) == Rtl
font.direction(f, Ttb)
assert font.direction(f) == Ttb
font.direction(f, Btt)
assert font.direction(f) == Btt
font.direction(f, Ltr)
assert font.direction(f) == Ltr

# hinting round trips
assert font.hinting(f) == Normal
font.hinting(f, None)
assert font.hinting(f) == None
font.hinting(f, Light)
assert font.hinting(f) == Light
font.hinting(f, Mono)
assert font.hinting(f) == Mono
# KIT notes that (s)ubpixel hinting is not working; SDL3_ttf 3.2.2
# reports light hinting after setting it.
font.hinting(f, LightSubpixel)
let subpixel = font.hinting(f)
assert subpixel == LightSubpixel or subpixel == Light
font.hinting(f, Normal)
assert font.hinting(f) == Normal

# spacing: integral and fractional input both query the 3.2.2 gap result 0
assert font.spacing(f, 2) == 0
assert font.spacing(f, 1.5) == 0
assert font.spacing(f) == 0

# bake at each quality and with unlimited width
for quality in [Quality.Solid, Shaded, Blended, Lcd]:
  let surf = font.bake(f, quality, 0xFFFFFFFF'u32, 0xFF000000'u32, 0,
    "Hello")
  assert surf != nil
  assert surf[].w > 0
  assert surf[].h > 0
  SDL_DestroySurface(surf)

let unlimited = font.bake(f, Blended, 0xFFFFFFFF'u32, 0xFF000000'u32, -1,
  "Hello wrapped")
assert unlimited != nil
assert unlimited[].w > 0
assert unlimited[].h > 0
SDL_DestroySurface(unlimited)

# sdf flag passes through to the font
let sdfFont = font.open(24, regular, true)
assert sdfFont != Font(0)
assert font.handle(sdfFont) != nil

# fallback list with two files
let multi = font.open(20, regular & "," & boldItalic)
assert multi != Font(0)
assert multi != f
assert font.handle(multi) != nil
assert font.size(multi) == 20

# close closes all faces and zeroes the handle
var h = f
font.close(h)
assert h == Font(0)
font.close(h)
assert h == Font(0)

var mh = multi
font.close(mh)
assert mh == Font(0)

var sh = sdfFont
font.close(sh)
assert sh == Font(0)

echo "ok"
