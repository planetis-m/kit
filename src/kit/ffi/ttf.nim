## Raw SDL3_ttf bindings used by the `font` service and the font demo.

{.passL: "-lSDL3_ttf".}

import kit/ffi/sdl_core

const TtfHeader = "<SDL3_ttf/SDL_ttf.h>"
const SdlHeader = "<SDL3/SDL.h>"

type
  TTF_Font* {.importc: "TTF_Font", header: TtfHeader, incompleteStruct.} = object
  TTF_Text* {.importc: "TTF_Text", header: TtfHeader, incompleteStruct.} = object
  TTF_TextEngine* {.importc: "TTF_TextEngine", header: TtfHeader,
      incompleteStruct.} = object

  TTF_FontStyleFlags* {.importc: "TTF_FontStyleFlags", header: TtfHeader.} = uint32
  TTF_HintingFlags* {.importc: "TTF_HintingFlags", header: TtfHeader.} = cint
  TTF_HorizontalAlignment* {.importc: "TTF_HorizontalAlignment",
      header: TtfHeader.} = cint
  TTF_Direction* {.importc: "TTF_Direction", header: TtfHeader.} = cint

const
  TTF_STYLE_NORMAL* = 0x00'u32
  TTF_STYLE_BOLD* = 0x01'u32
  TTF_STYLE_ITALIC* = 0x02'u32
  TTF_STYLE_UNDERLINE* = 0x04'u32
  TTF_STYLE_STRIKETHROUGH* = 0x08'u32

  TTF_HINTING_INVALID* = -1'i32
  TTF_HINTING_NORMAL* = 0'i32
  TTF_HINTING_LIGHT* = 1'i32
  TTF_HINTING_MONO* = 2'i32
  TTF_HINTING_NONE* = 3'i32
  TTF_HINTING_LIGHT_SUBPIXEL* = 4'i32

  TTF_HORIZONTAL_ALIGN_INVALID* = -1'i32
  TTF_HORIZONTAL_ALIGN_LEFT* = 0'i32
  TTF_HORIZONTAL_ALIGN_CENTER* = 1'i32
  TTF_HORIZONTAL_ALIGN_RIGHT* = 2'i32

  TTF_DIRECTION_INVALID* = 0'i32
  TTF_DIRECTION_LTR* = 4'i32
  TTF_DIRECTION_RTL* = 5'i32
  TTF_DIRECTION_TTB* = 6'i32
  TTF_DIRECTION_BTT* = 7'i32

proc TTF_Version*(): cint {.importc, header: TtfHeader, cdecl.}
proc TTF_Init*(): bool {.importc, header: TtfHeader, cdecl.}
proc TTF_WasInit*(): cint {.importc, header: TtfHeader, cdecl.}
proc TTF_Quit*() {.importc, header: TtfHeader, cdecl.}

proc TTF_OpenFont*(file: cstring; ptsize: float32): nil ptr TTF_Font
  {.importc, header: TtfHeader, cdecl.}
proc TTF_CloseFont*(font: nil ptr TTF_Font) {.importc, header: TtfHeader, cdecl.}
proc TTF_AddFallbackFont*(font: nil ptr TTF_Font; fallback: nil ptr TTF_Font): bool
  {.importc, header: TtfHeader, cdecl.}

proc TTF_SetFontSize*(font: nil ptr TTF_Font; ptsize: float32): bool
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetFontSize*(font: nil ptr TTF_Font): float32
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetFontHeight*(font: nil ptr TTF_Font): cint
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetFontAscent*(font: nil ptr TTF_Font): cint
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetGlyphMetrics*(font: nil ptr TTF_Font; ch: uint32;
    minx, maxx, miny, maxy, advance: ptr cint): bool
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetStringSize*(font: nil ptr TTF_Font; text: cstring; length: csize_t;
    w, h: ptr cint): bool
  {.importc, header: TtfHeader, cdecl.}

proc TTF_SetFontStyle*(font: nil ptr TTF_Font; style: TTF_FontStyleFlags)
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetFontStyle*(font: nil ptr TTF_Font): TTF_FontStyleFlags
  {.importc, header: TtfHeader, cdecl.}

proc TTF_SetFontOutline*(font: nil ptr TTF_Font; outline: cint): bool
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetFontOutline*(font: nil ptr TTF_Font): cint
  {.importc, header: TtfHeader, cdecl.}

proc TTF_SetFontHinting*(font: nil ptr TTF_Font; hinting: TTF_HintingFlags)
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetFontHinting*(font: nil ptr TTF_Font): TTF_HintingFlags
  {.importc, header: TtfHeader, cdecl.}

proc TTF_SetFontSDF*(font: nil ptr TTF_Font; enabled: bool): bool
  {.importc, header: TtfHeader, cdecl.}
proc TTF_SetFontKerning*(font: nil ptr TTF_Font; enabled: bool)
  {.importc, header: TtfHeader, cdecl.}

proc TTF_SetFontDirection*(font: nil ptr TTF_Font; direction: TTF_Direction): bool
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetFontDirection*(font: nil ptr TTF_Font): TTF_Direction
  {.importc, header: TtfHeader, cdecl.}

proc TTF_SetFontWrapAlignment*(font: nil ptr TTF_Font;
    align: TTF_HorizontalAlignment) {.importc, header: TtfHeader, cdecl.}
proc TTF_GetFontWrapAlignment*(font: nil ptr TTF_Font): TTF_HorizontalAlignment
  {.importc, header: TtfHeader, cdecl.}

proc TTF_SetFontCharSpacing*(font: nil ptr TTF_Font; spacing: cint): bool
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetFontCharSpacing*(font: nil ptr TTF_Font): cint
  {.importc, header: TtfHeader, cdecl.}

proc TTF_RenderText_Solid_Wrapped*(font: nil ptr TTF_Font; text: cstring;
    length: csize_t; fg: SDL_Color; wrapLength: cint): nil ptr SDL_Surface
  {.importc, header: TtfHeader, cdecl.}
proc TTF_RenderText_Shaded_Wrapped*(font: nil ptr TTF_Font; text: cstring;
    length: csize_t; fg, bg: SDL_Color; wrapWidth: cint): nil ptr SDL_Surface
  {.importc, header: TtfHeader, cdecl.}
proc TTF_RenderText_Blended_Wrapped*(font: nil ptr TTF_Font; text: cstring;
    length: csize_t; fg: SDL_Color; wrapWidth: cint): nil ptr SDL_Surface
  {.importc, header: TtfHeader, cdecl.}
proc TTF_RenderText_LCD_Wrapped*(font: nil ptr TTF_Font; text: cstring;
    length: csize_t; fg, bg: SDL_Color; wrapWidth: cint): nil ptr SDL_Surface
  {.importc, header: TtfHeader, cdecl.}

proc TTF_CreateRendererTextEngine*(renderer: nil ptr SDL_Renderer):
    nil ptr TTF_TextEngine {.importc, header: TtfHeader, cdecl.}
proc TTF_DestroyRendererTextEngine*(engine: nil ptr TTF_TextEngine)
  {.importc, header: TtfHeader, cdecl.}
proc TTF_CreateText*(engine: nil ptr TTF_TextEngine; font: nil ptr TTF_Font;
    text: cstring; length: csize_t): nil ptr TTF_Text
  {.importc, header: TtfHeader, cdecl.}
proc TTF_DestroyText*(text: nil ptr TTF_Text) {.importc, header: TtfHeader, cdecl.}
proc TTF_DrawRendererText*(text: nil ptr TTF_Text; x, y: float32): bool
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetTextSize*(text: nil ptr TTF_Text; w, h: ptr cint): bool
  {.importc, header: TtfHeader, cdecl.}
proc TTF_SetTextPosition*(text: nil ptr TTF_Text; x, y: cint): bool
  {.importc, header: TtfHeader, cdecl.}
proc TTF_GetTextPosition*(text: nil ptr TTF_Text; x, y: ptr cint): bool
  {.importc, header: TtfHeader, cdecl.}
proc TTF_SetTextColor*(text: nil ptr TTF_Text; r, g, b, a: uint8): bool
  {.importc, header: TtfHeader, cdecl.}
