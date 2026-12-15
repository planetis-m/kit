import std/[assertions, paths, syncio]
import kit/ffi/[sdl_core, ttf]
import kit/[font, types]

let regular = path("tests/data/B612Regular.ttf")
let boldItalic = path("tests/data/B612BoldItalic.ttf")

proc main() {.raises.} =
  assert TTF_Version() > 0

  let f = openFont([regular], 24)
  assert f != Font(0)
  assert uint32(f) == 1
  assert handle(f) != nil

  # size get/set
  assert f.size == 24
  f.size = 30
  assert f.size == 30

  # style toggles and queries
  assert not f.bold
  f.bold = true
  assert f.bold
  f.bold = false
  assert not f.bold

  assert not f.italic
  f.italic = true
  assert f.italic
  f.italic = false
  assert not f.italic

  assert not f.strike
  f.strike = true
  assert f.strike
  f.strike = false
  assert not f.strike

  assert not f.underline
  f.underline = true
  assert f.underline
  f.underline = false
  assert not f.underline

  # outline
  assert f.outline == 0
  f.outline = 2
  assert f.outline == 2
  f.outline = 0
  assert f.outline == 0

  # align round trips
  assert f.align == Left
  f.align = Center
  assert f.align == Center
  f.align = Right
  assert f.align == Right
  f.align = Left
  assert f.align == Left

  # direction round trips
  assert f.direction == Ltr
  f.direction = Rtl
  assert f.direction == Rtl
  f.direction = Ttb
  assert f.direction == Ttb
  f.direction = Btt
  assert f.direction == Btt
  f.direction = Ltr
  assert f.direction == Ltr

  # hinting round trips
  assert f.hinting == Normal
  f.hinting = None
  assert f.hinting == None
  f.hinting = Light
  assert f.hinting == Light
  f.hinting = Mono
  assert f.hinting == Mono
  # KIT notes that (s)ubpixel hinting is not working; SDL3_ttf 3.2.2
  # reports light hinting after setting it.
  f.hinting = LightSubpixel
  let subpixel = f.hinting
  assert subpixel == LightSubpixel or subpixel == Light
  f.hinting = Normal
  assert f.hinting == Normal

  # spacing: integral and fractional input both query the 3.2.2 gap result 0
  f.spacing = 2
  assert f.spacing == 0
  f.spacing = 1.5
  assert f.spacing == 0
  assert f.spacing == 0

  # bake at each quality and with unlimited width
  for quality in [Solid, Shaded, Blended, Lcd]:
    let surf = bake(f, "Hello", quality = quality)
    assert surf != nil
    assert surf[].w > 0
    assert surf[].h > 0
    SDL_DestroySurface(surf)

  let unlimited = bake(f, "Hello wrapped", quality = Blended, width = -1)
  assert unlimited != nil
  assert unlimited[].w > 0
  assert unlimited[].h > 0
  SDL_DestroySurface(unlimited)

  # sdf flag passes through to the font
  let sdfFont = openFont([regular], 24, sdf = true)
  assert sdfFont != Font(0)
  assert handle(sdfFont) != nil

  # fallback list with two files
  let multi = openFont([regular, boldItalic], 20)
  assert multi != Font(0)
  assert multi != f
  assert handle(multi) != nil
  assert multi.size == 20

  # close closes all faces and zeroes the handle
  var h = f
  close(h)
  assert h == Font(0)
  close(h)
  assert h == Font(0)

  var mh = multi
  close(mh)
  assert mh == Font(0)

  var sh = sdfFont
  close(sh)
  assert sh == Font(0)


  # a missing file raises IOError, no files ValueError
  try:
    discard openFont([path("tests/data/missing.ttf")], 24)
    assert false
  except ErrorCode as e:
    assert e == IOError
  try:
    discard openFont([], 24)
    assert false
  except ErrorCode as e:
    assert e == ValueError
  try:
    discard openFont([regular, path("tests/data/missing.ttf")], 24)
    assert false
  except ErrorCode as e:
    assert e == IOError

  echo "ok"

try:
  main()
except ErrorCode as e:
  quit("FAILURE: tfont: " & $e)
