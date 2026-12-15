## KIT's TrueType font service on SDL3_ttf: font handles with fallbacks,
## styles, wrapping, hinting, baking and query/set character tables.

{.feature: "assumeSync".}

from std/strutils import split
from std/parseutils import skipWhitespace, parseInt
import kit/ffi/[sdl_core, ttf]
import kit/[color, os, types]

var fonts: seq[seq[nil ptr TTF_Font]] = @[]

func fontIndex(f: Font): int =
  result = int(uint32(f))

func atoi(s: string): int =
  # C atoi: leading whitespace, optional sign, then leading decimal digits.
  # Anything unparsed yields 0.
  let start = skipWhitespace(s)
  var stop = start
  if stop < s.len and s[stop] in {'+', '-'}:
    inc stop
  while stop < s.len and s[stop] in {'0'..'9'}:
    inc stop
  if stop > start:
    var value = 0
    if parseInt(s.toOpenArray(start, stop - 1), value) > 0:
      result = value
    else:
      result = 0
  else:
    result = 0

proc handle*(f: Font): ptr TTF_Font =
  result = cast[ptr TTF_Font](fonts[fontIndex(f)][0])

proc open*(ptsize: float32; files: string): Font =
  if TTF_WasInit() == 0:
    if not TTF_Init():
      os.die("cannot init ttf library")
  var handles: seq[nil ptr TTF_Font] = @[]
  for file in files.split({',', ';', '|', '\t', '\n'}):
    var fname = file
    let font = TTF_OpenFont(toCString(fname), ptsize)
    if font == nil:
      os.die("cannot load truetype file")
    handles.add font
    if handles.len > 1:
      if not TTF_AddFallbackFont(handles[0], font):
        os.die("")
  let mainFont = handles[0]
  discard TTF_SetFontDirection(mainFont, TTF_DIRECTION_LTR)
  TTF_SetFontKerning(mainFont, true)
  let sdfArg = os.arg("--sdf")
  let sdf = atoi(sdfArg) != 0
  discard TTF_SetFontSDF(mainFont, sdf)
  TTF_SetFontHinting(mainFont, TTF_HINTING_NORMAL)
  if fonts.len == 0:
    fonts.add newSeq[nil ptr TTF_Font](0)
  fonts.add handles
  result = Font(uint32(fonts.len - 1))

proc size*(f: Font; size = 0'f32): float32 =
  let font = handle(f)
  if size > 0:
    discard TTF_SetFontSize(font, size)
  result = TTF_GetFontSize(font)

proc setStyle(f: Font; on: int; flag: uint32): bool =
  let font = handle(f)
  if on >= 0 and on <= 1:
    let current = uint32(TTF_GetFontStyle(font))
    let next =
      if on == 1: current or flag
      else: current and not flag
    TTF_SetFontStyle(font, TTF_FontStyleFlags(next))
  result = (uint32(TTF_GetFontStyle(font)) and flag) != 0

proc bold*(f: Font; on = -1): bool =
  result = setStyle(f, on, TTF_STYLE_BOLD)

proc italic*(f: Font; on = -1): bool =
  result = setStyle(f, on, TTF_STYLE_ITALIC)

proc strike*(f: Font; on = -1): bool =
  result = setStyle(f, on, TTF_STYLE_STRIKETHROUGH)

proc underline*(f: Font; on = -1): bool =
  result = setStyle(f, on, TTF_STYLE_UNDERLINE)

proc outline*(f: Font; outline = -1): int =
  let font = handle(f)
  if outline >= 0:
    discard TTF_SetFontOutline(font, cint(outline))
  result = int(TTF_GetFontOutline(font))

proc spacing*(f: Font; spacing = 0.5'f32): int =
  # GAP: spacing always returns 0 and ignores integral values, because the
  # installed SDL3_ttf 3.2.2 has no TTF_SetFontCharSpacing /
  # TTF_GetFontCharSpacing (KIT targets SDL_ttf 3.3).
  discard f
  discard spacing
  result = 0

proc align*(f: Font; mode = ""): char =
  let font = handle(f)
  if mode.len > 0:
    if mode[0] == 'l':
      TTF_SetFontWrapAlignment(font, TTF_HORIZONTAL_ALIGN_LEFT)
    elif mode[0] == 'c':
      TTF_SetFontWrapAlignment(font, TTF_HORIZONTAL_ALIGN_CENTER)
    elif mode[0] == 'r':
      TTF_SetFontWrapAlignment(font, TTF_HORIZONTAL_ALIGN_RIGHT)
  let current = TTF_GetFontWrapAlignment(font)
  if current == TTF_HORIZONTAL_ALIGN_LEFT:
    result = 'l'
  elif current == TTF_HORIZONTAL_ALIGN_CENTER:
    result = 'c'
  else:
    result = 'r'

proc direction*(f: Font; mode = ""): char =
  let font = handle(f)
  if mode.len > 0:
    if mode[0] == 'l':
      discard TTF_SetFontDirection(font, TTF_DIRECTION_LTR)
    elif mode[0] == 'r':
      discard TTF_SetFontDirection(font, TTF_DIRECTION_RTL)
    elif mode[0] == 't':
      discard TTF_SetFontDirection(font, TTF_DIRECTION_TTB)
    elif mode[0] == 'b':
      discard TTF_SetFontDirection(font, TTF_DIRECTION_BTT)
  let current = TTF_GetFontDirection(font)
  if current == TTF_DIRECTION_LTR:
    result = 'l'
  elif current == TTF_DIRECTION_RTL:
    result = 'r'
  elif current == TTF_DIRECTION_TTB:
    result = 't'
  elif current == TTF_DIRECTION_BTT:
    result = 'b'
  else:
    result = '\0'

proc hinting*(f: Font; mode = ""): char =
  let font = handle(f)
  if mode.len > 0:
    if mode[0] == '0':
      TTF_SetFontHinting(font, TTF_HINTING_NONE)
    elif mode[0] == 'l':
      TTF_SetFontHinting(font, TTF_HINTING_LIGHT)
    elif mode[0] == 'm':
      TTF_SetFontHinting(font, TTF_HINTING_MONO)
    elif mode[0] == 'n':
      TTF_SetFontHinting(font, TTF_HINTING_NORMAL)
    elif mode[0] == 's':
      TTF_SetFontHinting(font, TTF_HINTING_LIGHT_SUBPIXEL)
  let current = TTF_GetFontHinting(font)
  if current == TTF_HINTING_NONE:
    result = '0'
  elif current == TTF_HINTING_LIGHT:
    result = 'l'
  elif current == TTF_HINTING_MONO:
    result = 'm'
  elif current == TTF_HINTING_NORMAL:
    result = 'n'
  elif current == TTF_HINTING_LIGHT_SUBPIXEL:
    result = 's'
  else:
    # KIT indexes its mode table at TTF_HINTING_INVALID (-1), which is C UB.
    result = '\0'

proc bake*(f: Font; quality03: int; fg, bg: uint32; width: int;
    s: string): nil ptr SDL_Surface =
  let font = handle(f)
  let black = SDL_Color(r: color.r(fg), g: color.g(fg), b: color.b(fg),
    a: color.a(fg))
  let white = SDL_Color(r: color.r(bg), g: color.g(bg), b: color.b(bg),
    a: color.a(bg))
  let wrap = if width < 0: high(cint) else: cint(width)
  var message = s
  let text = toCString(message)
  result = nil
  if quality03 == 0:
    result = TTF_RenderText_Solid_Wrapped(font, text, csize_t(0), black, wrap)
  elif quality03 == 1:
    result = TTF_RenderText_Shaded_Wrapped(font, text, csize_t(0), black,
      white, wrap)
  elif quality03 == 2:
    result = TTF_RenderText_Blended_Wrapped(font, text, csize_t(0), black, wrap)
  elif quality03 == 3:
    result = TTF_RenderText_LCD_Wrapped(font, text, csize_t(0), black, white,
      wrap)

proc close*(f: var Font) =
  let idx = fontIndex(f)
  if idx >= 0 and idx < fonts.len:
    for i in 0 ..< fonts[idx].len:
      if fonts[idx][i] != nil:
        TTF_CloseFont(fonts[idx][i])
    fonts[idx] = newSeq[nil ptr TTF_Font](0)
  f = Font(0)
