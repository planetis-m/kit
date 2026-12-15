## KIT's Dear ImGui service: context setup, KIT theme and fonts, frame
## begin/finish, event filtering and shutdown (`kit.c` 369-472,
## `kits/kit.ui/kit.theme.h`, `kits/kit.ui/kit.fonts.h`).

{.feature: "assumeSync".}

import std/[monotimes, paths, syncio, times]
import kit/ffi/[cimgui, sdl_core, sdl_video]
import kit/[dialog, render, window]
import kit/private/sdllog

type
  Shape {.pure.} = enum
    Sharp = 0
    Rounded = 1
    Pill = 2
    Diamond = 3

const ThemeLetters = "CRYOLAMP"  ## theme colour i is also named by letter i

var ui2Fonts = default(array[4, nil ptr ImFont])
var fontBuffers: seq[string] = @[]
var iconRunes: array[3, ImWchar] = [0xe003, 0xf8ff, 0]

var themeHue, themeAlt, themeNav: cint = 0
var themeShape: Shape = Rounded
var themeLight, themeBorders, themeCompact: bool = false
var themeOnce = false

let startMono = getMonoTime()

proc notifyElapsedMs(): float64 {.cdecl.} =
  result = float64(inNanoseconds(getMonoTime() - startMono)) / 1e9 * 1000

proc notifyOsDie(msg: SDL_ConstCString) {.cdecl.} =
  fatalDialog($cast[cstring](msg))

func vec4(r, g, b, a: float32): ImVec4 =
  result = ImVec4(x: r, y: g, z: b, w: a)

func div255(r, g, b: int): ImVec4 =
  result = ImVec4(x: float32(float64(r) / 255),
    y: float32(float64(g) / 255),
    z: float32(float64(b) / 255), w: 1)

func luma(v, a: int): ImVec4 =
  result = ImVec4(x: float32(float64(v) / 100),
    y: float32(float64(v) / 100),
    z: float32(float64(v) / 100),
    w: float32(float64(a) / 100))

func addInc(base: float64; inc: float32): float32 =
  result = float32(base + float64(inc))

func tint(c: ImVec4; a: float32): ImVec4 =
  result = ImVec4(x: c.x, y: c.y, z: c.z, w: a)

proc themeKitDim(hi: ImVec4): ImVec4 =
  var h, s, v: float32 = 0
  igColorConvertRGBtoHSV(hi.x, hi.y, hi.z, addr h, addr s, addr v)
  # KIT's ternary uses v * 0.65 in both branches.
  let dimV = float32(float64(v) * 0.65)
  let dim = ImColor_HSV(h, s, dimV, hi.w).Value
  if hi.z > hi.x and hi.z > hi.y:
    result = ImVec4(x: dim.x, y: dim.y, z: hi.z, w: dim.w)
  else:
    result = dim

func pick07(v: cint; colors: array[8, ImVec4]; dflt: ImVec4): ImVec4 =
  result = dflt
  if v >= 0 and v <= 7:
    result = colors[int(v)]
  else:
    for i in 0 ..< ThemeLetters.len:
      if v == cint(ord(ThemeLetters[i])):
        result = colors[i]

proc themeKit(hue07, alt07, nav07: cint; light, borders, compact: bool;
    shape: Shape; showDemo: bool): bool =
  if not themeOnce:
    themeOnce = true
    themeHue = hue07
    themeAlt = alt07
    themeNav = nav07
    themeShape = shape
    themeLight = light
    themeBorders = borders
    themeCompact = compact

  if showDemo:
    if igBegin("THEME", nil, 0):
      var changed = false
      if igSliderInt("Hue", addr themeHue, 0, 7, "%d", 0):
        changed = true
      if igSliderInt("Alt", addr themeAlt, 0, 7, "%d", 0):
        changed = true
      if igSliderInt("Nav", addr themeNav, 0, 7, "%d", 0):
        changed = true
      var shapeValue = cint(ord(themeShape))
      if igSliderInt("Shape", addr shapeValue, 0, 3, "%d", 0):
        themeShape = Shape(int(shapeValue))
        changed = true
      if igCheckbox("Light", addr themeLight):
        changed = true
      if igCheckbox("Compact", addr themeCompact):
        changed = true
      if igCheckbox("Borders", addr themeBorders):
        changed = true
      if changed:
        let hue = cint(ord(ThemeLetters[int(themeHue)]))
        let alt = cint(ord(ThemeLetters[int(themeAlt)]))
        let nav = cint(ord(ThemeLetters[int(themeNav)]))
        discard themeKit(hue, alt, nav, themeLight, themeBorders, themeCompact,
          themeShape, false)
    igEnd()
    return false

  let rounded = shape == Pill

  let s8: float32 = if compact: 4 else: 8
  let s4: float32 = if compact: 1 else: 4
  let s2: float32 = if compact: 0.5 else: 1

  let style = igGetStyle()
  let io = igGetIO_Nil()

  style.Alpha = 1
  style.DisabledAlpha = 0.3

  style.WindowPadding = ImVec2(x: 4, y: s8)
  style.FramePadding = ImVec2(x: 4, y: s4)
  style.ItemSpacing = ImVec2(x: s8, y: s2 + s2)
  style.ItemInnerSpacing = ImVec2(x: 4, y: 4)
  style.IndentSpacing = 16
  style.ScrollbarSize = if compact: 12 else: 18
  style.GrabMinSize = if compact: 16 else: 20

  let borderSize: float32 = if borders: 1 else: 0
  style.WindowBorderSize = borderSize
  style.ChildBorderSize = borderSize
  style.PopupBorderSize = borderSize
  style.FrameBorderSize = borderSize

  style.WindowRounding = 4
  style.ChildRounding = 6
  style.FrameRounding =
    case shape
    of Sharp: 0
    of Rounded: 4
    of Pill, Diamond: 12
  style.PopupRounding = 4
  style.ScrollbarRounding = if rounded: 12 else: 4
  style.GrabRounding = style.FrameRounding

  style.TabBorderSize = 0
  style.TabBarBorderSize = 2
  style.TabBarOverlineSize = 2
  style.TabCloseButtonMinWidthSelected = -1
  style.TabCloseButtonMinWidthUnselected = -1
  style.TabRounding = if rounded: 1 else: 0

  style.CellPadding = ImVec2(x: 8, y: 3)

  style.WindowTitleAlign = ImVec2(x: 0.5, y: 0.5)
  style.WindowMenuButtonPosition = ImGuiDir_Right

  style.ColorButtonPosition = ImGuiDir_Right
  style.ButtonTextAlign = ImVec2(x: 0.5, y: 0.5)
  style.SelectableTextAlign = ImVec2(x: 0.5, y: 0.5)
  style.SeparatorTextAlign.x = 1
  style.SeparatorTextBorderSize =
    if compact: 2 else: 3
  style.SeparatorTextPadding = ImVec2(x: 0, y: 0)

  style.WindowMinSize = ImVec2(x: 32, y: 16)
  style.ColumnsMinSpacing = 6

  style.CircleTessellationMaxError =
    if shape == Diamond: 4 else: 0.30

  let cyan = div255(0, 192, 255)
  let red = div255(240, 0, 16)
  let yellow = div255(240, 210, 0)
  let orange = div255(255, 144, 0)
  let lime = div255(192, 255, 0)
  let aqua = div255(0, 255, 192)
  let magenta = div255(255, 0, 88)
  let purple = div255(192, 0, 255)
  let colors = [cyan, red, yellow, orange, lime, aqua, magenta, purple]

  var alt = pick07(alt07, colors, cyan)
  if light:
    alt = themeKitDim(alt)

  let hi = cyan
  var lo = themeKitDim(pick07(hue07, colors, cyan))

  var nav = pick07(nav07, colors, orange)
  if light:
    nav = themeKitDim(nav)

  let inc: float32 = if light: 0.15 else: 0
  let link = vec4(0.26, 0.59, 0.98, 1)
  let grey0 = vec4(addInc(0.03, inc), addInc(0.03, inc),
    addInc(0.05, inc), 1)
  let grey1 = vec4(addInc(0.07, inc), addInc(0.08, inc),
    addInc(0.10, inc), 1)
  let grey2 = vec4(addInc(0.10, inc), addInc(0.11, inc),
    addInc(0.13, inc), 1)
  let grey3 = vec4(addInc(0.15, inc), addInc(0.16, inc),
    addInc(0.19, inc), 1)
  let grey4 = vec4(addInc(0.20, inc), addInc(0.21, inc),
    addInc(0.24, inc), 1)
  let grey5 = vec4(addInc(0.24, inc), addInc(0.25, inc),
    addInc(0.28, inc), 1)

  style.Colors[ImGuiCol_Text] = luma(100, 100)
  style.Colors[ImGuiCol_TextDisabled] = luma(39, 100)
  style.Colors[ImGuiCol_WindowBg] = grey1
  style.Colors[ImGuiCol_ChildBg] = vec4(addInc(0.09, inc),
    addInc(0.10, inc), addInc(0.12, inc), 1)
  style.Colors[ImGuiCol_PopupBg] = grey1
  style.Colors[ImGuiCol_Border] = grey4
  style.Colors[ImGuiCol_BorderShadow] = grey1
  style.Colors[ImGuiCol_FrameBg] = vec4(addInc(0.11, inc),
    addInc(0.13, inc), addInc(0.15, inc), 1)
  style.Colors[ImGuiCol_FrameBgHovered] = grey4
  style.Colors[ImGuiCol_FrameBgActive] = grey4
  style.Colors[ImGuiCol_TitleBg] =
    if (io.ConfigFlags and ImGuiConfigFlags_DockingEnable) != 0: grey0
    else: grey3
  style.Colors[ImGuiCol_TitleBgActive] =
    if (io.ConfigFlags and ImGuiConfigFlags_DockingEnable) != 0: grey2
    else: lo
  style.Colors[ImGuiCol_TitleBgCollapsed] = grey1
  style.Colors[ImGuiCol_MenuBarBg] = grey2
  style.Colors[ImGuiCol_ScrollbarBg] = grey0
  style.Colors[ImGuiCol_ScrollbarGrab] = grey3
  style.Colors[ImGuiCol_ScrollbarGrabHovered] = lo
  style.Colors[ImGuiCol_ScrollbarGrabActive] = hi
  style.Colors[ImGuiCol_CheckMark] = alt
  style.Colors[ImGuiCol_SliderGrab] = lo
  style.Colors[ImGuiCol_SliderGrabActive] = hi
  style.Colors[ImGuiCol_Button] = grey4
  style.Colors[ImGuiCol_ButtonHovered] = lo
  style.Colors[ImGuiCol_ButtonActive] = grey5
  style.Colors[ImGuiCol_Header] = grey3
  style.Colors[ImGuiCol_HeaderHovered] = lo
  style.Colors[ImGuiCol_HeaderActive] = tint(hi, 0.75)
  style.Colors[ImGuiCol_Separator] = vec4(addInc(0.13, inc),
    addInc(0.15, inc), addInc(0.19, inc), 1)
  style.Colors[ImGuiCol_SeparatorHovered] = lo
  style.Colors[ImGuiCol_SeparatorActive] = hi
  style.Colors[ImGuiCol_ResizeGrip] = luma(15, 100)
  style.Colors[ImGuiCol_ResizeGripHovered] = lo
  style.Colors[ImGuiCol_ResizeGripActive] = hi
  style.Colors[ImGuiCol_InputTextCursor] = luma(100, 100)
  style.Colors[ImGuiCol_TabHovered] = grey3
  style.Colors[ImGuiCol_Tab] = grey1
  style.Colors[ImGuiCol_TabSelected] = grey3
  style.Colors[ImGuiCol_TabSelectedOverline] = hi
  style.Colors[ImGuiCol_TabDimmed] = grey1
  style.Colors[ImGuiCol_TabDimmedSelected] = grey1
  style.Colors[ImGuiCol_TabDimmedSelectedOverline] = lo
  style.Colors[ImGuiCol_DockingPreview] = grey1
  style.Colors[ImGuiCol_DockingEmptyBg] = luma(20, 100)
  style.Colors[ImGuiCol_PlotLines] = grey5
  style.Colors[ImGuiCol_PlotLinesHovered] = lo
  style.Colors[ImGuiCol_PlotHistogram] = grey5
  style.Colors[ImGuiCol_PlotHistogramHovered] = lo
  style.Colors[ImGuiCol_TableHeaderBg] = grey0
  style.Colors[ImGuiCol_TableBorderStrong] = grey0
  style.Colors[ImGuiCol_TableBorderLight] = grey0
  style.Colors[ImGuiCol_TableRowBg] = grey3
  style.Colors[ImGuiCol_TableRowBgAlt] = grey2
  style.Colors[ImGuiCol_TextLink] = link
  style.Colors[ImGuiCol_TextSelectedBg] = luma(39, 100)
  style.Colors[ImGuiCol_TreeLines] = luma(39, 100)
  style.Colors[ImGuiCol_DragDropTarget] = nav
  style.Colors[ImGuiCol_NavCursor] = nav
  style.Colors[ImGuiCol_NavWindowingHighlight] = lo
  style.Colors[ImGuiCol_NavWindowingDimBg] = luma(0, 63)
  style.Colors[ImGuiCol_ModalWindowDimBg] = luma(0, 63)

  if light:
    for i in 0 ..< 62:
      var h, s, v: float32 = 0
      igColorConvertRGBtoHSV(style.Colors[i].x, style.Colors[i].y,
        style.Colors[i].z, addr h, addr s, addr v)
      if s < 0.5:
        v = 1 - v
        s = s * 0.15
      var r, g, b: float32 = 0
      igColorConvertHSVtoRGB(h, s, v, addr r, addr g, addr b)
      let oldW = style.Colors[i].w
      style.Colors[i] = ImVec4(x: r, y: g, z: b, w: oldW)

  result = true

proc loadFont(slot: int; pt, brightness: float32; resource: Path;
    runes: nil pointer): bool {.requires: 0 <= slot and slot < 4.} =
  let cfg = ImFontConfig_ImFontConfig()
  result = false
  if pt != 0 and brightness != 0 and resource != path(""):
    cfg.FontDataOwnedByAtlas = false
    cfg.RasterizerMultiply = brightness
    var data = ""
    try:
      data = readFile($resource)
    except ErrorCode as e:
      discard e
      data = ""
    if data.len > 0:
      fontBuffers.add data
      let last = fontBuffers.len - 1
      let p = cast[nil pointer](readRawDataStable(fontBuffers[last]))
      let io = igGetIO_Nil()
      let f = ImFontAtlas_AddFontFromMemoryTTF(io.Fonts, p, cint(data.len),
        pt, cfg, cast[nil ptr ImWchar](runes))
      ui2Fonts[slot] = f
      if f != nil:
        result = true
  else:
    let io = igGetIO_Nil()
    let f = ImFontAtlas_AddFontDefault(io.Fonts, cfg)
    ui2Fonts[slot] = f
    if f != nil:
      result = true
  ImFontConfig_destroy(cfg)

proc loadFonts(): int =
  var loaded = loadFont(0, 14, 1,
    path("demos/res/mplus-1p-medium.ttf"), nil)
  when not defined(macosx):
    if not loaded:
      let fallback =
        when defined(windows): path("C:/Windows/Fonts/Arial.ttf")
        else: path("/usr/share/fonts/liberation/LiberationSans-Regular.ttf")
      loaded = loadFont(0, 15, 1, fallback, nil)
  if not loaded:
    discard loadFont(0, 0, 0, path(""), nil)

  const IconSize: float32 = 23.5
  var iconData = ""
  try:
    iconData = readFile($path("demos/res/MaterialSymbolsRounded_28pt-Regular.ttf"))
  except ErrorCode as e:
    discard e
    iconData = ""
  if iconData.len > 0:
    fontBuffers.add iconData
    let cfg = ImFontConfig_ImFontConfig()
    cfg.FontDataOwnedByAtlas = false
    cfg.OversampleH = 1
    cfg.OversampleV = 1
    cfg.PixelSnapH = true
    cfg.GlyphOffset.y = 5
    cfg.MergeMode = true
    let last = fontBuffers.len - 1
    let p = cast[nil pointer](readRawDataStable(fontBuffers[last]))
    let io = igGetIO_Nil()
    discard ImFontAtlas_AddFontFromMemoryTTF(io.Fonts, p, cint(iconData.len),
      IconSize, cfg, cast[nil ptr ImWchar](addr iconRunes[0]))
    ImFontConfig_destroy(cfg)

  if not loadFont(1, 16, 1.5, path("demos/res/B612BoldItalic.ttf"), nil):
    ui2Fonts[1] = ui2Fonts[0]

  result = 0
  for i in 0 ..< 4:
    if ui2Fonts[i] != nil:
      inc result

proc openImGui*() {.raises.} =
  ## Creates the Dear ImGui context over kit's window and renderer. Raises
  ## `Failure` when SDL can't start video and gamepads.
  let initFlags = SDL_INIT_VIDEO or SDL_INIT_GAMEPAD
  if SDL_WasInit(initFlags) == 0:
    if not SDL_Init(initFlags):
      sdlFail(Failure, "openImGui: " & $SDL_GetError())

  KitNotify_SetElapsedMs(notifyElapsedMs)
  KitNotify_SetOsDie(notifyOsDie)

  let mainScale = SDL_GetDisplayContentScale(SDL_GetPrimaryDisplay())

  discard igCreateContext(nil)
  let io = igGetIO_Nil()
  io.ConfigFlags = io.ConfigFlags or ImGuiConfigFlags_NavEnableKeyboard or
    ImGuiConfigFlags_NavEnableGamepad

  igStyleColorsDark(nil)

  let style = igGetStyle()
  ImGuiStyle_ScaleAllSizes(style, mainScale)
  style.FontScaleDpi = mainScale

  discard ImGui_ImplSDL3_InitForSDLRenderer(windowHandle(), renderHandle())
  discard ImGui_ImplSDLRenderer3_Init(renderHandle())

  when defined(emscripten):
    io.IniFilename = nil

  io.ConfigFlags = io.ConfigFlags or ImGuiConfigFlags_DockingEnable

  discard themeKit(6, 4, 0, false, false, true, Rounded, false)
  discard loadFonts()

proc imguiFont*(slot: int): nil ptr ImFont =
  if slot >= 0 and slot < 4:
    result = ui2Fonts[slot]
  else:
    result = nil

proc closeImGui*() =
  ImGui_ImplSDLRenderer3_Shutdown()
  ImGui_ImplSDL3_Shutdown()
  igDestroyContext(nil)

proc beginImGui*() =
  ImGui_ImplSDLRenderer3_NewFrame()
  ImGui_ImplSDL3_NewFrame()
  igNewFrame()
  igNotifyUpdate()

proc finishImGui*() =
  igRender()
  let io = igGetIO_Nil()
  discard SDL_SetRenderScale(renderHandle(),
    io.DisplayFramebufferScale.x, io.DisplayFramebufferScale.y)
  ImGui_ImplSDLRenderer3_RenderDrawData(igGetDrawData(), renderHandle())

proc imguiEvent*(ev: ptr SDL_Event): nil ptr SDL_Event =
  if ImGui_ImplSDL3_ProcessEvent(ev):
    result = nil
  else:
    result = ev
