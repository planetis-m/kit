## KIT's immediate-mode ui widgets over Dear ImGui (`kit.ui2.h` and the
## `kit.ui.igextra.h` helpers they reach). `ui2_` becomes `ui.`.

{.feature: "assumeSync".}

import std/[math, random, strutils, syncio, tables]
import kit/ffi/cimgui
import kit/[imgui, input, keyboard, mouse]
import kit/dialog as kitdialog

const
  NegFltMin: float32 = -1.1754943508222875e-38
  Ui2SliderFlags: cint = 0

type
  UiFlag* {.pure.} = enum
    Open
    Menus
    Center
    Transparent
    Fullscreen

  FilterbarPlace {.pure.} = enum
    Right
    Bottom

  InputTextUser = object
    str: pointer

  NotifyKind {.pure.} = enum
    Error = 0x65
    Info = 0x69
    Success = 0x6b
    Warning = 0x77

  AlertState* {.pure.} = enum
    Closed = 0
    Pending = 1
    Open = 2

proc allocCBuffer(n: int): ptr UncheckedArray[char] =
  let raw = alloc0(n)
  if raw == nil:
    kitdialog.fatal("!Error: no memory enough.")
  else:
    result = cast[ptr UncheckedArray[char]](raw)

var uiFrame: uint64 = 0
var uiDebug = true
var uiHue = 0
var ui2GlobalId = 0
var ui2Filter = ""
var uiFilterOpen = false
var filterbarLocation: set[FilterbarPlace] = {Right}
var ui2Hue32: uint32 = 0
var uiTrayGlobal = true
var uiIsEnabled = true
var uiIsHidden = false

var uiLabelUseColor = false
var uiLabelHovered = false
var uiLabelMin: ImVec2 = ImVec2(x: 0, y: 0)
var uiLabelMax: ImVec2 = ImVec2(x: 0, y: 0)
var uiLabelRestore: float32 = 0

var panelSet: Table[string, int] = initTable[string, int]()
var panelItems = 0
var windowFlagsMap: Table[string, nil ptr set[UiFlag]] =
  initTable[string, nil ptr set[UiFlag]]()

var demoInteger = 42
var demoBoolean = true
var demoFloating: float32 = 3.14159
var demoFloat2: array[2, float32] = [1, 2]
var demoFloat3: array[3, float32] = [1, 2, 3]
var demoFloat4: array[4, float32] = [1, 2, 3, 4]
var demoRgbF: array[3, float32] = [0.84, 0.67, 0.17]
var demoRgbaF: array[4, float32] = [0.67, 0.90, 0.12, 0.5]
var demoRgb: uint32 = 0x22446688
var demoRgba: uint32 = 0x88664422'u32
var demoSlider: float32 = 0.5
var demoSlider2: float32 = 0.5
var demoBuffer = "hello world 123"
var demoString = ""
var demoText = ""
var demoItem = 0
var demoBitmask: uint8 = 0x55
var demoHits = 0
var demoWindow1: set[UiFlag] = {}
var demoWindow2: set[UiFlag] = {}
var demoWindow3: set[UiFlag] = {}
var demoDisableAll = false
var demoRadio = 0
var demoShowAlert = AlertState.Closed

proc inputTextCallback(data: ptr ImGuiInputTextCallbackData): cint {.cdecl.} =
  if data.EventFlag == ImGuiInputTextFlags_CallbackResize:
    let user = cast[ptr InputTextUser](data.UserData)
    let p = realloc(user.str, int(data.BufTextLen) + 1)
    if p != nil:
      user.str = p
      data.Buf = cast[ptr cchar](p)
  result = 0

func strstri(s, sub: string): bool =
  if sub.len == 0:
    result = true
  else:
    result = toLowerAscii(s).find(toLowerAscii(sub)) >= 0

proc textLineHeight(): int =
  result = int(igGetFontSize() + igGetStyle().FramePadding.y * 2)

proc currentWindowStackSize(): int =
  result = int(igGetCurrentContext().CurrentWindowStack.Size)

proc isAnyWindowHovered(): bool =
  result = igIsWindowHovered(ImGuiHoveredFlags_AnyWindow)

proc textWithHoverColor(col: uint32; indentsOffon: ImVec2; text: string) =
  let window = igGetCurrentWindow()
  if not window.SkipItems:
    var text = text
    let textBegin = toCString(text)
    let textEnd: nil cstring = nil
    let textPos = ImVec2(x: window.DC.CursorPos.x,
      y: window.DC.CursorPos.y + window.DC.CurrLineTextBaseOffset)
    let textSize = igCalcTextSize(textBegin, textEnd, false, -1)
    var bb = ImRect(
      Min: ImVec2(x: textPos.x, y: textPos.y),
      Max: ImVec2(x: textPos.x + textSize.x, y: textPos.y + textSize.y))
    igItemSize_Vec2(textSize, 0)
    if igItemAdd(bb, 0, nil, 0):
      let hovered = igIsItemHovered(0)
      if hovered:
        igPushStyleColor_U32(ImGuiCol_Text, col)
      let pos = ImVec2(
        x: bb.Min.x + (if hovered: indentsOffon.y else: indentsOffon.x),
        y: bb.Min.y)
      igRenderText(pos, textBegin, textEnd, false)
      if hovered:
        igPopStyleColor(1)

proc tableFullRowBegin(): float32 =
  let table = igGetCurrentTable()
  let data = table.DisplayOrderToIndex.Data
  let dataEnd = table.DisplayOrderToIndex.DataEnd
  let entries = cast[ptr UncheckedArray[ImGuiTableColumnIdx]](data)
  let count = (cast[uint](dataEnd) - cast[uint](data)) div
    uint(sizeof(ImGuiTableColumnIdx))
  var i = 0
  var found = false
  while i < int(count) and not found:
    if igTableSetColumnIndex(cint(entries[i])):
      found = true
    else:
      inc i
  let win = igGetCurrentWindow()
  let restoreX = win.WorkRect.Max.x
  igPushClipRect(table.BgClipRect.Min, table.BgClipRect.Max, false)
  win.WorkRect.Max.x = table.BgClipRect.Max.x
  result = restoreX

proc tableFullRowEnd(restoreX: float32) =
  let win = igGetCurrentWindow()
  win.WorkRect.Max.x = restoreX
  igPopClipRect()

proc label1Of2(label: string): bool =
  if ui2Filter.len > 0 and not strstri(label, ui2Filter):
    result = false
  else:
    let hasLabel = label.len > 0
    uiLabelUseColor = true
    uiLabelHovered = false
    if not igBeginTable("##", 2, ImGuiTableFlags_Resizable,
        ImVec2(x: 0, y: 0), 0):
      result = false
    else:
      discard igTableNextColumn()
      let tooltipAt = label.rfind('@')
      var text = label
      if tooltipAt >= 0:
        # KIT truncates this label to 511 bytes.
        var copy = if tooltipAt > 0: substr(label, 0, tooltipAt - 1) else: ""
        copy.add " INFO"
        text = copy
      textWithHoverColor(
        igGetColorU32_Col(ImGuiCol_Text, 1.5),
        ImVec2(x: 5, y: 10), text)
      uiLabelHovered = igIsItemHovered(ImGuiHoveredFlags_AllowWhenDisabled)
      uiLabelMin = igGetItemRectMin()
      uiLabelMin.y -= 2
      if tooltipAt >= 0 and uiLabelHovered:
        var tip = if tooltipAt + 1 < label.len:
          substr(label, tooltipAt + 1, label.len - 1)
        else:
          ""
        igSetTooltip("%s", toCString(tip))
      discard igTableNextColumn()
      igPushItemWidth(-1)
      if not hasLabel:
        uiLabelRestore = tableFullRowBegin()
      result = true

proc label2Of2[T](rc: T): T =
  if uiLabelRestore != 0:
    tableFullRowEnd(uiLabelRestore)
    uiLabelRestore = 0
  igPopItemWidth()
  igEndTable()
  uiLabelMax = igGetItemRectMax()
  uiLabelMax.y += 1
  let barWidth: float32 = if uiLabelHovered: 4 else: 2
  let fill: uint32 = if uiLabelUseColor: ui2Hue32 else: 0
  igRenderFrame(uiLabelMin,
    ImVec2(x: uiLabelMin.x + barWidth, y: uiLabelMax.y), fill, false, 0)
  result = rc

proc button2(text: string; align: ImVec2): bool =
  var text = text
  let at = text.find('@')
  if at < 0:
    result = igButton(toCString(text), align)
  else:
    # KIT truncates this button label to 255 bytes.
    var label = if at > 0: substr(text, 0, at - 1) else: ""
    result = igButton(toCString(label), align)
    if igIsItemHovered(ImGuiHoveredFlags_AllowWhenDisabled):
      var tip = if at + 1 < text.len: substr(text, at + 1, text.len - 1)
        else: ""
      # KIT passes tooltip text as the igSetTooltip format string.
      igSetTooltip("%s", toCString(tip))

proc adjustNextPanel(label: string; flags: set[UiFlag]): bool =
  if uiFrame <= 2:
    result = false
  elif uiFrame == 3 and Open in flags:
    result = false
  else:
    let counter = panelSet.getOrDefault(label, 0)
    let first = counter == 0
    panelSet[label] = counter + 1
    if first:
      let viewport = igGetMainViewport()
      let workPos = viewport.WorkPos
      let workSize = viewport.WorkSize
      let pivot = ImVec2(x: 0, y: 0)
      let hasMenubar = workPos.y != 0
      if not hasMenubar:
        let style = igGetStyle()
        style.DisplayWindowPadding.y = 0
        style.DisplaySafeAreaPadding.y = 0
      let spacing = 16
      let pad = if hasMenubar: ImVec2(x: 2, y: 5)
        else: ImVec2(x: 0, y: 0)
      let windowPos = ImVec2(x: workPos.x + pad.x,
        y: workPos.y + pad.y + float32(spacing * panelItems))
      inc panelItems
      igSetNextWindowPos(windowPos, ImGuiCond_Once, pivot)
      igSetNextWindowSize(ImVec2(
        x: float32(float64(workSize.x) * 0.33),
        y: workSize.y - windowPos.y + viewport.WorkPos.y), ImGuiCond_Once)
      igSetNextWindowViewport(viewport.ID)
      igSetNextWindowCollapsed(Open notin flags, ImGuiCond_Once)
    if Center in flags:
      let center = ImGuiViewport_GetCenter(igGetMainViewport())
      igSetNextWindowPos(center, ImGuiCond_FirstUseEver,
        ImVec2(x: 0.5, y: 0.5))
    result = true

proc panel*(label: string; flags: set[UiFlag]): bool =
  if not adjustNextPanel(label, flags):
    result = false
  else:
    inc ui2GlobalId
    igPushID_Int(cint(ui2GlobalId))
    var igFlags: cint = ImGuiWindowFlags_NoDocking
    if Menus in flags:
      igFlags = igFlags or ImGuiWindowFlags_MenuBar
    var label = label
    discard igBegin(toCString(label), nil, igFlags)
    igPushItemWidth(NegFltMin)
    result = true

proc panelEnd*(): bool =
  igEnd()
  igPopID()
  result = true

proc filterBar() =
  var windowFlags: cint = ImGuiWindowFlags_NoDecoration or
    ImGuiWindowFlags_NoDocking or ImGuiWindowFlags_AlwaysAutoResize or
    ImGuiWindowFlags_NoSavedSettings or ImGuiWindowFlags_NoNav
  let viewport = igGetMainViewport()
  const Pad: float32 = 10
  let workPos = viewport.WorkPos
  let workSize = viewport.WorkSize
  let windowPos = ImVec2(
    x: if FilterbarPlace.Right in filterbarLocation:
      workPos.x + workSize.x - Pad
    else: workPos.x + Pad,
    y: if FilterbarPlace.Bottom in filterbarLocation:
      workPos.y + workSize.y - Pad
    else: workPos.y + Pad)
  let pivot = ImVec2(
    x: if FilterbarPlace.Right in filterbarLocation: 1 else: 0,
    y: if FilterbarPlace.Bottom in filterbarLocation: 1 else: 0)
  igSetNextWindowPos(windowPos, ImGuiCond_Always, pivot)
  igSetNextWindowViewport(viewport.ID)
  windowFlags = windowFlags or ImGuiWindowFlags_NoMove
  if igBegin("##SearchFilter", nil, windowFlags):
    var bak = ui2Filter
    ui2Filter = ""
    discard str("SEARCHFilter", bak)
    ui2Filter = bak
  igEnd()

proc tick*() =
  inc uiFrame
  ui2GlobalId = 0
  uiHue = 0
  let color = ImColor_HSV(float32(uiHue) / 7, 0.7, 0.7,
    1)
  ui2Hue32 = igGetColorU32_Vec4(color.Value)
  if uiDebug:
    if panel("Debug##Default", {}):
      discard panelEnd()
  # KIT's key_down/key_held macros are stubbed to 0, so the filter toolbar
  # can never be opened.
  if keyboard.down(F) != 0 and keyboard.held(LeftCtrl) != 0:
    uiFilterOpen = not uiFilterOpen
  if keyboard.down(Escape) != 0:
    uiFilterOpen = false
  if uiFilterOpen:
    filterBar()
  else:
    ui2Filter = ""

proc windowShown*(name: string): bool =
  if windowFlagsMap.hasKey(name):
    let p = windowFlagsMap.getOrDefault(name)
    if p != nil:
      result = Open in p[]
    else:
      result = false
  else:
    result = false

proc windowShow*(name: string; visible: bool): bool =
  if windowFlagsMap.hasKey(name):
    let p = windowFlagsMap.getOrDefault(name)
    if p != nil:
      if visible:
        p[].incl Open
      else:
        p[].excl Open
  result = visible

proc window*(label: string; flags: var set[UiFlag]): bool =
  var label = label
  windowFlagsMap[label] = addr flags
  var wopen = Open in flags
  if wopen:
    inc ui2GlobalId
    igPushID_Int(cint(ui2GlobalId))

    igSetNextWindowSize(ImVec2(x: 250, y: 375),
      ImGuiCond_FirstUseEver)

    # KIT tests UI2_OPEN here, so every open window is centered.
    if Center in flags:
      let center = ImGuiViewport_GetCenter(igGetMainViewport())
      igSetNextWindowPos(center, ImGuiCond_FirstUseEver,
        ImVec2(x: 0.5, y: 0.5))

    var igFlags: cint = 0
    if Menus in flags:
      igFlags = igFlags or ImGuiWindowFlags_MenuBar
    if Fullscreen in flags:
      igFlags = igFlags or ImGuiWindowFlags_NoDecoration
      igFlags = igFlags or ImGuiWindowFlags_NoMove or
        ImGuiWindowFlags_NoSavedSettings
      let viewport = igGetMainViewport()
      igSetNextWindowPos(viewport.WorkPos, ImGuiCond_Always,
        ImVec2(x: 0, y: 0))
      igSetNextWindowSize(viewport.WorkSize, ImGuiCond_Always)
    if Transparent in flags:
      igFlags = igFlags or ImGuiWindowFlags_NoDecoration
      igFlags = igFlags or ImGuiWindowFlags_NoBackground
      igFlags = igFlags or ImGuiWindowFlags_NoTitleBar
      igFlags = igFlags or ImGuiWindowFlags_NoFocusOnAppearing
      igFlags = igFlags or ImGuiWindowFlags_NoBringToFrontOnFocus

    discard igBegin(toCString(label), addr wopen, igFlags)
    igPushItemWidth(NegFltMin)
    if wopen:
      flags.incl Open
    else:
      flags.excl Open
    result = true
  else:
    result = false

proc windowEnd*(): bool =
  igEnd()
  igPopID()
  result = true

proc notify*(label, body: string): bool =
  var kind = NotifyKind.Info
  if strstri(label, "warn"):
    kind = Warning
  elif strstri(label, "err") or strstri(label, "fail"):
    kind = Error
  elif strstri(label, "succ") or strstri(label, "complet"):
    kind = Success
  elif strstri(label, "random"):
    let kinds: array[4, NotifyKind] = [Warning, Error, Info, Success]
    kind = kinds[rand(3)]
  let timeout: float64 = if kind == Success or kind == Info: 3 else: -1
  var label = label
  var body = body
  igNotify(cchar(ord(kind)), timeout, toCString(label), toCString(body))
  result = true

proc tray*(): bool =
  uiTrayGlobal = currentWindowStackSize() <= 1
  let shown = if uiTrayGlobal: igBeginMainMenuBar() else: igBeginMenuBar()
  result = shown

proc trayEnd*(): bool =
  if uiTrayGlobal:
    igEndMainMenuBar()
  else:
    igEndMenuBar()
  result = true

proc menu*(label: string): bool =
  var label = label
  let shown = igBeginMenu(toCString(label), true)
  result = shown

proc menuEnd*(): bool =
  igEndMenu()
  result = true

proc caseItem*(label: string; disabled: bool): bool =
  var label = label
  let enabled = not disabled
  let selected = false
  result = igMenuItemEx(toCString(label), nil, nil, selected, enabled)

proc labelWidget(label: string): bool =
  if label1Of2(label):
    igDummy(ImVec2(x: 1, y: 1))
    result = label2Of2(true)
  else:
    result = false

proc label*(label: string): bool =
  result = labelWidget(label)

proc label2*(label, text: string): bool =
  if label1Of2(label):
    var text = text
    igText("%s", toCString(text))
    result = label2Of2(true)
  else:
    result = false

proc str*(label: string; value: var string): bool =
  if label1Of2(label):
    let n = value.len + 1
    let raw = allocCBuffer(n)
    if value.len > 0:
      copyMem(cast[pointer](raw), cast[pointer](readRawData(value)),
        value.len)
    let rawPtr = cast[pointer](raw)
    var user = InputTextUser(str: rawPtr)
    var label = label
    let changed = igInputText(toCString(label), cast[ptr cchar](raw),
      csize_t(n),
      ImGuiInputTextFlags_CallbackCharFilter or
        ImGuiInputTextFlags_CallbackResize,
      inputTextCallback, cast[nil pointer](addr user))
    value = $cast[cstring](user.str)
    dealloc(user.str)
    result = label2Of2(changed)
  else:
    result = false

proc text*(label: string; lines: int; value: var string): bool =
  if label1Of2(label):
    let n = value.len + 1
    let raw = allocCBuffer(n)
    if value.len > 0:
      copyMem(cast[pointer](raw), cast[pointer](readRawData(value)),
        value.len)
    let rawPtr = cast[pointer](raw)
    var user = InputTextUser(str: rawPtr)
    var label = label
    let effectiveLines = if lines == 0: 1 else: lines
    let size = ImVec2(x: -1,
      y: float32(textLineHeight()) * float32(effectiveLines))
    let changed = igInputTextMultiline(toCString(label),
      cast[ptr cchar](raw), csize_t(n), size,
      ImGuiInputTextFlags_CallbackCharFilter or
        ImGuiInputTextFlags_CallbackResize,
      inputTextCallback, cast[nil pointer](addr user))
    value = $cast[cstring](user.str)
    dealloc(user.str)
    result = label2Of2(changed)
  else:
    result = false

proc buffer*(label: string; value: var string; maxLen: int): bool =
  ## An input field for at most `maxLen - 1` characters (ImGui edits a
  ## fixed buffer of `maxLen` bytes).
  if label1Of2(label):
    let n = if maxLen > 0: maxLen else: 1
    let raw = allocCBuffer(n)
    let copyLen = min(value.len, n - 1)
    if copyLen > 0:
      copyMem(cast[pointer](raw), cast[pointer](readRawData(value)),
        copyLen)
    let changed = igInputText("##", cast[ptr cchar](raw), csize_t(n), 0,
      nil, nil)
    value = $cast[cstring](cast[pointer](raw))
    dealloc(cast[pointer](raw))
    result = label2Of2(changed)
  else:
    result = false

proc integer*(label: string; value: var int): bool =
  if label1Of2(label):
    var v = cint(value)
    let changed = igDragScalarN("##", ImGuiDataType_S32,
      cast[pointer](addr v), 1, 1, nil, nil, nil, 0)
    value = int(v)
    result = label2Of2(changed)
  else:
    result = false

proc int2*(label: string; value: var array[2, int]): bool =
  if label1Of2(label):
    var tmp: array[2, cint] = [cint(value[0]), cint(value[1])]
    let changed = igDragScalarN("##", ImGuiDataType_S32,
      cast[pointer](addr tmp[0]), 2, 1, nil, nil, nil, 0)
    value[0] = int(tmp[0])
    value[1] = int(tmp[1])
    result = label2Of2(changed)
  else:
    result = false

proc int3*(label: string; value: var array[3, int]): bool =
  if label1Of2(label):
    var tmp: array[3, cint] = [cint(value[0]), cint(value[1]),
      cint(value[2])]
    let changed = igDragScalarN("##", ImGuiDataType_S32,
      cast[pointer](addr tmp[0]), 3, 1, nil, nil, nil, 0)
    value[0] = int(tmp[0])
    value[1] = int(tmp[1])
    value[2] = int(tmp[2])
    result = label2Of2(changed)
  else:
    result = false

proc unsigned*(label: string; value: var uint32): bool =
  if label1Of2(label):
    let changed = igDragScalarN("##", ImGuiDataType_U32,
      cast[pointer](addr value), 1, 1, nil, nil, nil, 0)
    result = label2Of2(changed)
  else:
    result = false

proc unsigned2*(label: string; value: var array[2, uint32]): bool =
  if label1Of2(label):
    let changed = igDragScalarN("##", ImGuiDataType_U32,
      cast[pointer](addr value[0]), 2, 1, nil, nil, nil, 0)
    result = label2Of2(changed)
  else:
    result = false

proc unsigned3*(label: string; value: var array[3, uint32]): bool =
  if label1Of2(label):
    let changed = igDragScalarN("##", ImGuiDataType_U32,
      cast[pointer](addr value[0]), 3, 1, nil, nil, nil, 0)
    result = label2Of2(changed)
  else:
    result = false

proc boolean*(label: string; b: var bool): bool =
  if label1Of2(label):
    let checked = igCheckbox("##", addr b)
    result = label2Of2(checked)
  else:
    result = false

proc percent*(label: string; pct: float32): bool =
  if pct != pct:
    if label1Of2(label):
      igProgressBar(float32(-igGetTime()), ImVec2(x: -1, y: 0),
        nil)
      result = label2Of2(false)
    else:
      result = false
  elif pct > 100:
    result = percent(label, pct / 1000)
  elif pct > 1:
    result = percent(label, pct / 100)
  else:
    if label1Of2(label):
      igProgressBar(pct, ImVec2(x: -1, y: 0), nil)
      result = label2Of2(false)
    else:
      result = false

proc floating*(label: string; value: var float32): bool =
  if label1Of2(label):
    let changed = igDragFloat("##", addr value, 0.005, 0, 0,
      "%.3f", 0)
    result = label2Of2(changed)
  else:
    result = false

proc float2*(label: string; value: var array[2, float32]): bool =
  if label1Of2(label):
    let changed = igDragFloat2("##", addr value[0], 0.005, 0,
      0, "%.3f", 0)
    result = label2Of2(changed)
  else:
    result = false

proc float3*(label: string; value: var array[3, float32]): bool =
  if label1Of2(label):
    let changed = igDragFloat3("##", addr value[0], 0.005, 0,
      0, "%.3f", 0)
    result = label2Of2(changed)
  else:
    result = false

proc float4*(label: string; value: var array[4, float32]): bool =
  if label1Of2(label):
    let changed = igDragFloat4("##", addr value[0], 0.005, 0,
      0, "%.3f", 0)
    result = label2Of2(changed)
  else:
    result = false

proc ivec2*(label: string; value: var array[2, int]): bool =
  var tmp: array[2, uint32] = [cast[uint32](int32(value[0])),
    cast[uint32](int32(value[1]))]
  result = unsigned2(label, tmp)
  value[0] = int(cast[int32](tmp[0]))
  value[1] = int(cast[int32](tmp[1]))

proc ivec3*(label: string; value: var array[3, int]): bool =
  var tmp: array[3, uint32] = [cast[uint32](int32(value[0])),
    cast[uint32](int32(value[1])), cast[uint32](int32(value[2]))]
  result = unsigned3(label, tmp)
  value[0] = int(cast[int32](tmp[0]))
  value[1] = int(cast[int32](tmp[1]))
  value[2] = int(cast[int32](tmp[2]))

proc vec2*(label: string; value: var array[2, float32]): bool =
  result = float2(label, value)

proc vec3*(label: string; value: var array[3, float32]): bool =
  result = float3(label, value)

proc vec4*(label: string; value: var array[4, float32]): bool =
  result = float4(label, value)

proc mat33*(label: string; m: var array[9, float32]): bool =
  # KIT ORs the label's 1 into changed, so the matrix widgets always return 1.
  discard labelWidget(label)
  var changed = false
  var row: array[3, float32] = [m[0], m[1], m[2]]
  changed = changed or float3("[0,1,2]", row)
  m[0] = row[0]; m[1] = row[1]; m[2] = row[2]
  row = [m[3], m[4], m[5]]
  changed = changed or float3("[3,4,5]", row)
  m[3] = row[0]; m[4] = row[1]; m[5] = row[2]
  row = [m[6], m[7], m[8]]
  changed = changed or float3("[6,7,8]", row)
  m[6] = row[0]; m[7] = row[1]; m[8] = row[2]
  result = changed

proc mat34*(label: string; m: var array[12, float32]): bool =
  # KIT ORs the label's 1 into changed, so the matrix widgets always return 1.
  discard labelWidget(label)
  var changed = false
  var row: array[4, float32] = [m[0], m[1], m[2], m[3]]
  changed = changed or float4("[0,1,2,3]", row)
  m[0] = row[0]; m[1] = row[1]; m[2] = row[2]; m[3] = row[3]
  row = [m[4], m[5], m[6], m[7]]
  changed = changed or float4("[4,5,6,7]", row)
  m[4] = row[0]; m[5] = row[1]; m[6] = row[2]; m[7] = row[3]
  row = [m[8], m[9], m[10], m[11]]
  changed = changed or float4("[8,9,A,B]", row)
  m[8] = row[0]; m[9] = row[1]; m[10] = row[2]; m[11] = row[3]
  result = changed

proc mat44*(label: string; m: var array[16, float32]): bool =
  # KIT ORs the label's 1 into changed, so the matrix widgets always return 1.
  discard labelWidget(label)
  var changed = false
  var row: array[4, float32] = [m[0], m[1], m[2], m[3]]
  changed = changed or float4("[0,1,2,3]", row)
  m[0] = row[0]; m[1] = row[1]; m[2] = row[2]; m[3] = row[3]
  row = [m[4], m[5], m[6], m[7]]
  changed = changed or float4("[4,5,6,7]", row)
  m[4] = row[0]; m[5] = row[1]; m[6] = row[2]; m[7] = row[3]
  row = [m[8], m[9], m[10], m[11]]
  changed = changed or float4("[8,9,A,B]", row)
  m[8] = row[0]; m[9] = row[1]; m[10] = row[2]; m[11] = row[3]
  row = [m[12], m[13], m[14], m[15]]
  changed = changed or float4("[C,D,E,F]", row)
  m[12] = row[0]; m[13] = row[1]; m[14] = row[2]; m[15] = row[3]
  result = changed

proc color3f*(label: string; color: var array[3, float32]): bool =
  if label1Of2(label):
    let changed = igColorEdit3("##", addr color[0],
      ImGuiColorEditFlags_Float)
    result = label2Of2(changed)
  else:
    result = false

proc color3*(label: string; color32: var uint32): bool =
  var c = igColorConvertU32ToFloat4(color32)
  var rgb: array[3, float32] = [c.x, c.y, c.z]
  let touched = color3f(label, rgb)
  if touched:
    c.x = rgb[0]; c.y = rgb[1]; c.z = rgb[2]
    color32 = igColorConvertFloat4ToU32(c)
  result = touched

proc color4f*(label: string; color: var array[4, float32]): bool =
  if label1Of2(label):
    let flags = ImGuiColorEditFlags_Float or
      ImGuiColorEditFlags_AlphaPreviewHalf or ImGuiColorEditFlags_AlphaBar
    let changed = igColorEdit4("##", addr color[0], flags)
    result = label2Of2(changed)
  else:
    result = false

proc color4*(label: string; color32: var uint32): bool =
  var c = igColorConvertU32ToFloat4(color32)
  var rgba: array[4, float32] = [c.x, c.y, c.z, c.w]
  let touched = color4f(label, rgba)
  if touched:
    c.x = rgba[0]; c.y = rgba[1]; c.z = rgba[2]; c.w = rgba[3]
    color32 = igColorConvertFloat4ToU32(c)
  result = touched

proc button*(label: string): bool =
  inc ui2GlobalId
  igPushID_Int(cint(ui2GlobalId))
  result = button2(label, ImVec2(x: -1, y: 0))
  igPopID()

proc buttons*(labels: varargs[string]): int =
  if labels.len >= 16:
    kitdialog.fatal("ui2_buttons() capacity exceeded")
  inc ui2GlobalId
  igPushID_Int(cint(ui2GlobalId))
  var touched = 0
  if labels.len == 2 and labels[1] == "...":
    igSetNextItemAllowOverlap()
    if button2(labels[0], ImVec2(x: -1, y: 0)):
      touched = 1
    igSameLine(0, 0)
    igSetCursorPosX(igGetCursorPosX() - 20)
    var lbl = labels[1]
    if igSmallButton(toCString(lbl)):
      touched = 2
  else:
    # KIT calls igColumns(0, "##", false) for zero labels, which aborts ImGui.
    if labels.len > 0:
      igColumns(cint(labels.len), "##", false)
      var i = 0
      while i < labels.len:
        if button2(labels[i], ImVec2(x: -1, y: 0)):
          touched = i + 1
        igNextColumn()
        inc i
      igColumns(1, "", false)
  igPopID()
  result = touched

proc toolbar*(label: string; labels: varargs[string]): int =
  if not label1Of2(label):
    result = 0
  else:
    if labels.len >= 16:
      kitdialog.fatal("ui2_toolbar() capacity exceeded")
    igPushStyleVar_Float(ImGuiStyleVar_FrameRounding, 0)
    var icon = 0
    for i in 0 ..< labels.len:
      if button2(labels[i], ImVec2(x: 0, y: 0)):
        icon = i + 1
      if i < labels.len - 1:
        igSameLine(0, 0)
    igPopStyleVar(1)
    result = label2Of2(icon)

proc radio*(label: string; selected: var int; labels: varargs[string]): int =
  if not label1Of2(label):
    result = 0
  else:
    if labels.len >= 16:
      kitdialog.fatal("ui2_radio() capacity exceeded")
    igPushStyleVar_Float(ImGuiStyleVar_FrameRounding, 0)
    var icon = 0
    for i in 0 ..< labels.len:
      let highlighted = i == selected
      if highlighted:
        igPushStyleColor_Vec4(ImGuiCol_Button,
          igGetStyleColorVec4(ImGuiCol_ButtonActive)[])
      if button2(labels[i], ImVec2(x: 0, y: 0)):
        icon = i + 1
        selected = i
      if highlighted:
        igPopStyleColor(1)
      if i < labels.len - 1:
        igSameLine(0, 0)
    igPopStyleVar(1)
    result = label2Of2(icon)

proc dialog*(label: string; text: string; choices: int): int =
  var selected = 0
  var label = label
  if button2(label, ImVec2(x: -1, y: 0)):
    igOpenPopup_Str(toCString(label), 0)
  if igBeginPopupModal(toCString(label), nil, 0):
    var text = text
    igText("%s", toCString(text))
    if choices > 0:
      let n = if choices > 3: 3 else: choices
      if n >= 3:
        selected = buttons("OK", "Cancel", "Retry")
      elif n == 2:
        selected = buttons("OK", "Cancel")
      else:
        selected = buttons("OK")
      if selected != 0:
        igCloseCurrentPopup()
    else:
      if button2("Close", ImVec2(x: 0, y: 0)):
        selected = 1
        igCloseCurrentPopup()
    igEndPopup()
  result = selected

proc alert*(message: string; open: var AlertState): AlertState =
  if open == Pending:
    igOpenPopup_Str("Alert", 0)
    open = Open
  if igBeginPopupModal("Alert", nil, 0):
    var message = message
    igText("%s", toCString(message))
    let selected = buttons("OK")
    if selected != 0:
      igCloseCurrentPopup()
      open = Closed
    igEndPopup()
  result = open

proc bitmaskImpl(label: string; numbits: int; value: var uint64): int =
  var displayLabel = label
  if numbits == 8:
    displayLabel = &(label, " (",
      toLowerAscii(toHex(BiggestInt(value), 2)), ")")
  elif numbits == 16:
    displayLabel = &(label, " (",
      toLowerAscii(toHex(BiggestInt(value), 4)), ")")
  elif numbits == 32:
    displayLabel = &(label, " (",
      toLowerAscii(toHex(BiggestInt(value), 8)), ")")
  elif numbits == 64:
    displayLabel = &(label, " (",
      toLowerAscii(toHex(BiggestInt(value), 16)), ")")
  if not label1Of2(displayLabel):
    result = 0
  else:
    let style = igGetStyle()
    let restoreX = style.FramePadding.x
    if numbits > 8:
      style.FramePadding.x = 0
    # KIT UB: numbits > 64 overflows KIT's uintptr_t copy and shifts; treat
    # bits outside 0..63 as unset.
    var touched = 0
    var i = 0
    while i < numbits:
      let j = when defined(bigEndian): numbits - 1 - i else: i
      if i > 0:
        igSameLine(0, 0)
      igPushID_Int(cint(i))
      let bitMask = if j >= 0 and j < 64: 1'u64 shl uint64(j)
        else: 0
      var bitText = if (value and bitMask) != 0: "1" else: "0"
      if igSmallButton(toCString(bitText)):
        touched = i + 1
        value = value xor bitMask
      if igIsItemHovered(0):
        var tip = &("Bit ", j)
        igSetTooltip("%s", toCString(tip))
      igPopID()
      inc i
    style.FramePadding.x = restoreX
    result = label2Of2(touched)

proc bitmask*(label: string; numbits: int; bits: var uint8): int =
  var value: uint64 = uint64(bits)
  result = bitmaskImpl(label, numbits, value)
  bits = uint8(value and 0xFF)

proc bitmask*(label: string; numbits: int; bits: var uint16): int =
  var value: uint64 = uint64(bits)
  result = bitmaskImpl(label, numbits, value)
  bits = uint16(value and 0xFFFF)

proc bitmask*(label: string; numbits: int; bits: var uint32): int =
  var value: uint64 = uint64(bits)
  result = bitmaskImpl(label, numbits, value)
  bits = uint32(value and 0xFFFFFFFF'u64)

proc bitmask*(label: string; numbits: int; bits: var uint64): int =
  result = bitmaskImpl(label, numbits, bits)

proc list*(label: string; selected: var int; items: openArray[string]): bool =
  igPushStyleColor_Vec4(ImGuiCol_Header,
    igGetStyleColorVec4(ImGuiCol_ButtonActive)[])
  let height = if items.len > 4: 4 else: items.len
  var resultVal = false
  if label1Of2(label):
    var sel = cint(selected)
    var itemBufs = newSeq[string](items.len)
    let allocCount = if items.len > 0: items.len * sizeof(cstring)
      else: sizeof(cstring)
    let raw = allocCBuffer(allocCount)
    let rawArray = cast[ptr UncheckedArray[cstring]](cast[pointer](raw))
    for i in 0 ..< items.len:
      itemBufs[i] = items[i]
      rawArray[i] = toCString(itemBufs[i])
    let changed = igListBox_Str_arr("##", addr sel,
      cast[nil pointer](rawArray), cint(items.len), cint(height))
    dealloc(cast[pointer](raw))
    selected = int(sel)
    resultVal = label2Of2(changed)
  igPopStyleColor(1)
  result = resultVal

proc separator*(label: string): bool =
  uiHue = (uiHue + 1) mod 7
  let color = ImColor_HSV(float32(uiHue) / 7, 0.7, 0.7,
    1)
  ui2Hue32 = igGetColorU32_Vec4(color.Value)
  if label.len > 0 and ui2Filter.len > 0 and not strstri(label, ui2Filter):
    result = false
  else:
    let font = uiFontHandle(1)
    if font != nil:
      igPushFont(font, 0)
    var label = label
    igSeparatorText(toCString(label))
    if font != nil:
      igPopFont()
    result = false

proc section*(label: string): bool =
  uiHue = (uiHue + 1) mod 7
  let color = ImColor_HSV(float32(uiHue) / 7, 0.7, 0.7,
    1)
  ui2Hue32 = igGetColorU32_Vec4(color.Value)
  inc ui2GlobalId
  igPushID_Int(cint(ui2GlobalId))
  var label = label
  let ret = igCollapsingHeader_TreeNodeFlags(toCString(label), 0)
  igPopID()
  result = ret

proc enable*(on: bool): bool =
  if on != uiIsEnabled:
    if on:
      igEndDisabled()
    else:
      igBeginDisabled(true)
  uiIsEnabled = on
  result = true

proc enabled*(): bool =
  result = uiIsEnabled

proc hide*(hidden: bool): bool =
  uiIsHidden = hidden
  result = true

proc hidden*(): bool =
  result = uiIsHidden

proc hovered*(): bool =
  result = igIsAnyItemHovered() or isAnyWindowHovered()

proc active*(): bool =
  result = hovered() or igIsAnyItemActive()

proc slider*(label: string; value: var float32): bool =
  if label1Of2(label):
    let changed = igSliderFloat("##", addr value, 0, 1, "%.2f",
      Ui2SliderFlags)
    result = label2Of2(changed)
  else:
    result = false

proc slider2*(label: string; pct: var float32; caption: string): bool =
  if not label1Of2(label):
    result = false
  else:
    igGetIO_Nil().ConfigWindowsMoveFromTitleBarOnly = true
    let area = igGetContentRegionAvail()
    var ret = false
    var caption = caption
    igProgressBar(pct, ImVec2(x: -1, y: 0), toCString(caption))
    if igIsItemHovered(0) and mouse.held(Left) != 0:
      let click = igGetMousePos()
      let src = igGetItemRectMin()
      pct = (click.x - src.x) / (area.x - 2)
      if pct < 0:
        pct = 0
      elif pct > 1:
        pct = 1
      ret = true
    result = label2Of2(ret)

proc link*(label: string; url: string): bool =
  var label = label
  var url = url
  if label1Of2(label):
    # KIT passes url as both the link label and the target, ignoring label.
    discard igTextLinkOpenURL(toCString(label), toCString(url))
    result = label2Of2(false)
  else:
    result = false

proc collapse*(label, id: string): bool =
  if not label1Of2(""):
    result = false
  else:
    igIndent(12)
    var id = id
    var label = label
    let ret = igTreeNodeEx_StrStr(toCString(id),
      ImGuiTreeNodeFlags_CollapsingHeader, "%s", toCString(label))
    igIndent(-12)
    if ret:
      igIndent(4)
    result = label2Of2(ret)

proc collapseEnd*(): bool =
  igIndent(-4)
  result = false

proc demo*(doWindows: bool): int =
  result = 0
  if panel("UI", {Menus}):
    if tray():
      if menu("File"):
        discard caseItem("Some menu item", false)
        discard menuEnd()
      discard trayEnd()
    discard separator("Labels")
    discard label("my label")
    let buildDate = $KitNotify_BuildDate()
    let buildTime = $KitNotify_BuildTime()
    discard label("my label with tooltip@built on " & buildDate & " " &
      buildTime)
    discard link("my link", "https://google.com")
    discard separator("Types")
    if boolean("my bool", demoBoolean):
      writeLine(stdout, "bool changed")
    if integer("my int", demoInteger):
      writeLine(stdout, "int changed")
    if floating("my float", demoFloating):
      writeLine(stdout, "float changed")
    discard separator("Strings")
    if buffer("my buffer", demoBuffer, 64):
      writeLine(stdout, "buffer changed")
    if str("my string", demoString):
      writeLine(stdout, "string changed")
    if text("my text", 3, demoText):
      writeLine(stdout, "text changed")
    discard separator("Lists")
    if toolbar("my toolbar", "STAR", "STAR_HALF", "BOOKMARK",
        "BOOKMARK_STAR") != 0:
      writeLine(stdout, "toolbar changed")
    if radio("my radio", demoRadio, "Radio1", "Radio2", "Radio3") != 0:
      writeLine(stdout, "radio changed")
    let itemList = ["one", "two", "three"]
    if list("my list", demoItem, itemList):
      writeLine(stdout, "list changed")
    discard separator("Sliders")
    if slider("my slider", demoSlider):
      writeLine(stdout, "slider changed")
    if slider2("my slider 2", demoSlider2,
        formatFloat(float64(demoSlider2), ffDecimal, 2)):
      writeLine(stdout, "slider2 changed")
    discard percent("my bar %", demoSlider2)
    discard percent("my bar INF", float32(NaN))
    if doWindows:
      discard separator("Windows")
      let show = buttons("Container", "SubPanel", "SubRender")
      if show == 1:
        demoWindow1 = {Open}
      if show == 2:
        demoWindow2 = {Open}
      if show == 3:
        demoWindow3 = {Open}
    discard separator("Vectors")
    if float2("my float2", demoFloat2):
      writeLine(stdout, "float2 changed")
    if float3("my float3", demoFloat3):
      writeLine(stdout, "float3 changed")
    if float4("my float4", demoFloat4):
      writeLine(stdout, "float4 changed")
    discard separator("Colors")
    if color3("my color3", demoRgb):
      writeLine(stdout, "color3 changed")
    if color4("my color4@this is a tooltip", demoRgba):
      writeLine(stdout, "color4 changed")
    if color3f("my color3f", demoRgbF):
      writeLine(stdout, "color3f changed")
    if color4f("my color4f@this is a tooltip", demoRgbaF):
      writeLine(stdout, "color4f changed")
    discard separator("Others")
    if bitmask("my bitmask", 8, demoBitmask) != 0:
      writeLine(stdout, &("bitmask changed ",
        toLowerAscii(toHex(BiggestInt(demoBitmask), 2))))
    discard separator("Buttons")
    let selected = dialog("my dialog",
      "kits/kit.ui/kit.ui2.h\n" & buildDate &
        "\nPublic Domain.\nPress YES to display an alert.", 2)
    demoShowAlert = AlertState(selected)
    discard alert("Button was pressed", demoShowAlert)
    if button("my toggle"):
      demoDisableAll = not demoDisableAll
    if demoDisableAll:
      discard enable(false)
    if button("my toast"):
      let toastTitle = &("My random toast (", rand(2147483647), ")")
      inc demoHits
      let toastBody = &("This is notification #", demoHits)
      discard notify(toastTitle, toastBody)
    if buttons("yes", "no") != 0:
      writeLine(stdout, "button2 clicked")
    if buttons("yes", "no", "maybe") != 0:
      writeLine(stdout, "button3 clicked")
    if demoDisableAll:
      discard enable(true)
    discard panelEnd()

  if doWindows:
    # KIT passes ui2_string's strlen+1 allocation as a 64-byte buffer to
    # ui2_buffer; the Nim string mapping uses a full maxLen buffer.
    if window("Container demo", demoWindow1):
      discard label("label #1")
      discard boolean("my bool", demoBoolean)
      discard integer("my int", demoInteger)
      discard floating("my float", demoFloating)
      discard buffer("my string", demoString, 64)
      discard windowEnd()

    if window("SubPanel demo", demoWindow2):
      if panel("panel #2", {}):
        discard label("label #2")
        discard boolean("my bool", demoBoolean)
        discard integer("my int", demoInteger)
        discard floating("my float", demoFloating)
        discard buffer("my string", demoString, 64)
        discard panelEnd()
      discard windowEnd()

    if window("SubRender demo", demoWindow3):
      if panel("panel #3A", {}):
        discard boolean("my bool", demoBoolean)
        discard integer("my int", demoInteger)
        discard floating("my float", demoFloating)
        discard buffer("my string", demoString, 64)
        discard separator("")
        if slider("my slider", demoSlider):
          writeLine(stdout, "slider changed")
        if slider2("my slider 2", demoSlider2,
            formatFloat(float64(demoSlider2), ffDecimal, 2)):
          writeLine(stdout, "slider2 changed")
        discard panelEnd()
      if panel("panel #3B", {}):
        discard boolean("my bool", demoBoolean)
        discard integer("my int", demoInteger)
        discard floating("my float", demoFloating)
        discard buffer("my string", demoString, 64)
        discard separator("")
        if slider("my slider", demoSlider):
          writeLine(stdout, "slider changed")
        if slider2("my slider 2", demoSlider2,
            formatFloat(float64(demoSlider2), ffDecimal, 2)):
          writeLine(stdout, "slider2 changed")
        discard panelEnd()
      discard windowEnd()
