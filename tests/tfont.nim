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
assert font.bold(f, 1)
assert font.bold(f)
assert not font.bold(f, 0)
assert not font.bold(f)
assert not font.bold(f, 2)
assert not font.bold(f)

assert not font.italic(f)
assert font.italic(f, 1)
assert font.italic(f)
assert not font.italic(f, 0)
assert not font.italic(f)

assert not font.strike(f)
assert font.strike(f, 1)
assert font.strike(f)
assert not font.strike(f, 0)
assert not font.strike(f)

assert not font.underline(f)
assert font.underline(f, 1)
assert font.underline(f)
assert not font.underline(f, 0)
assert not font.underline(f)

# outline
assert font.outline(f) == 0
assert font.outline(f, 2) == 2
assert font.outline(f) == 2
assert font.outline(f, 0) == 0
assert font.outline(f) == 0

# align round trips, invalid mode only queries
assert font.align(f) == 'l'
assert font.align(f, "c") == 'c'
assert font.align(f) == 'c'
assert font.align(f, "r") == 'r'
assert font.align(f) == 'r'
assert font.align(f, "x") == 'r'
assert font.align(f, "l") == 'l'

# direction round trips, invalid mode only queries
assert font.direction(f) == 'l'
assert font.direction(f, "r") == 'r'
assert font.direction(f) == 'r'
assert font.direction(f, "t") == 't'
assert font.direction(f) == 't'
assert font.direction(f, "b") == 'b'
assert font.direction(f) == 'b'
assert font.direction(f, "x") == 'b'
assert font.direction(f, "l") == 'l'

# hinting round trips, invalid mode only queries
assert font.hinting(f) == 'n'
assert font.hinting(f, "0") == '0'
assert font.hinting(f) == '0'
assert font.hinting(f, "l") == 'l'
assert font.hinting(f) == 'l'
assert font.hinting(f, "m") == 'm'
assert font.hinting(f) == 'm'
# KIT notes that (s)ubpixel hinting is not working; SDL3_ttf 3.2.2
# reports light hinting after setting it.
let subpixel = font.hinting(f, "s")
assert subpixel == 's' or subpixel == 'l'
assert font.hinting(f) == subpixel
assert font.hinting(f, "n") == 'n'
assert font.hinting(f) == 'n'
assert font.hinting(f, "x") == 'n'

# spacing: integral and fractional input both query the 3.2.2 gap result 0
assert font.spacing(f, 2) == 0
assert font.spacing(f, 1.5) == 0
assert font.spacing(f) == 0

# bake at each quality and with unlimited width
for quality in 0 .. 3:
  let surf = font.bake(f, quality, 0xFFFFFFFF'u32, 0xFF000000'u32, 0,
    "Hello")
  assert surf != nil
  assert surf[].w > 0
  assert surf[].h > 0
  SDL_DestroySurface(surf)

let unlimited = font.bake(f, 2, 0xFFFFFFFF'u32, 0xFF000000'u32, -1,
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
