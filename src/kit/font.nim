## KIT's TrueType font service on SDL3_ttf: font handles with fallbacks,
## styles, wrapping, hinting, baking and query/set character tables.

{.feature: "assumeSync".}

import std/[colors, paths]
import kit/ffi/[sdl_core, ttf]
import kit/types
import kit/private/sdllog

type
  Align* {.pure.} = enum
    Left = 0
    Center = 1
    Right = 2

  Direction* {.pure.} = enum
    Invalid = 0
    Ltr = 4
    Rtl = 5
    Ttb = 6
    Btt = 7

  Hinting* {.pure.} = enum
    Invalid = -1
    Normal = 0
    Light = 1
    Mono = 2
    None = 3
    LightSubpixel = 4

  Quality* {.pure.} = enum
    Solid, Shaded, Blended, Lcd

var fonts: seq[seq[nil ptr TTF_Font]] = @[]

func fontIndex(f: Font): int =
  result = int(uint32(f))

proc handle*(f: Font): ptr TTF_Font =
  result = cast[ptr TTF_Font](fonts[fontIndex(f)][0])

proc openFont*(files: openArray[Path]; size: float32;
    sdf = false): Font {.raises.} =
  ## Opens the first file as the font and the rest as its fallbacks, in
  ## order. Raises `ValueError` when `files` is empty, `IOError` when a file
  ## can't be opened and `Failure` when SDL_ttf can't start or add a
  ## fallback.
  if files.len == 0:
    sdlFail(ValueError, "openFont: no font files")
  if TTF_WasInit() == 0:
    if not TTF_Init():
      sdlFail(Failure, "openFont: " & $SDL_GetError())
  var handles: seq[nil ptr TTF_Font] = @[]
  for name in files:
    var file = $name
    let font = TTF_OpenFont(toCString(file), size)
    if font == nil or (handles.len > 0 and
        not TTF_AddFallbackFont(handles[0], font)):
      let code = if font == nil: IOError else: Failure
      let msg = "openFont: " & file & ": " & $SDL_GetError()
      if font != nil:
        TTF_CloseFont(font)
      for h in handles:
        TTF_CloseFont(h)
      sdlFail(code, msg)
    handles.add font
  let mainFont = handles[0]
  discard TTF_SetFontDirection(mainFont, TTF_DIRECTION_LTR)
  TTF_SetFontKerning(mainFont, true)
  discard TTF_SetFontSDF(mainFont, sdf)
  TTF_SetFontHinting(mainFont, TTF_HINTING_NORMAL)
  if fonts.len == 0:
    fonts.add newSeq[nil ptr TTF_Font](0)
  fonts.add handles
  result = Font(uint32(fonts.len - 1))

proc size*(f: Font): float32 =
  result = TTF_GetFontSize(handle(f))

proc `size=`*(f: Font; size: float32) =
  let font = handle(f)
  if size > 0:
    discard TTF_SetFontSize(font, size)

proc styleOn(f: Font; flag: uint32): bool =
  result = (uint32(TTF_GetFontStyle(handle(f))) and flag) != 0

proc setStyle(f: Font; on: bool; flag: uint32) =
  let font = handle(f)
  let current = uint32(TTF_GetFontStyle(font))
  let next =
    if on: current or flag
    else: current and not flag
  TTF_SetFontStyle(font, TTF_FontStyleFlags(next))

proc bold*(f: Font): bool =
  result = styleOn(f, TTF_STYLE_BOLD)

proc `bold=`*(f: Font; on: bool) =
  setStyle(f, on, TTF_STYLE_BOLD)

proc italic*(f: Font): bool =
  result = styleOn(f, TTF_STYLE_ITALIC)

proc `italic=`*(f: Font; on: bool) =
  setStyle(f, on, TTF_STYLE_ITALIC)

proc strike*(f: Font): bool =
  result = styleOn(f, TTF_STYLE_STRIKETHROUGH)

proc `strike=`*(f: Font; on: bool) =
  setStyle(f, on, TTF_STYLE_STRIKETHROUGH)

proc underline*(f: Font): bool =
  result = styleOn(f, TTF_STYLE_UNDERLINE)

proc `underline=`*(f: Font; on: bool) =
  setStyle(f, on, TTF_STYLE_UNDERLINE)

proc outline*(f: Font): int =
  result = int(TTF_GetFontOutline(handle(f)))

proc `outline=`*(f: Font; outline: int) =
  let font = handle(f)
  if outline >= 0:
    discard TTF_SetFontOutline(font, cint(outline))

proc spacing*(f: Font): int =
  # GAP: spacing always returns 0 and ignores integral values, because the
  # installed SDL3_ttf 3.2.2 has no TTF_SetFontCharSpacing /
  # TTF_GetFontCharSpacing (KIT targets SDL_ttf 3.3).
  discard f
  result = 0

proc `spacing=`*(f: Font; spacing: float32) =
  # GAP: spacing always returns 0 and ignores integral values, because the
  # installed SDL3_ttf 3.2.2 has no TTF_SetFontCharSpacing /
  # TTF_GetFontCharSpacing (KIT targets SDL_ttf 3.3).
  discard f
  discard spacing

proc align*(f: Font): Align =
  let current = TTF_GetFontWrapAlignment(handle(f))
  if current == TTF_HORIZONTAL_ALIGN_LEFT:
    result = Left
  elif current == TTF_HORIZONTAL_ALIGN_CENTER:
    result = Center
  else:
    result = Right

proc `align=`*(f: Font; a: Align) =
  TTF_SetFontWrapAlignment(handle(f), TTF_HorizontalAlignment(ord(a)))

proc direction*(f: Font): Direction =
  result = Direction(int(TTF_GetFontDirection(handle(f))))

proc `direction=`*(f: Font; a: Direction) =
  if a != Invalid:
    discard TTF_SetFontDirection(handle(f), TTF_Direction(ord(a)))

proc hinting*(f: Font): Hinting =
  result = Hinting(int(TTF_GetFontHinting(handle(f))))

proc `hinting=`*(f: Font; a: Hinting) =
  if a != Invalid:
    TTF_SetFontHinting(handle(f), TTF_HintingFlags(ord(a)))

proc bake*(f: Font; s: string; quality = Quality.Blended;
    fg: Color = colWhite; bg: Color = colBlack;
    width = 0): nil ptr SDL_Surface =
  let font = handle(f)
  let black = SDL_Color(r: r(fg), g: g(fg), b: b(fg), a: a(fg))
  let white = SDL_Color(r: r(bg), g: g(bg), b: b(bg), a: a(bg))
  let wrap = if width < 0: high(cint) else: cint(width)
  var s = s
  let text = toCString(s)
  case quality
  of Solid:
    result = TTF_RenderText_Solid_Wrapped(font, text, csize_t(0), black, wrap)
  of Shaded:
    result = TTF_RenderText_Shaded_Wrapped(font, text, csize_t(0), black,
      white, wrap)
  of Blended:
    result = TTF_RenderText_Blended_Wrapped(font, text, csize_t(0), black, wrap)
  of Lcd:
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
