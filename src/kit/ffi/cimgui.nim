## Raw cimgui (Dear ImGui 1.92.7) bindings used by `imgui`, `ui` and the
## Wave 2 demos, plus the SDL3 / SDLRenderer3 backend entry points. The C++
## implementation is compiled from the glue in `c/imgui_glue.cc`.

import kit/ffi/sdl_core

const VendorDir = "${path}/../../../vendor"

{.passL: "-lstdc++ -lm".}
{.compile("c/imgui_glue.cc", "-idirafter " & VendorDir & " -idirafter " & VendorDir & "/3rd").}
{.compile("c/imgui_notify.c", "-idirafter " & VendorDir & " -idirafter " & VendorDir & "/3rd").}

const CimguiHeader = VendorDir & "/3rd/hey_imgui.h"

# GAP: under `nimony n`, calls that take these by value or return an ImVec4 or
# ImColor go wrong, because the backend passes a struct of floats in integer
# registers where C expects float ones;
# https://github.com/planetis-m/nimony-bugs-llms/issues/1224
type
  ImVec2* {.bycopy, importc: "ImVec2_c", header: CimguiHeader.} = object
    x*, y*: float32

  ImVec4* {.bycopy, importc: "ImVec4_c", header: CimguiHeader.} = object
    x*, y*, z*, w*: float32

  ImColor* {.bycopy, importc: "ImColor_c", header: CimguiHeader.} = object
    Value*: ImVec4

  ImRect* {.bycopy, importc: "ImRect_c", header: CimguiHeader.} = object
    Min*, Max*: ImVec2

  ImGuiID* = uint32
  ImU32* = uint32
  ImWchar* = uint16

  ImGuiCol* = cint
  ImGuiCond* = cint
  ImGuiDir* = cint
  ImGuiStyleVar* = cint
  ImGuiWindowFlags* = cint
  ImGuiConfigFlags* = cint
  ImGuiHoveredFlags* = cint
  ImGuiTableFlags* = cint
  ImGuiSliderFlags* = cint
  ImGuiColorEditFlags* = cint
  ImGuiItemFlags* = cint

  ImGuiContext* {.importc: "ImGuiContext", header: CimguiHeader.} = object
  ImFontAtlas* {.importc: "ImFontAtlas", header: CimguiHeader.} = object
  ImFont* {.importc: "ImFont", header: CimguiHeader.} = object
  ImDrawList* {.importc: "ImDrawList", header: CimguiHeader.} = object
  ImDrawData* {.importc: "ImDrawData", header: CimguiHeader.} = object

  # The native backend lays these out from here, so no field may be missing
  # before one that is used. They are longer in C: only for use behind a `ptr`.
  ImFontConfig* {.importc: "ImFontConfig", header: CimguiHeader.} = object
    Name: array[40, cchar]
    FontData: nil pointer
    FontDataSize: cint
    FontDataOwnedByAtlas*, MergeMode*, PixelSnapH*: bool
    OversampleH*, OversampleV*: int8
    EllipsisChar: ImWchar
    SizePixels: float32
    GlyphRanges, GlyphExcludeRanges: nil pointer
    GlyphOffset*: ImVec2
    GlyphMinAdvanceX, GlyphMaxAdvanceX, GlyphExtraAdvanceX: float32
    FontNo, FontLoaderFlags: uint32
    RasterizerMultiply*: float32
    RasterizerDensity, ExtraSizeScale: float32
    Flags: cint
    DstFont, FontLoader, FontLoaderData: nil pointer

  ImGuiStyle* {.importc: "ImGuiStyle", header: CimguiHeader.} = object
    FontSizeBase, FontScaleMain: float32
    FontScaleDpi*, Alpha*, DisabledAlpha*: float32
    WindowPadding*: ImVec2
    WindowRounding*, WindowBorderSize*: float32
    WindowBorderHoverPadding: float32
    WindowMinSize*, WindowTitleAlign*: ImVec2
    WindowMenuButtonPosition*: cint
    ChildRounding*, ChildBorderSize*, PopupRounding*, PopupBorderSize*: float32
    FramePadding*: ImVec2
    FrameRounding*, FrameBorderSize*: float32
    ItemSpacing*, ItemInnerSpacing*, CellPadding*: ImVec2
    TouchExtraPadding: ImVec2
    IndentSpacing*, ColumnsMinSpacing*, ScrollbarSize*, ScrollbarRounding*: float32
    ScrollbarPadding: float32
    GrabMinSize*, GrabRounding*: float32
    LogSliderDeadzone, ImageRounding, ImageBorderSize: float32
    TabRounding*, TabBorderSize*: float32
    TabMinWidthBase, TabMinWidthShrink: float32
    TabCloseButtonMinWidthSelected*, TabCloseButtonMinWidthUnselected*: float32
    TabBarBorderSize*, TabBarOverlineSize*: float32
    TableAngledHeadersAngle: float32
    TableAngledHeadersTextAlign: ImVec2
    TreeLinesFlags: cint
    TreeLinesSize, TreeLinesRounding, DragDropTargetRounding: float32
    DragDropTargetBorderSize, DragDropTargetPadding, ColorMarkerSize: float32
    ColorButtonPosition*: cint
    ButtonTextAlign*, SelectableTextAlign*: ImVec2
    SeparatorSize: float32
    SeparatorTextBorderSize*: float32
    SeparatorTextAlign*, SeparatorTextPadding*, DisplayWindowPadding*: ImVec2
    DisplaySafeAreaPadding*: ImVec2
    DockingNodeHasCloseButton: bool
    DockingSeparatorSize, MouseCursorScale: float32
    AntiAliasedLines, AntiAliasedLinesUseTex, AntiAliasedFill: bool
    CurveTessellationTol: float32
    CircleTessellationMaxError*: float32
    Colors*: array[62, ImVec4]

  ImGuiIO* {.importc: "ImGuiIO", header: CimguiHeader.} = object
    ConfigFlags*: cint
    BackendFlags: cint
    DisplaySize*, DisplayFramebufferScale*: ImVec2
    DeltaTime, IniSavingRate: float32
    IniFilename*: nil cstring
    LogFilename, UserData: nil pointer
    Fonts*: ptr ImFontAtlas
    FontDefault: nil pointer
    FontAllowUserScaling, ConfigNavSwapGamepadButtons, ConfigNavMoveSetMousePos: bool
    ConfigNavCaptureKeyboard, ConfigNavEscapeClearFocusItem: bool
    ConfigNavEscapeClearFocusWindow, ConfigNavCursorVisibleAuto: bool
    ConfigNavCursorVisibleAlways, ConfigDockingNoSplit, ConfigDockingNoDockingOver: bool
    ConfigDockingWithShift, ConfigDockingAlwaysTabBar: bool
    ConfigDockingTransparentPayload, ConfigViewportsNoAutoMerge: bool
    ConfigViewportsNoTaskBarIcon, ConfigViewportsNoDecoration: bool
    ConfigViewportsNoDefaultParent, ConfigViewportsPlatformFocusSetsImGuiFocus: bool
    ConfigDpiScaleFonts, ConfigDpiScaleViewports, MouseDrawCursor: bool
    ConfigMacOSXBehaviors, ConfigInputTrickleEventQueue: bool
    ConfigInputTextCursorBlink, ConfigInputTextEnterKeepActive: bool
    ConfigDragClickToInputText, ConfigWindowsResizeFromEdges: bool
    ConfigWindowsMoveFromTitleBarOnly*: bool
    ConfigWindowsCopyContentsWithCtrlC, ConfigScrollbarScrollByPage: bool
    ConfigMemoryCompactTimer, MouseDoubleClickTime, MouseDoubleClickMaxDist: float32
    MouseDragThreshold, KeyRepeatDelay, KeyRepeatRate: float32
    ConfigErrorRecovery, ConfigErrorRecoveryEnableAssert: bool
    ConfigErrorRecoveryEnableDebugLog, ConfigErrorRecoveryEnableTooltip: bool
    ConfigDebugIsDebuggerPresent, ConfigDebugHighlightIdConflicts: bool
    ConfigDebugHighlightIdConflictsShowItemPicker, ConfigDebugBeginReturnValueOnce: bool
    ConfigDebugBeginReturnValueLoop, ConfigDebugIgnoreFocusLoss: bool
    ConfigDebugIniSettings: bool
    BackendPlatformName, BackendRendererName, BackendPlatformUserData: nil pointer
    BackendRendererUserData, BackendLanguageUserData: nil pointer
    WantCaptureMouse, WantCaptureKeyboard, WantTextInput, WantSetMousePos: bool
    WantSaveIniSettings, NavActive, NavVisible: bool
    Framerate*: float32

  ImGuiViewport* {.importc: "ImGuiViewport", header: CimguiHeader.} = object
    ID*: uint32
    Flags*: cint
    Pos*, Size*, FramebufferScale*, WorkPos*, WorkSize*: ImVec2

  ImGuiInputTextCallbackData* {.importc: "ImGuiInputTextCallbackData",
      header: CimguiHeader.} = object
    Ctx: nil pointer
    EventFlag*: cint
    Flags: cint
    UserData*: nil pointer
    ID: uint32
    EventKey: cint
    EventChar: ImWchar
    EventActivated, BufDirty: bool
    Buf*: ptr cchar
    BufTextLen*: cint
  ImGuiInputTextCallback* = proc (data: ptr ImGuiInputTextCallbackData): cint
    {.cdecl.}

  ImGuiTable* {.importc: "ImGuiTable", header: CimguiHeader.} = object
  ImGuiWindow* {.importc: "ImGuiWindow", header: CimguiHeader.} = object

const
  ImGuiWindowFlags_None* = 0'i32
  ImGuiWindowFlags_NoTitleBar* = 1'i32
  ImGuiWindowFlags_NoResize* = 2'i32
  ImGuiWindowFlags_NoMove* = 4'i32
  ImGuiWindowFlags_NoScrollbar* = 8'i32
  ImGuiWindowFlags_NoScrollWithMouse* = 16'i32
  ImGuiWindowFlags_NoCollapse* = 32'i32
  ImGuiWindowFlags_AlwaysAutoResize* = 64'i32
  ImGuiWindowFlags_NoBackground* = 128'i32
  ImGuiWindowFlags_NoSavedSettings* = 256'i32
  ImGuiWindowFlags_NoMouseInputs* = 512'i32
  ImGuiWindowFlags_MenuBar* = 1024'i32
  ImGuiWindowFlags_HorizontalScrollbar* = 2048'i32
  ImGuiWindowFlags_NoFocusOnAppearing* = 4096'i32
  ImGuiWindowFlags_NoBringToFrontOnFocus* = 8192'i32
  ImGuiWindowFlags_AlwaysVerticalScrollbar* = 16384'i32
  ImGuiWindowFlags_AlwaysHorizontalScrollbar* = 32768'i32
  ImGuiWindowFlags_NoNavInputs* = 65536'i32
  ImGuiWindowFlags_NoNavFocus* = 131072'i32
  ImGuiWindowFlags_UnsavedDocument* = 262144'i32
  ImGuiWindowFlags_NoDocking* = 524288'i32
  ImGuiWindowFlags_NoNav* = 196608'i32
  ImGuiWindowFlags_NoDecoration* = 43'i32
  ImGuiWindowFlags_NoInputs* = 197120'i32
  ImGuiWindowFlags_DockNodeHost* = 8388608'i32
  ImGuiWindowFlags_ChildWindow* = 16777216'i32
  ImGuiWindowFlags_Tooltip* = 33554432'i32
  ImGuiWindowFlags_Popup* = 67108864'i32
  ImGuiWindowFlags_Modal* = 134217728'i32
  ImGuiWindowFlags_ChildMenu* = 268435456'i32

  ImGuiConfigFlags_None* = 0'i32
  ImGuiConfigFlags_NavEnableKeyboard* = 1'i32
  ImGuiConfigFlags_NavEnableGamepad* = 2'i32
  ImGuiConfigFlags_NoMouse* = 16'i32
  ImGuiConfigFlags_NoMouseCursorChange* = 32'i32
  ImGuiConfigFlags_NoKeyboard* = 64'i32
  ImGuiConfigFlags_DockingEnable* = 128'i32
  ImGuiConfigFlags_ViewportsEnable* = 1024'i32
  ImGuiConfigFlags_IsSRGB* = 1048576'i32
  ImGuiConfigFlags_IsTouchScreen* = 2097152'i32

  ImGuiCol_Text* = 0'i32
  ImGuiCol_TextDisabled* = 1'i32
  ImGuiCol_WindowBg* = 2'i32
  ImGuiCol_ChildBg* = 3'i32
  ImGuiCol_PopupBg* = 4'i32
  ImGuiCol_Border* = 5'i32
  ImGuiCol_BorderShadow* = 6'i32
  ImGuiCol_FrameBg* = 7'i32
  ImGuiCol_FrameBgHovered* = 8'i32
  ImGuiCol_FrameBgActive* = 9'i32
  ImGuiCol_TitleBg* = 10'i32
  ImGuiCol_TitleBgActive* = 11'i32
  ImGuiCol_TitleBgCollapsed* = 12'i32
  ImGuiCol_MenuBarBg* = 13'i32
  ImGuiCol_ScrollbarBg* = 14'i32
  ImGuiCol_ScrollbarGrab* = 15'i32
  ImGuiCol_ScrollbarGrabHovered* = 16'i32
  ImGuiCol_ScrollbarGrabActive* = 17'i32
  ImGuiCol_CheckMark* = 18'i32
  ImGuiCol_SliderGrab* = 19'i32
  ImGuiCol_SliderGrabActive* = 20'i32
  ImGuiCol_Button* = 21'i32
  ImGuiCol_ButtonHovered* = 22'i32
  ImGuiCol_ButtonActive* = 23'i32
  ImGuiCol_Header* = 24'i32
  ImGuiCol_HeaderHovered* = 25'i32
  ImGuiCol_HeaderActive* = 26'i32
  ImGuiCol_Separator* = 27'i32
  ImGuiCol_SeparatorHovered* = 28'i32
  ImGuiCol_SeparatorActive* = 29'i32
  ImGuiCol_ResizeGrip* = 30'i32
  ImGuiCol_ResizeGripHovered* = 31'i32
  ImGuiCol_ResizeGripActive* = 32'i32
  ImGuiCol_InputTextCursor* = 33'i32
  ImGuiCol_TabHovered* = 34'i32
  ImGuiCol_Tab* = 35'i32
  ImGuiCol_TabSelected* = 36'i32
  ImGuiCol_TabSelectedOverline* = 37'i32
  ImGuiCol_TabDimmed* = 38'i32
  ImGuiCol_TabDimmedSelected* = 39'i32
  ImGuiCol_TabDimmedSelectedOverline* = 40'i32
  ImGuiCol_DockingPreview* = 41'i32
  ImGuiCol_DockingEmptyBg* = 42'i32
  ImGuiCol_PlotLines* = 43'i32
  ImGuiCol_PlotLinesHovered* = 44'i32
  ImGuiCol_PlotHistogram* = 45'i32
  ImGuiCol_PlotHistogramHovered* = 46'i32
  ImGuiCol_TableHeaderBg* = 47'i32
  ImGuiCol_TableBorderStrong* = 48'i32
  ImGuiCol_TableBorderLight* = 49'i32
  ImGuiCol_TableRowBg* = 50'i32
  ImGuiCol_TableRowBgAlt* = 51'i32
  ImGuiCol_TextLink* = 52'i32
  ImGuiCol_TextSelectedBg* = 53'i32
  ImGuiCol_TreeLines* = 54'i32
  ImGuiCol_DragDropTarget* = 55'i32
  ImGuiCol_DragDropTargetBg* = 56'i32
  ImGuiCol_UnsavedMarker* = 57'i32
  ImGuiCol_NavCursor* = 58'i32
  ImGuiCol_NavWindowingHighlight* = 59'i32
  ImGuiCol_NavWindowingDimBg* = 60'i32
  ImGuiCol_ModalWindowDimBg* = 61'i32
  ImGuiCol_COUNT* = 62'i32

  ImGuiCond_None* = 0'i32
  ImGuiCond_Always* = 1'i32
  ImGuiCond_Once* = 2'i32
  ImGuiCond_FirstUseEver* = 4'i32
  ImGuiCond_Appearing* = 8'i32

  ImGuiDir_None* = -1'i32
  ImGuiDir_Left* = 0'i32
  ImGuiDir_Right* = 1'i32
  ImGuiDir_Up* = 2'i32
  ImGuiDir_Down* = 3'i32
  ImGuiDir_COUNT* = 4'i32

  ImGuiHoveredFlags_None* = 0'i32
  ImGuiHoveredFlags_ChildWindows* = 1'i32
  ImGuiHoveredFlags_RootWindow* = 2'i32
  ImGuiHoveredFlags_AnyWindow* = 4'i32
  ImGuiHoveredFlags_NoPopupHierarchy* = 8'i32
  ImGuiHoveredFlags_DockHierarchy* = 16'i32
  ImGuiHoveredFlags_AllowWhenBlockedByPopup* = 32'i32
  ImGuiHoveredFlags_AllowWhenBlockedByActiveItem* = 128'i32
  ImGuiHoveredFlags_AllowWhenOverlappedByItem* = 256'i32
  ImGuiHoveredFlags_AllowWhenOverlappedByWindow* = 512'i32
  ImGuiHoveredFlags_AllowWhenDisabled* = 1024'i32
  ImGuiHoveredFlags_NoNavOverride* = 2048'i32
  ImGuiHoveredFlags_AllowWhenOverlapped* = 768'i32
  ImGuiHoveredFlags_RectOnly* = 928'i32
  ImGuiHoveredFlags_RootAndChildWindows* = 3'i32
  ImGuiHoveredFlags_ForTooltip* = 4096'i32
  ImGuiHoveredFlags_Stationary* = 8192'i32
  ImGuiHoveredFlags_DelayNone* = 16384'i32
  ImGuiHoveredFlags_DelayShort* = 32768'i32
  ImGuiHoveredFlags_DelayNormal* = 65536'i32
  ImGuiHoveredFlags_NoSharedDelay* = 131072'i32

  ImGuiTableFlags_None* = 0'i32
  ImGuiTableFlags_Resizable* = 1'i32

  ImGuiSliderFlags_None* = 0'i32
  ImGuiColorEditFlags_None* = 0'i32
  ImGuiColorEditFlags_AlphaPreviewHalf* = 16384'i32
  ImGuiColorEditFlags_AlphaBar* = 262144'i32
  ImGuiColorEditFlags_Float* = 16777216'i32

  ImGuiStyleVar_FrameRounding* = 12'i32

  ImGuiTreeNodeFlags_None* = 0'i32
  ImGuiTreeNodeFlags_CollapsingHeader* = 26'i32

  ImGuiInputTextFlags_CallbackCharFilter* = 2097152'i32
  ImGuiInputTextFlags_CallbackResize* = 4194304'i32

  ImGuiDataType_S32* = 4'i32
  ImGuiDataType_U32* = 5'i32
  ImGuiDataType_Float* = 8'i32

proc igCreateContext*(sharedFontAtlas: nil ptr ImFontAtlas): nil ptr ImGuiContext
  {.importc, header: CimguiHeader, cdecl.}
proc igDestroyContext*(ctx: nil ptr ImGuiContext)
  {.importc, header: CimguiHeader, cdecl.}
proc igGetIO_Nil*(): ptr ImGuiIO {.importc, header: CimguiHeader, cdecl.}
proc ImGuiIO_AddMousePosEvent*(self: ptr ImGuiIO; x, y: float32)
  {.importc, header: CimguiHeader, cdecl.}
proc ImGuiIO_AddMouseButtonEvent*(self: ptr ImGuiIO; button: cint; down: bool)
  {.importc, header: CimguiHeader, cdecl.}
proc ImGuiIO_AddMouseWheelEvent*(self: ptr ImGuiIO; wheelX, wheelY: float32)
  {.importc, header: CimguiHeader, cdecl.}
proc igGetStyle*(): ptr ImGuiStyle {.importc, header: CimguiHeader, cdecl.}
proc igNewFrame*() {.importc, header: CimguiHeader, cdecl.}
proc igRender*() {.importc, header: CimguiHeader, cdecl.}
proc igGetDrawData*(): ptr ImDrawData {.importc, header: CimguiHeader, cdecl.}
proc igShowDemoWindow*(pOpen: nil ptr bool)
  {.importc, header: CimguiHeader, cdecl.}
proc igStyleColorsDark*(dst: nil ptr ImGuiStyle)
  {.importc, header: CimguiHeader, cdecl.}

proc igBegin*(name: cstring; pOpen: nil ptr bool; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igEnd*() {.importc, header: CimguiHeader, cdecl.}
proc igGetWindowDrawList*(): ptr ImDrawList
  {.importc, header: CimguiHeader, cdecl.}

proc igSetNextWindowPos*(pos: ImVec2; cond: cint; pivot: ImVec2)
  {.importc, header: CimguiHeader, cdecl.}
proc igSetNextWindowSize*(size: ImVec2; cond: cint)
  {.importc, header: CimguiHeader, cdecl.}

proc igPushStyleColor_Vec4*(idx: cint; col: ImVec4)
  {.importc, header: CimguiHeader, cdecl.}
proc igPushStyleColor_U32*(idx: cint; col: uint32)
  {.importc, header: CimguiHeader, cdecl.}
proc igPopStyleColor*(count: cint)
  {.importc, header: CimguiHeader, cdecl.}
proc igPushItemWidth*(itemWidth: float32)
  {.importc, header: CimguiHeader, cdecl.}
proc igPopItemWidth*() {.importc, header: CimguiHeader, cdecl.}
proc igGetCursorScreenPos*(): ImVec2 {.importc, header: CimguiHeader, cdecl.}
proc igGetCursorPosX*(): float32 {.importc, header: CimguiHeader, cdecl.}
proc igSetCursorPosX*(localX: float32)
  {.importc, header: CimguiHeader, cdecl.}
proc igSeparator*() {.importc, header: CimguiHeader, cdecl.}
proc igSameLine*(offsetFromStartX, spacing: float32)
  {.importc, header: CimguiHeader, cdecl.}
proc igNewLine*() {.importc, header: CimguiHeader, cdecl.}
proc igDummy*(size: ImVec2) {.importc, header: CimguiHeader, cdecl.}

proc igPushID_Int*(intId: cint) {.importc, header: CimguiHeader, cdecl.}
proc igPopID*() {.importc, header: CimguiHeader, cdecl.}

# Varargs text helpers: always pass "%s" or "%.*s", never user text as the
# format; integer varargs must be `cint` (Nim `int` is 64-bit, C expects int).
proc igText*(fmt: cstring)
  {.importc, header: CimguiHeader, cdecl, varargs.}
proc igTextColored*(col: ImVec4; fmt: cstring)
  {.importc, header: CimguiHeader, cdecl, varargs.}
proc igTextDisabled*(fmt: cstring)
  {.importc, header: CimguiHeader, cdecl, varargs.}

proc igButton*(label: cstring; size: ImVec2): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igSmallButton*(label: cstring): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igCheckbox*(label: cstring; v: ptr bool): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igProgressBar*(fraction: float32; sizeArg: ImVec2; overlay: nil cstring)
  {.importc, header: CimguiHeader, cdecl.}
proc igSliderFloat*(label: cstring; v: ptr float32; vMin, vMax: float32;
    format: cstring; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igColorEdit4*(label: cstring; col: ptr float32; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}

proc igSetTooltip*(fmt: cstring)
  {.importc, header: CimguiHeader, cdecl, varargs.}

proc igColumns*(count: cint; id: cstring; borders: bool)
  {.importc, header: CimguiHeader, cdecl.}
proc igNextColumn*() {.importc, header: CimguiHeader, cdecl.}
proc igSetNextItemAllowOverlap*()
  {.importc, header: CimguiHeader, cdecl.}
proc igIsItemHovered*(flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igGetMainViewport*(): ptr ImGuiViewport
  {.importc, header: CimguiHeader, cdecl.}
proc ImGuiViewport_GetCenter*(self: ptr ImGuiViewport): ImVec2
  {.importc, header: CimguiHeader, cdecl.}

proc igColorConvertRGBtoHSV*(r, g, b: float32; outH, outS, outV: ptr float32)
  {.importc, header: CimguiHeader, cdecl.}
proc igColorConvertHSVtoRGB*(h, s, v: float32; outR, outG, outB: ptr float32)
  {.importc, header: CimguiHeader, cdecl.}

proc igItemSize_Vec2*(size: ImVec2; textBaselineY: float32)
  {.importc, header: CimguiHeader, cdecl.}
proc igItemAdd*(bb: ImRect; id: uint32; navBb: nil ptr ImRect;
    extraFlags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igTextUnformatted*(text: cstring; textEnd: nil cstring)
  {.importc, header: CimguiHeader, cdecl.}
proc igRenderText*(pos: ImVec2; text: cstring; textEnd: nil cstring;
    hideTextAfterHash: bool)
  {.importc, header: CimguiHeader, cdecl.}
proc igGetItemRectMin*(): ImVec2 {.importc, header: CimguiHeader, cdecl.}
proc igGetItemRectMax*(): ImVec2 {.importc, header: CimguiHeader, cdecl.}
proc igGetColorU32_Col*(idx: cint; alphaMul: float32): uint32
  {.importc, header: CimguiHeader, cdecl.}
proc igCalcTextSize*(text: cstring; textEnd: nil cstring;
    hideTextAfterDoubleHash: bool; wrapWidth: float32): ImVec2
  {.importc, header: CimguiHeader, cdecl.}

proc igBeginTable*(strId: cstring; columns: cint; flags: cint;
    outerSize: ImVec2; innerWidth: float32): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igEndTable*() {.importc, header: CimguiHeader, cdecl.}
proc igTableNextColumn*(): bool {.importc, header: CimguiHeader, cdecl.}
proc igTableSetColumnIndex*(columnN: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igGetCurrentTable*(): ptr ImGuiTable
  {.importc, header: CimguiHeader, cdecl.}
proc igGetCurrentWindow*(): ptr ImGuiWindow
  {.importc, header: CimguiHeader, cdecl.}

# From `c/imgui_glue.cc`: what is needed of ImGui's inner types
proc kitWindowStackSize*(): cint {.importc, cdecl.}
proc kitSkipItems*(window: ptr ImGuiWindow): bool {.importc, cdecl.}
proc kitCursorPos*(window: ptr ImGuiWindow): ptr ImVec2 {.importc, cdecl.}
proc kitTextBaseOffset*(window: ptr ImGuiWindow): float32 {.importc, cdecl.}
proc kitWorkRect*(window: ptr ImGuiWindow): ptr ImRect {.importc, cdecl.}
proc kitBgClipRect*(table: ptr ImGuiTable): ptr ImRect {.importc, cdecl.}
proc kitColumnAt*(table: ptr ImGuiTable; order: cint): cint {.importc, cdecl.}
  ## Which column is shown there, or -1 past the last.
proc igPushClipRect*(clipRectMin, clipRectMax: ImVec2;
    intersectWithCurrentClipRect: bool)
  {.importc, header: CimguiHeader, cdecl.}
proc igPopClipRect*() {.importc, header: CimguiHeader, cdecl.}
proc igRenderFrame*(pMin, pMax: ImVec2; fillCol: uint32; borders: bool;
    rounding: float32)
  {.importc, header: CimguiHeader, cdecl.}

proc igSliderInt*(label: cstring; v: ptr cint; vMin, vMax: cint;
    format: cstring; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc ImGuiStyle_ScaleAllSizes*(self: ptr ImGuiStyle; scaleFactor: float32)
  {.importc, header: CimguiHeader, cdecl.}

proc ImFontConfig_ImFontConfig*(): ptr ImFontConfig
  {.importc, header: CimguiHeader, cdecl.}
proc ImFontConfig_destroy*(self: nil ptr ImFontConfig)
  {.importc, header: CimguiHeader, cdecl.}
proc ImFontAtlas_AddFontDefault*(self: nil ptr ImFontAtlas;
    fontCfg: nil ptr ImFontConfig): nil ptr ImFont
  {.importc, header: CimguiHeader, cdecl.}
proc ImFontAtlas_AddFontFromMemoryTTF*(self: nil ptr ImFontAtlas;
    fontData: nil pointer; fontDataSize: cint; sizePixels: float32;
    fontCfg: nil ptr ImFontConfig; glyphRanges: nil ptr ImWchar): nil ptr ImFont
  {.importc, header: CimguiHeader, cdecl.}
proc ImColor_HSV*(h, s, v, a: float32): ImColor
  {.importc, header: CimguiHeader, cdecl.}

proc ImDrawList_AddRect*(self: ptr ImDrawList; pMin, pMax: ImVec2;
    col: uint32; rounding: float32; flags: cint; thickness: float32)
  {.importc, header: CimguiHeader, cdecl.}
proc ImDrawList_AddCircleFilled*(self: ptr ImDrawList; center: ImVec2;
    radius: float32; col: uint32; numSegments: cint)
  {.importc, header: CimguiHeader, cdecl.}

proc igGetFontSize*(): float32 {.importc, header: CimguiHeader, cdecl.}
proc igGetStyleColorVec4*(idx: cint): ptr ImVec4
  {.importc, header: CimguiHeader, cdecl.}
proc igGetColorU32_Vec4*(col: ImVec4): uint32
  {.importc, header: CimguiHeader, cdecl.}
proc igSetNextWindowViewport*(viewportId: uint32)
  {.importc, header: CimguiHeader, cdecl.}
proc igSetNextWindowCollapsed*(collapsed: bool; cond: cint)
  {.importc, header: CimguiHeader, cdecl.}
proc igGetTime*(): float64 {.importc, header: CimguiHeader, cdecl.}
proc igBeginDisabled*(disabled: bool)
  {.importc, header: CimguiHeader, cdecl.}
proc igEndDisabled*() {.importc, header: CimguiHeader, cdecl.}
proc igIsAnyItemHovered*(): bool {.importc, header: CimguiHeader, cdecl.}
proc igIsAnyItemActive*(): bool {.importc, header: CimguiHeader, cdecl.}
proc igIsWindowHovered*(flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igGetCurrentContext*(): ptr ImGuiContext
  {.importc, header: CimguiHeader, cdecl.}
proc igIndent*(indentWidth: float32)
  {.importc, header: CimguiHeader, cdecl.}
proc igTreeNodeEx_StrStr*(strId: cstring; flags: cint; fmt: cstring): bool
  {.importc, header: CimguiHeader, cdecl, varargs.}
proc igBeginPopupModal*(name: cstring; pOpen: nil ptr bool; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igOpenPopup_Str*(strId: cstring; popupFlags: cint)
  {.importc, header: CimguiHeader, cdecl.}
proc igCloseCurrentPopup*() {.importc, header: CimguiHeader, cdecl.}
proc igEndPopup*() {.importc, header: CimguiHeader, cdecl.}
proc igTextLinkOpenURL*(label, url: cstring): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igPushStyleVar_Float*(idx: cint; value: float32)
  {.importc, header: CimguiHeader, cdecl.}
proc igPopStyleVar*(count: cint)
  {.importc, header: CimguiHeader, cdecl.}
proc igPushFont*(font: nil ptr ImFont; fontSizeBaseUnscaled: float32)
  {.importc, header: CimguiHeader, cdecl.}
proc igPopFont*() {.importc, header: CimguiHeader, cdecl.}
proc igGetContentRegionAvail*(): ImVec2
  {.importc, header: CimguiHeader, cdecl.}
proc igGetMousePos*(): ImVec2 {.importc, header: CimguiHeader, cdecl.}
proc igDragScalarN*(label: cstring; dataType: cint; pData: pointer;
    components: cint; vSpeed: float32; pMin, pMax: nil pointer;
    format: nil cstring; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igDragFloat*(label: cstring; v: ptr float32; vSpeed, vMin, vMax: float32;
    format: cstring; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igDragFloat2*(label: cstring; v: ptr float32; vSpeed, vMin, vMax: float32;
    format: cstring; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igDragFloat3*(label: cstring; v: ptr float32; vSpeed, vMin, vMax: float32;
    format: cstring; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igDragFloat4*(label: cstring; v: ptr float32; vSpeed, vMin, vMax: float32;
    format: cstring; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igInputText*(label: cstring; buf: ptr cchar; bufSize: csize_t;
    flags: cint; callback: nil ImGuiInputTextCallback;
    userData: nil pointer): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igInputTextMultiline*(label: cstring; buf: ptr cchar; bufSize: csize_t;
    size: ImVec2; flags: cint; callback: nil ImGuiInputTextCallback;
    userData: nil pointer): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igColorEdit3*(label: cstring; col: ptr float32; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igColorConvertU32ToFloat4*(value: uint32): ImVec4
  {.importc, header: CimguiHeader, cdecl.}
proc igColorConvertFloat4ToU32*(value: ImVec4): uint32
  {.importc, header: CimguiHeader, cdecl.}
proc igListBox_FnStrPtr*(label: cstring; currentItem: ptr cint;
    getter: proc (userData: nil pointer; idx: cint): SDL_ConstCString {.cdecl.};
    userData: nil pointer; itemsCount, heightInItems: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igBeginMainMenuBar*(): bool {.importc, header: CimguiHeader, cdecl.}
proc igEndMainMenuBar*() {.importc, header: CimguiHeader, cdecl.}
proc igBeginMenuBar*(): bool {.importc, header: CimguiHeader, cdecl.}
proc igEndMenuBar*() {.importc, header: CimguiHeader, cdecl.}
proc igBeginMenu*(label: cstring; enabled: bool): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igEndMenu*() {.importc, header: CimguiHeader, cdecl.}
proc igMenuItemEx*(label: cstring; icon, shortcut: nil cstring;
    selected, enabled: bool): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igCollapsingHeader_TreeNodeFlags*(label: cstring; flags: cint): bool
  {.importc, header: CimguiHeader, cdecl.}
proc igSeparatorText*(label: cstring)
  {.importc, header: CimguiHeader, cdecl.}
proc igNotify*(typ: cchar; timeoutSs: float64; title, body: cstring)
  {.importc: "igNotify", cdecl.}
proc KitNotify_BuildDate*(): cstring {.importc, cdecl.}
proc KitNotify_BuildTime*(): cstring {.importc, cdecl.}

proc igNotifyUpdate*() {.importc, cdecl.}

type
  KitNotifyElapsedMsFn* = proc (): float64 {.cdecl.}
  KitNotifyOsDieFn* = proc (msg: SDL_ConstCString) {.cdecl.}

proc KitNotify_SetElapsedMs*(fn: KitNotifyElapsedMsFn)
  {.importc, cdecl.}
proc KitNotify_SetOsDie*(fn: KitNotifyOsDieFn) {.importc, cdecl.}

proc ImGui_ImplSDL3_InitForSDLRenderer*(window: nil ptr SDL_Window;
    renderer: nil ptr SDL_Renderer): bool
  {.importc, header: CimguiHeader, cdecl.}
proc ImGui_ImplSDL3_Shutdown*() {.importc, header: CimguiHeader, cdecl.}
proc ImGui_ImplSDL3_NewFrame*() {.importc, header: CimguiHeader, cdecl.}
proc ImGui_ImplSDL3_ProcessEvent*(event: ptr SDL_Event): bool
  {.importc, header: CimguiHeader, cdecl.}
proc ImGui_ImplSDLRenderer3_Init*(renderer: nil ptr SDL_Renderer): bool
  {.importc, cdecl.}
proc ImGui_ImplSDLRenderer3_Shutdown*() {.importc, cdecl.}
proc ImGui_ImplSDLRenderer3_NewFrame*() {.importc, cdecl.}
proc ImGui_ImplSDLRenderer3_RenderDrawData*(drawData: ptr ImDrawData;
    renderer: nil ptr SDL_Renderer) {.importc, cdecl.}
