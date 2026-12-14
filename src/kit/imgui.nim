## KIT's Dear ImGui service: context setup, KIT theme and fonts, frame
## begin/finish, event filtering and shutdown (`kit.c` 369-472,
## `kits/kit.ui/kit.theme.h`, `kits/kit.ui/kit.fonts.h`).

{.feature: "assumeSync".}

import std/syncio
import kit/ffi/[cimgui, sdl_core, sdl_video]
import kit/[app, elapsed, file, os, render, window]

var ui2Fonts = default(array[4, nil ptr ImFont])
var fontBuffers: seq[string] = @[]
var iconRunes: array[3, ImWchar] = [0xe003'u16, 0xf8ff'u16, 0'u16]

var themeHue, themeAlt, themeNav, themeShape: cint = 0
var themeLight, themeBorders, themeCompact: bool = false
var themeOnce = false

proc notifyElapsedMs(): float64 {.cdecl.} =
  result = elapsed.ms()

proc notifyOsDie(msg: SDL_ConstCString) {.cdecl.} =
  let text = if msg == nil: "" else: $cast[cstring](msg)
  os.die(text)

func vec4(r, g, b, a: float32): ImVec4 =
  result = ImVec4(x: r, y: g, z: b, w: a)

func div255(r, g, b: int): ImVec4 =
  result = ImVec4(x: float32(float64(r) / 255.0'f64),
    y: float32(float64(g) / 255.0'f64),
    z: float32(float64(b) / 255.0'f64), w: 1.0'f32)

func luma(v, a: int): ImVec4 =
  result = ImVec4(x: float32(float64(v) / 100.0'f64),
    y: float32(float64(v) / 100.0'f64),
    z: float32(float64(v) / 100.0'f64),
    w: float32(float64(a) / 100.0'f64))

func addInc(base: float64; inc: float32): float32 =
  result = float32(base + float64(inc))

func tint(c: ImVec4; a: float32): ImVec4 =
  result = ImVec4(x: c.x, y: c.y, z: c.z, w: a)

proc themeKitDim(hi: ImVec4; lit01: cint): ImVec4 =
  var h, s, v: float32 = 0.0'f32
  igColorConvertRGBtoHSV(hi.x, hi.y, hi.z, addr h, addr s, addr v)
  # KIT's ternary uses v * 0.65 in both branches.
  let dimV = float32(float64(v) * 0.65'f64)
  let dim = ImColor_HSV(h, s, dimV, hi.w).Value
  if hi.z > hi.x and hi.z > hi.y:
    result = ImVec4(x: dim.x, y: dim.y, z: hi.z, w: dim.w)
  else:
    result = dim

func pick07(v: cint; colors: array[8, ImVec4]; dflt: ImVec4): ImVec4 =
  result = dflt
  if v >= 0'i32 and v <= 7'i32:
    result = colors[int(v)]
  else:
    let letters = "CRYOLAMP"
    var i = 0
    while i < 8:
      if v == cint(ord(letters[i])):
        result = colors[i]
      inc i

proc themeKit(hue07, alt07, nav07, lit01, border01, compact01, shape0123,
    showdemo: cint): cint =
  if not themeOnce:
    themeOnce = true
    themeHue = hue07
    themeAlt = alt07
    themeNav = nav07
    themeShape = shape0123
    themeLight = lit01 != 0
    themeBorders = border01 != 0
    themeCompact = compact01 != 0

  if showdemo != 0:
    if igBegin("THEME", nil, 0):
      var theme: cint = 0
      if igSliderInt("Hue", addr themeHue, 0, 7, "%d", 0):
        theme = theme or 1
      if igSliderInt("Alt", addr themeAlt, 0, 7, "%d", 0):
        theme = theme or 1
      if igSliderInt("Nav", addr themeNav, 0, 7, "%d", 0):
        theme = theme or 1
      if igSliderInt("Shape", addr themeShape, 0, 3, "%d", 0):
        theme = theme or 1
      if igCheckbox("Light", addr themeLight):
        theme = theme or 1
      if igCheckbox("Compact", addr themeCompact):
        theme = theme or 1
      if igCheckbox("Borders", addr themeBorders):
        theme = theme or 1
      if theme != 0:
        let letters = "CRYOLAMP"
        let hue = cint(ord(letters[int(themeHue)]))
        let alt = cint(ord(letters[int(themeAlt)]))
        let nav = cint(ord(letters[int(themeNav)]))
        let light = if themeLight: 1'i32 else: 0'i32
        let borders = if themeBorders: 1'i32 else: 0'i32
        let compact = if themeCompact: 1'i32 else: 0'i32
        discard themeKit(hue, alt, nav, light, borders, compact, themeShape, 0)
    igEnd()
    return 0

  let rounded = shape0123 == 2

  let s8 = if compact01 != 0: 4.0'f32 else: 8.0'f32
  let s4 = if compact01 != 0: 1.0'f32 else: 4.0'f32
  let s2 = if compact01 != 0: 0.5'f32 else: 1.0'f32

  let style = igGetStyle()
  let io = igGetIO_Nil()

  style.Alpha = 1.0'f32
  style.DisabledAlpha = 0.3'f32

  style.WindowPadding = ImVec2(x: 4.0'f32, y: s8)
  style.FramePadding = ImVec2(x: 4.0'f32, y: s4)
  style.ItemSpacing = ImVec2(x: s8, y: s2 + s2)
  style.ItemInnerSpacing = ImVec2(x: 4.0'f32, y: 4.0'f32)
  style.IndentSpacing = 16.0'f32
  style.ScrollbarSize = if compact01 != 0: 12.0'f32 else: 18.0'f32
  style.GrabMinSize = if compact01 != 0: 16.0'f32 else: 20.0'f32

  let borderSize = if border01 != 0: 1.0'f32 else: 0.0'f32
  style.WindowBorderSize = borderSize
  style.ChildBorderSize = borderSize
  style.PopupBorderSize = borderSize
  style.FrameBorderSize = borderSize

  style.WindowRounding = 4.0'f32
  style.ChildRounding = 6.0'f32
  style.FrameRounding =
    if shape0123 == 0: 0.0'f32
    elif shape0123 == 1: 4.0'f32
    else: 12.0'f32
  style.PopupRounding = 4.0'f32
  style.ScrollbarRounding = if rounded: 12.0'f32 else: 4.0'f32
  style.GrabRounding = style.FrameRounding

  style.TabBorderSize = 0.0'f32
  style.TabBarBorderSize = 2.0'f32
  style.TabBarOverlineSize = 2.0'f32
  style.TabCloseButtonMinWidthSelected = -1.0'f32
  style.TabCloseButtonMinWidthUnselected = -1.0'f32
  style.TabRounding = if rounded: 1.0'f32 else: 0.0'f32

  style.CellPadding = ImVec2(x: 8.0'f32, y: 3.0'f32)

  style.WindowTitleAlign = ImVec2(x: 0.5'f32, y: 0.5'f32)
  style.WindowMenuButtonPosition = ImGuiDir_Right

  style.ColorButtonPosition = ImGuiDir_Right
  style.ButtonTextAlign = ImVec2(x: 0.5'f32, y: 0.5'f32)
  style.SelectableTextAlign = ImVec2(x: 0.5'f32, y: 0.5'f32)
  style.SeparatorTextAlign.x = 1.0'f32
  style.SeparatorTextBorderSize =
    if compact01 != 0: 2.0'f32 else: 3.0'f32
  style.SeparatorTextPadding = ImVec2(x: 0.0'f32, y: 0.0'f32)

  style.WindowMinSize = ImVec2(x: 32.0'f32, y: 16.0'f32)
  style.ColumnsMinSpacing = 6.0'f32

  style.CircleTessellationMaxError =
    if shape0123 == 3: 4.0'f32 else: 0.30'f32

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
  if lit01 != 0:
    alt = themeKitDim(alt, lit01)

  let hi = cyan
  var lo = themeKitDim(pick07(hue07, colors, cyan), lit01)

  var nav = pick07(nav07, colors, orange)
  if lit01 != 0:
    nav = themeKitDim(nav, lit01)

  let inc = float32(float64(lit01) * 0.15'f64)
  let link = vec4(0.26'f32, 0.59'f32, 0.98'f32, 1.0'f32)
  let grey0 = vec4(addInc(0.03, inc), addInc(0.03, inc),
    addInc(0.05, inc), 1.0'f32)
  let grey1 = vec4(addInc(0.07, inc), addInc(0.08, inc),
    addInc(0.10, inc), 1.0'f32)
  let grey2 = vec4(addInc(0.10, inc), addInc(0.11, inc),
    addInc(0.13, inc), 1.0'f32)
  let grey3 = vec4(addInc(0.15, inc), addInc(0.16, inc),
    addInc(0.19, inc), 1.0'f32)
  let grey4 = vec4(addInc(0.20, inc), addInc(0.21, inc),
    addInc(0.24, inc), 1.0'f32)
  let grey5 = vec4(addInc(0.24, inc), addInc(0.25, inc),
    addInc(0.28, inc), 1.0'f32)

  style.Colors[ImGuiCol_Text] = luma(100, 100)
  style.Colors[ImGuiCol_TextDisabled] = luma(39, 100)
  style.Colors[ImGuiCol_WindowBg] = grey1
  style.Colors[ImGuiCol_ChildBg] = vec4(addInc(0.09, inc),
    addInc(0.10, inc), addInc(0.12, inc), 1.0'f32)
  style.Colors[ImGuiCol_PopupBg] = grey1
  style.Colors[ImGuiCol_Border] = grey4
  style.Colors[ImGuiCol_BorderShadow] = grey1
  style.Colors[ImGuiCol_FrameBg] = vec4(addInc(0.11, inc),
    addInc(0.13, inc), addInc(0.15, inc), 1.0'f32)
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
  style.Colors[ImGuiCol_HeaderActive] = tint(hi, 0.75'f32)
  style.Colors[ImGuiCol_Separator] = vec4(addInc(0.13, inc),
    addInc(0.15, inc), addInc(0.19, inc), 1.0'f32)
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

  if lit01 != 0:
    for i in 0 ..< 62:
      var h, s, v: float32 = 0.0'f32
      igColorConvertRGBtoHSV(style.Colors[i].x, style.Colors[i].y,
        style.Colors[i].z, addr h, addr s, addr v)
      if s < 0.5'f32:
        v = 1.0'f32 - v
        s = s * 0.15'f32
      var r, g, b: float32 = 0.0'f32
      igColorConvertHSVtoRGB(h, s, v, addr r, addr g, addr b)
      let oldW = style.Colors[i].w
      style.Colors[i] = ImVec4(x: r, y: g, z: b, w: oldW)

  result = 1

proc loadFont(slot: int; pt, brightness: float32; resource: string;
    runes: nil pointer): int =
  let cfg = ImFontConfig_ImFontConfig()
  result = 0
  if slot >= 0 and slot < 4 and pt != 0.0'f32 and brightness != 0.0'f32 and
      resource.len > 0:
    cfg.FontDataOwnedByAtlas = false
    cfg.RasterizerMultiply = brightness
    let data = file.read(resource)
    if data.len > 0:
      fontBuffers.add data
      let last = fontBuffers.len - 1
      let p = cast[nil pointer](readRawDataStable(fontBuffers[last]))
      let io = igGetIO_Nil()
      let f = ImFontAtlas_AddFontFromMemoryTTF(io.Fonts, p, cint(data.len),
        pt, cfg, cast[nil ptr ImWchar](runes))
      ui2Fonts[slot] = f
      if f != nil:
        result = 1
  else:
    let io = igGetIO_Nil()
    let f = ImFontAtlas_AddFontDefault(io.Fonts, cfg)
    ui2Fonts[slot] = f
    if f != nil:
      result = 1
  ImFontConfig_destroy(cfg)

proc loadFonts(): int =
  var loaded = loadFont(0, 14.0'f32, 1.0'f32,
    "demos/res/mplus-1p-medium.ttf", nil)
  when not defined(macosx):
    if loaded == 0:
      let fallback =
        when defined(windows): "C:/Windows/Fonts/Arial.ttf"
        else: "/usr/share/fonts/liberation/LiberationSans-Regular.ttf"
      loaded = loadFont(0, 15.0'f32, 1.0'f32, fallback, nil)
  if loaded == 0:
    discard loadFont(0, 0.0'f32, 0.0'f32, "", nil)

  let iconSize = 23.5'f32
  let iconData = file.read("demos/res/MaterialSymbolsRounded_28pt-Regular.ttf")
  if iconData.len > 0:
    fontBuffers.add iconData
    let cfg = ImFontConfig_ImFontConfig()
    cfg.FontDataOwnedByAtlas = false
    cfg.OversampleH = 1'i8
    cfg.OversampleV = 1'i8
    cfg.PixelSnapH = true
    cfg.GlyphOffset.y = 5.0'f32
    cfg.MergeMode = true
    let last = fontBuffers.len - 1
    let p = cast[nil pointer](readRawDataStable(fontBuffers[last]))
    let io = igGetIO_Nil()
    discard ImFontAtlas_AddFontFromMemoryTTF(io.Fonts, p, cint(iconData.len),
      iconSize, cfg, cast[nil ptr ImWchar](addr iconRunes[0]))
    ImFontConfig_destroy(cfg)

  if loadFont(1, 16.0'f32, 1.5'f32, "demos/res/B612BoldItalic.ttf", nil) == 0:
    ui2Fonts[1] = ui2Fonts[0]

  result = 0
  for i in 0 ..< 4:
    if ui2Fonts[i] != nil:
      inc result

proc open*(): bool =
  let initFlags = SDL_INIT_VIDEO or SDL_INIT_GAMEPAD
  if SDL_WasInit(initFlags) == 0'u32:
    if not SDL_Init(initFlags):
      let err = SDL_GetError()
      let errStr = if err == nil: "" else: $err
      write(stdout, &("Error: SDL_Init(): ", errStr, "\n"))
      app.quit(-1)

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

  discard ImGui_ImplSDL3_InitForSDLRenderer(window.handle(), render.handle())
  discard ImGui_ImplSDLRenderer3_Init(render.handle())

  when defined(emscripten):
    io.IniFilename = nil

  io.ConfigFlags = io.ConfigFlags or ImGuiConfigFlags_DockingEnable

  discard themeKit(6, 4, 0, 0, 0, 1, 1, 0)
  discard loadFonts()

  result = true

proc uiFontHandle*(slot: int): nil ptr ImFont =
  if slot >= 0 and slot < 4:
    result = ui2Fonts[slot]
  else:
    result = nil

proc close*(): bool =
  ImGui_ImplSDLRenderer3_Shutdown()
  ImGui_ImplSDL3_Shutdown()
  igDestroyContext(nil)
  result = true

proc begin*() =
  ImGui_ImplSDLRenderer3_NewFrame()
  ImGui_ImplSDL3_NewFrame()
  igNewFrame()
  igNotifyUpdate()

proc finish*() =
  igRender()
  let io = igGetIO_Nil()
  discard SDL_SetRenderScale(render.handle(),
    io.DisplayFramebufferScale.x, io.DisplayFramebufferScale.y)
  ImGui_ImplSDLRenderer3_RenderDrawData(igGetDrawData(), render.handle())

proc event*(ev: ptr SDL_Event): nil ptr SDL_Event =
  if ImGui_ImplSDL3_ProcessEvent(ev):
    result = nil
  else:
    result = ev
