## KIT's immediate-mode ui widgets over Dear ImGui (`kit.ui2.h` and the
## `kit.ui.igextra.h` helpers they reach). `ui2_` becomes `ui.`.

{.feature: "assumeSync".}

import std/[math, random, strutils, syncio, tables]
import kit/ffi/cimgui
import kit/imgui
import kit/os

const
  UiOpen* = 1
  UiMenus* = 2
  UiTransparent* = 8
  UiFullscreen* = 16

  UiCenter = 4
  NegFltMin = -1.1754943508222875e-38'f32
  Ui2SliderFlags = 0'i32

type
  InputTextUser = object
    str: pointer

proc allocCBuffer(n: int): ptr UncheckedArray[char] =
  let raw = alloc0(n)
  if raw == nil:
    os.die("!Error: no memory enough.")
  else:
    result = cast[ptr UncheckedArray[char]](raw)

var uiFrame: uint64 = 0'u64
var uiDebug = 1
var uiHue = 0
var ui2GlobalId = 0
var ui2Filter = ""
var uiFilterOpen = false
var filterbarLocation = 1
var ui2Hue32: uint32 = 0'u32
var uiTrayGlobal = 1
var uiIsEnabled = 1
var uiIsHidden = 0

var uiLabelUseColor = false
var uiLabelHovered = false
var uiLabelMin: ImVec2 = ImVec2(x: 0.0'f32, y: 0.0'f32)
var uiLabelMax: ImVec2 = ImVec2(x: 0.0'f32, y: 0.0'f32)
var uiLabelRestore: float32 = 0.0'f32

var panelSet: Table[string, int] = initTable[string, int]()
var panelItems = 0
var windowFlagsMap: Table[string, nil ptr int] =
  initTable[string, nil ptr int]()

var demoInteger = 42
var demoBoolean = true
var demoFloating = 3.14159'f32
var demoFloat2: array[2, float32] = [1.0'f32, 2.0'f32]
var demoFloat3: array[3, float32] = [1.0'f32, 2.0'f32, 3.0'f32]
var demoFloat4: array[4, float32] = [1.0'f32, 2.0'f32, 3.0'f32, 4.0'f32]
var demoRgbF: array[3, float32] = [0.84'f32, 0.67'f32, 0.17'f32]
var demoRgbaF: array[4, float32] = [0.67'f32, 0.90'f32, 0.12'f32, 0.5'f32]
var demoRgb: uint32 = 0x22446688'u32
var demoRgba: uint32 = 0x88664422'u32
var demoSlider = 0.5'f32
var demoSlider2 = 0.5'f32
var demoBuffer = "hello world 123"
var demoString = ""
var demoText = ""
var demoItem = 0
var demoBitmask: uint8 = 0x55'u8
var demoHits = 0
var demoWindow1 = 0
var demoWindow2 = 0
var demoWindow3 = 0
var demoDisableAll = 0
var demoRadio = 0
var demoShowAlert = 0

# KIT bug: kits/kit.ui/kit.h defines key_down(x), key_held(x) and mouse(b) as
# 0, so the filter toolbar never opens and slider2's drag test never fires.
func keyDown(x: int): bool =
  discard x
  result = false

func keyHeld(x: int): bool =
  discard x
  result = false

func mouseHeld(b: char): bool =
  discard b
  result = false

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
  result = int(igGetFontSize() + igGetStyle().FramePadding.y * 2.0'f32)

proc currentWindowStackSize(): int =
  result = int(igGetCurrentContext().CurrentWindowStack.Size)

proc isAnyWindowHovered(): bool =
  result = igIsWindowHovered(ImGuiHoveredFlags_AnyWindow)

proc textWithHoverColor(col: uint32; indentsOffon: ImVec2;
    textBegin: cstring) =
  let window = igGetCurrentWindow()
  if not window.SkipItems:
    let textEnd: nil cstring = nil
    let textPos = ImVec2(x: window.DC.CursorPos.x,
      y: window.DC.CursorPos.y + window.DC.CurrLineTextBaseOffset)
    let textSize = igCalcTextSize(textBegin, textEnd, false, -1.0'f32)
    var bb = ImRect(
      Min: ImVec2(x: textPos.x, y: textPos.y),
      Max: ImVec2(x: textPos.x + textSize.x, y: textPos.y + textSize.y))
    igItemSize_Vec2(textSize, 0.0'f32)
    if igItemAdd(bb, 0'u32, nil, 0'i32):
      let hovered = igIsItemHovered(0'i32)
      if hovered:
        igPushStyleColor_U32(ImGuiCol_Text, col)
      let pos = ImVec2(
        x: bb.Min.x + (if hovered: indentsOffon.y else: indentsOffon.x),
        y: bb.Min.y)
      igRenderText(pos, textBegin, textEnd, false)
      if hovered:
        igPopStyleColor(1'i32)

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
        ImVec2(x: 0.0'f32, y: 0.0'f32), 0.0'f32):
      result = false
    else:
      discard igTableNextColumn()
      let tooltipAt = label.rfind('@')
      var text = label
      if tooltipAt >= 0:
        var copy = if tooltipAt > 0: substr(label, 0, tooltipAt - 1) else: ""
        copy.add " INFO"
        if copy.len > 511:
          copy.setLen(511)
        text = copy
      var textBuf = text
      let textPtr = toCString(textBuf)
      textWithHoverColor(
        igGetColorU32_Col(ImGuiCol_Text, 1.5'f32),
        ImVec2(x: 5.0'f32, y: 10.0'f32), textPtr)
      uiLabelHovered = igIsItemHovered(ImGuiHoveredFlags_AllowWhenDisabled)
      uiLabelMin = igGetItemRectMin()
      uiLabelMin.y -= 2.0'f32
      if tooltipAt >= 0 and uiLabelHovered:
        var tip = if tooltipAt + 1 < label.len:
          substr(label, tooltipAt + 1, label.len - 1)
        else:
          ""
        igSetTooltip("%s", toCString(tip))
      discard igTableNextColumn()
      igPushItemWidth(-1.0'f32)
      if not hasLabel:
        uiLabelRestore = tableFullRowBegin()
      result = true

proc label2Of2(rc: int): int =
  if uiLabelRestore != 0.0'f32:
    tableFullRowEnd(uiLabelRestore)
    uiLabelRestore = 0.0'f32
  igPopItemWidth()
  igEndTable()
  uiLabelMax = igGetItemRectMax()
  uiLabelMax.y += 1.0'f32
  let barWidth = if uiLabelHovered: 4.0'f32 else: 2.0'f32
  let fill = if uiLabelUseColor: ui2Hue32 else: 0'u32
  igRenderFrame(uiLabelMin,
    ImVec2(x: uiLabelMin.x + barWidth, y: uiLabelMax.y), fill, false, 0.0'f32)
  result = rc

proc button2(text: string; align: ImVec2): int =
  let at = text.find('@')
  if at < 0:
    var textBuf = text
    result = if igButton(toCString(textBuf), align): 1 else: 0
  else:
    var label = if at > 0: substr(text, 0, at - 1) else: ""
    if label.len > 255:
      label.setLen(255)
    var labelBuf = label
    result = if igButton(toCString(labelBuf), align): 1 else: 0
    if igIsItemHovered(ImGuiHoveredFlags_AllowWhenDisabled):
      var tip = if at + 1 < text.len: substr(text, at + 1, text.len - 1)
        else: ""
      # KIT bug: igButton2 passes tooltip text as the igSetTooltip format
      # string; use "%s" so user text is never interpreted as a format.
      igSetTooltip("%s", toCString(tip))

proc adjustNextPanel(label: string; flags: int): bool =
  if uiFrame <= 2'u64:
    result = false
  elif uiFrame == 3'u64 and (flags and UiOpen) != 0:
    result = false
  else:
    let counter = panelSet.getOrDefault(label, 0)
    let first = counter == 0
    panelSet[label] = counter + 1
    if first:
      let viewport = igGetMainViewport()
      let workPos = viewport.WorkPos
      let workSize = viewport.WorkSize
      let pivot = ImVec2(x: 0.0'f32, y: 0.0'f32)
      let hasMenubar = workPos.y != 0.0'f32
      if not hasMenubar:
        let style = igGetStyle()
        style.DisplayWindowPadding.y = 0.0'f32
        style.DisplaySafeAreaPadding.y = 0.0'f32
      let spacing = 16
      let pad = if hasMenubar: ImVec2(x: 2.0'f32, y: 5.0'f32)
        else: ImVec2(x: 0.0'f32, y: 0.0'f32)
      let windowPos = ImVec2(x: workPos.x + pad.x,
        y: workPos.y + pad.y + float32(spacing * panelItems))
      inc panelItems
      igSetNextWindowPos(windowPos, ImGuiCond_Once, pivot)
      igSetNextWindowSize(ImVec2(
        x: float32(float64(workSize.x) * 0.33'f64),
        y: workSize.y - windowPos.y + viewport.WorkPos.y), ImGuiCond_Once)
      igSetNextWindowViewport(viewport.ID)
      igSetNextWindowCollapsed((flags and UiOpen) == 0, ImGuiCond_Once)
    if (flags and UiCenter) != 0:
      let center = ImGuiViewport_GetCenter(igGetMainViewport())
      igSetNextWindowPos(center, ImGuiCond_FirstUseEver,
        ImVec2(x: 0.5'f32, y: 0.5'f32))
    result = true

proc panel*(label: string; flags: int): int =
  if not adjustNextPanel(label, flags):
    result = 0
  else:
    inc ui2GlobalId
    igPushID_Int(cint(ui2GlobalId))
    var igFlags: cint = ImGuiWindowFlags_NoDocking
    if (flags and UiMenus) != 0:
      igFlags = igFlags or ImGuiWindowFlags_MenuBar
    var labelBuf = label
    discard igBegin(toCString(labelBuf), nil, igFlags)
    igPushItemWidth(NegFltMin)
    result = 1

proc panelEnd*(): int =
  igEnd()
  igPopID()
  result = 1

proc filterBar() =
  var windowFlags: cint = ImGuiWindowFlags_NoDecoration or
    ImGuiWindowFlags_NoDocking or ImGuiWindowFlags_AlwaysAutoResize or
    ImGuiWindowFlags_NoSavedSettings or ImGuiWindowFlags_NoNav
  let viewport = igGetMainViewport()
  if filterbarLocation >= 0:
    const Pad = 10.0'f32
    let workPos = viewport.WorkPos
    let workSize = viewport.WorkSize
    let windowPos = ImVec2(
      x: if (filterbarLocation and 1) != 0: workPos.x + workSize.x - Pad
        else: workPos.x + Pad,
      y: if (filterbarLocation and 2) != 0: workPos.y + workSize.y - Pad
        else: workPos.y + Pad)
    let pivot = ImVec2(
      x: if (filterbarLocation and 1) != 0: 1.0'f32 else: 0.0'f32,
      y: if (filterbarLocation and 2) != 0: 1.0'f32 else: 0.0'f32)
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
  let color = ImColor_HSV(float32(uiHue) / 7.0'f32, 0.7'f32, 0.7'f32,
    1.0'f32)
  ui2Hue32 = igGetColorU32_Vec4(color.Value)
  if uiDebug != 0:
    if panel("Debug##Default", 0) != 0:
      discard panelEnd()
  # KIT bug: kits/kit.ui/kit.h stubs key_down/key_held to 0, so the filter
  # toolbar can never be opened.
  if keyDown(ord('f')) and keyHeld(0):
    uiFilterOpen = not uiFilterOpen
  if keyDown(0):
    uiFilterOpen = false
  if uiFilterOpen:
    filterBar()
  else:
    ui2Filter = ""

proc windowShown*(name: string): int =
  if windowFlagsMap.hasKey(name):
    let p = windowFlagsMap.getOrDefault(name)
    if p != nil:
      result = if (p[] and UiOpen) != 0: 1 else: 0
    else:
      result = 0
  else:
    result = 0

proc windowShow*(name: string; vis: int): int =
  if windowFlagsMap.hasKey(name):
    let p = windowFlagsMap.getOrDefault(name)
    if p != nil:
      if vis != 0:
        p[] = p[] or UiOpen
      else:
        p[] = p[] and not UiOpen
  result = if vis != 0: 1 else: 0

proc window*(label: string; flags: var int): int =
  windowFlagsMap[label] = addr flags
  var wopen = (flags and UiOpen) != 0
  if wopen:
    inc ui2GlobalId
    igPushID_Int(cint(ui2GlobalId))

    igSetNextWindowSize(ImVec2(x: 250.0'f32, y: 375.0'f32),
      ImGuiCond_FirstUseEver)

    # KIT bug: the center branch tests UI2_OPEN (always true here) where the
    # comment and flag table say UI2_CENTER, so every open window is centered.
    if (flags and UiOpen) != 0:
      let center = ImGuiViewport_GetCenter(igGetMainViewport())
      igSetNextWindowPos(center, ImGuiCond_FirstUseEver,
        ImVec2(x: 0.5'f32, y: 0.5'f32))

    var igFlags: cint = 0
    if (flags and UiMenus) != 0:
      igFlags = igFlags or ImGuiWindowFlags_MenuBar
    if (flags and UiFullscreen) != 0:
      igFlags = igFlags or ImGuiWindowFlags_NoDecoration
      igFlags = igFlags or ImGuiWindowFlags_NoMove or
        ImGuiWindowFlags_NoSavedSettings
      let viewport = igGetMainViewport()
      igSetNextWindowPos(viewport.WorkPos, ImGuiCond_Always,
        ImVec2(x: 0.0'f32, y: 0.0'f32))
      igSetNextWindowSize(viewport.WorkSize, ImGuiCond_Always)
    if (flags and UiTransparent) != 0:
      igFlags = igFlags or ImGuiWindowFlags_NoDecoration
      igFlags = igFlags or ImGuiWindowFlags_NoBackground
      igFlags = igFlags or ImGuiWindowFlags_NoTitleBar
      igFlags = igFlags or ImGuiWindowFlags_NoFocusOnAppearing
      igFlags = igFlags or ImGuiWindowFlags_NoBringToFrontOnFocus

    var labelBuf = label
    discard igBegin(toCString(labelBuf), addr wopen, igFlags)
    igPushItemWidth(NegFltMin)
    flags = (flags and not UiOpen) or (if wopen: UiOpen else: 0)
    result = 1
  else:
    result = 0

proc windowEnd*(): int =
  igEnd()
  igPopID()
  result = 1

proc notify*(label, body: string): int =
  var typ = ord('i')
  if strstri(label, "warn"):
    typ = ord('w')
  elif strstri(label, "err") or strstri(label, "fail"):
    typ = ord('e')
  elif strstri(label, "succ") or strstri(label, "complet"):
    typ = ord('k')
  elif strstri(label, "random"):
    typ = ord("weik"[rand(3)])
  let timeout = if typ == ord('k') or typ == ord('i'): 3.0'f64 else: -1.0'f64
  var labelBuf = label
  var bodyBuf = body
  igNotify(cchar(typ), timeout, toCString(labelBuf), toCString(bodyBuf))
  result = 1

proc tray*(): int =
  uiTrayGlobal = if currentWindowStackSize() <= 1: 1 else: 0
  let shown = if uiTrayGlobal != 0: igBeginMainMenuBar() else: igBeginMenuBar()
  result = if shown: 1 else: 0

proc trayEnd*(): int =
  if uiTrayGlobal != 0:
    igEndMainMenuBar()
  else:
    igEndMenuBar()
  result = 1

proc menu*(label: string): int =
  var labelBuf = label
  let shown = igBeginMenu(toCString(labelBuf), true)
  result = if shown: 1 else: 0

proc menuEnd*(): int =
  igEndMenu()
  result = 1

proc caseItem*(label: string; disabled: bool): int =
  var labelBuf = label
  let enabled = not disabled
  let selected = false
  let ret = igMenuItemEx(toCString(labelBuf), nil, nil, selected, enabled)
  result = if ret: 1 else: 0

proc labelWidget(label: string): int =
  if label1Of2(label):
    igDummy(ImVec2(x: 1.0'f32, y: 1.0'f32))
    result = label2Of2(1)
  else:
    result = 0

proc label*(label: string): int =
  result = labelWidget(label)

proc label2*(label, text: string): int =
  if label1Of2(label):
    var textBuf = text
    igText("%s", toCString(textBuf))
    result = label2Of2(1)
  else:
    result = 0

proc str*(label: string; value: var string): int =
  if label1Of2(label):
    let n = value.len + 1
    let raw = allocCBuffer(n)
    if value.len > 0:
      copyMem(cast[pointer](raw), cast[pointer](readRawData(value)),
        value.len)
    let rawPtr = cast[pointer](raw)
    var user = InputTextUser(str: rawPtr)
    var labelBuf = label
    let changed = igInputText(toCString(labelBuf), cast[ptr cchar](raw),
      csize_t(n),
      ImGuiInputTextFlags_CallbackCharFilter or
        ImGuiInputTextFlags_CallbackResize,
      inputTextCallback, cast[nil pointer](addr user))
    value = $cast[cstring](user.str)
    dealloc(user.str)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc text*(label: string; lines: int; value: var string): int =
  if label1Of2(label):
    let n = value.len + 1
    let raw = allocCBuffer(n)
    if value.len > 0:
      copyMem(cast[pointer](raw), cast[pointer](readRawData(value)),
        value.len)
    let rawPtr = cast[pointer](raw)
    var user = InputTextUser(str: rawPtr)
    var labelBuf = label
    let effectiveLines = if lines == 0: 1 else: lines
    let size = ImVec2(x: -1.0'f32,
      y: float32(textLineHeight()) * float32(effectiveLines))
    let changed = igInputTextMultiline(toCString(labelBuf),
      cast[ptr cchar](raw), csize_t(n), size,
      ImGuiInputTextFlags_CallbackCharFilter or
        ImGuiInputTextFlags_CallbackResize,
      inputTextCallback, cast[nil pointer](addr user))
    value = $cast[cstring](user.str)
    dealloc(user.str)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc buffer*(label: string; value: var string; buflen: int): int =
  if label1Of2(label):
    let n = if buflen > 0: buflen else: 1
    let raw = allocCBuffer(n)
    let copyLen = min(value.len, n - 1)
    if copyLen > 0:
      copyMem(cast[pointer](raw), cast[pointer](readRawData(value)),
        copyLen)
    let changed = igInputText("##", cast[ptr cchar](raw), csize_t(n), 0'i32,
      nil, nil)
    value = $cast[cstring](cast[pointer](raw))
    dealloc(cast[pointer](raw))
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc clampi*(label: string; value: var int; mini, maxi: int): int =
  if label1Of2(label):
    var v = cint(value)
    let changed = igSliderInt("##", addr v, cint(mini), cint(maxi), "%d",
      Ui2SliderFlags)
    value = int(v)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc clampf*(label: string; value: var float32; minf, maxf: float32): int =
  if label1Of2(label):
    let changed = igSliderFloat("##", addr value, minf, maxf, "%.3f",
      Ui2SliderFlags)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc integer*(label: string; value: var int): int =
  if label1Of2(label):
    var v = cint(value)
    let changed = igDragScalarN("##", ImGuiDataType_S32,
      cast[pointer](addr v), 1, 1.0'f32, nil, nil, nil, 0)
    value = int(v)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc int2*(label: string; value: var array[2, int]): int =
  if label1Of2(label):
    var tmp: array[2, cint] = [cint(value[0]), cint(value[1])]
    let changed = igDragScalarN("##", ImGuiDataType_S32,
      cast[pointer](addr tmp[0]), 2, 1.0'f32, nil, nil, nil, 0)
    value[0] = int(tmp[0])
    value[1] = int(tmp[1])
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc int3*(label: string; value: var array[3, int]): int =
  if label1Of2(label):
    var tmp: array[3, cint] = [cint(value[0]), cint(value[1]),
      cint(value[2])]
    let changed = igDragScalarN("##", ImGuiDataType_S32,
      cast[pointer](addr tmp[0]), 3, 1.0'f32, nil, nil, nil, 0)
    value[0] = int(tmp[0])
    value[1] = int(tmp[1])
    value[2] = int(tmp[2])
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc unsigned*(label: string; value: var uint32): int =
  if label1Of2(label):
    let changed = igDragScalarN("##", ImGuiDataType_U32,
      cast[pointer](addr value), 1, 1.0'f32, nil, nil, nil, 0)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc unsigned2*(label: string; value: var array[2, uint32]): int =
  if label1Of2(label):
    let changed = igDragScalarN("##", ImGuiDataType_U32,
      cast[pointer](addr value[0]), 2, 1.0'f32, nil, nil, nil, 0)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc unsigned3*(label: string; value: var array[3, uint32]): int =
  if label1Of2(label):
    let changed = igDragScalarN("##", ImGuiDataType_U32,
      cast[pointer](addr value[0]), 3, 1.0'f32, nil, nil, nil, 0)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc boolean*(label: string; b: var bool): int =
  if label1Of2(label):
    let checked = igCheckbox("##", addr b)
    let rc = if checked: 1 else: 0
    result = label2Of2(rc)
  else:
    result = 0

proc percent*(label: string; pct: float32): int =
  if pct != pct:
    if label1Of2(label):
      igProgressBar(float32(-igGetTime()), ImVec2(x: -1.0'f32, y: 0.0'f32),
        nil)
      result = label2Of2(0)
    else:
      result = 0
  elif pct > 100.0'f32:
    result = percent(label, pct / 1000.0'f32)
  elif pct > 1.0'f32:
    result = percent(label, pct / 100.0'f32)
  else:
    if label1Of2(label):
      igProgressBar(pct, ImVec2(x: -1.0'f32, y: 0.0'f32), nil)
      result = label2Of2(0)
    else:
      result = 0

proc floating*(label: string; value: var float32): int =
  if label1Of2(label):
    let changed = igDragFloat("##", addr value, 0.005'f32, 0.0'f32, 0.0'f32,
      "%.3f", 0)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc floatabs*(label: string; value: var float32): int =
  result = floating(label, value)
  if value < 0.0'f32:
    value = 0.0'f32

proc float2*(label: string; value: var array[2, float32]): int =
  if label1Of2(label):
    let changed = igDragFloat2("##", addr value[0], 0.005'f32, 0.0'f32,
      0.0'f32, "%.3f", 0)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc float3*(label: string; value: var array[3, float32]): int =
  if label1Of2(label):
    let changed = igDragFloat3("##", addr value[0], 0.005'f32, 0.0'f32,
      0.0'f32, "%.3f", 0)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc float4*(label: string; value: var array[4, float32]): int =
  if label1Of2(label):
    let changed = igDragFloat4("##", addr value[0], 0.005'f32, 0.0'f32,
      0.0'f32, "%.3f", 0)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc ivec2*(label: string; value: var array[2, int]): int =
  var tmp: array[2, uint32] = [cast[uint32](int32(value[0])),
    cast[uint32](int32(value[1]))]
  result = unsigned2(label, tmp)
  value[0] = int(cast[int32](tmp[0]))
  value[1] = int(cast[int32](tmp[1]))

proc ivec3*(label: string; value: var array[3, int]): int =
  var tmp: array[3, uint32] = [cast[uint32](int32(value[0])),
    cast[uint32](int32(value[1])), cast[uint32](int32(value[2]))]
  result = unsigned3(label, tmp)
  value[0] = int(cast[int32](tmp[0]))
  value[1] = int(cast[int32](tmp[1]))
  value[2] = int(cast[int32](tmp[2]))

proc vec2*(label: string; value: var array[2, float32]): int =
  result = float2(label, value)

proc vec3*(label: string; value: var array[3, float32]): int =
  result = float3(label, value)

proc vec4*(label: string; value: var array[4, float32]): int =
  result = float4(label, value)

proc mat33*(label: string; m: var array[9, float32]): int =
  # KIT bug: changed starts with ui2_label()'s result (always 1), so the
  # matrix widgets return 1 even when no field was edited.
  var changed = labelWidget(label)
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

proc mat34*(label: string; m: var array[12, float32]): int =
  var changed = labelWidget(label)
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

proc mat44*(label: string; m: var array[16, float32]): int =
  var changed = labelWidget(label)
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

proc color3f*(label: string; color: var array[3, float32]): int =
  if label1Of2(label):
    let changed = igColorEdit3("##", addr color[0],
      ImGuiColorEditFlags_Float)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc color3*(label: string; color32: var uint32): int =
  var c = igColorConvertU32ToFloat4(color32)
  var rgb: array[3, float32] = [c.x, c.y, c.z]
  let touched = color3f(label, rgb)
  if touched != 0:
    c.x = rgb[0]; c.y = rgb[1]; c.z = rgb[2]
    color32 = igColorConvertFloat4ToU32(c)
  result = touched

proc color4f*(label: string; color: var array[4, float32]): int =
  if label1Of2(label):
    let flags = ImGuiColorEditFlags_Float or
      ImGuiColorEditFlags_AlphaPreviewHalf or ImGuiColorEditFlags_AlphaBar
    let changed = igColorEdit4("##", addr color[0], flags)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc color4*(label: string; color32: var uint32): int =
  var c = igColorConvertU32ToFloat4(color32)
  var rgba: array[4, float32] = [c.x, c.y, c.z, c.w]
  let touched = color4f(label, rgba)
  if touched != 0:
    c.x = rgba[0]; c.y = rgba[1]; c.z = rgba[2]; c.w = rgba[3]
    color32 = igColorConvertFloat4ToU32(c)
  result = touched

proc button*(label: string): int =
  inc ui2GlobalId
  igPushID_Int(cint(ui2GlobalId))
  result = button2(label, ImVec2(x: -1.0'f32, y: 0.0'f32))
  igPopID()

proc buttons*(labels: varargs[string]): int =
  if labels.len >= 16:
    os.die("ui2_buttons() capacity exceeded")
  inc ui2GlobalId
  igPushID_Int(cint(ui2GlobalId))
  var touched = 0
  if labels.len == 2 and labels[1] == "...":
    igSetNextItemAllowOverlap()
    if button2(labels[0], ImVec2(x: -1.0'f32, y: 0.0'f32)) != 0:
      touched = 1
    igSameLine(0.0'f32, 0.0'f32)
    igSetCursorPosX(igGetCursorPosX() - 20.0'f32)
    var lbl = labels[1]
    if igSmallButton(toCString(lbl)):
      touched = 2
  else:
    # KIT bug: with zero labels KIT calls igColumns(0, "##", false), which
    # trips Dear ImGui's assertion `columns_count >= 1` and aborts.
    igColumns(cint(labels.len), "##", false)
    var i = 0
    while i < labels.len:
      if button2(labels[i], ImVec2(x: -1.0'f32, y: 0.0'f32)) != 0:
        touched = i + 1
      igNextColumn()
      inc i
    igColumns(1'i32, "", false)
  igPopID()
  result = touched

proc toolbar*(label: string; labels: varargs[string]): int =
  if not label1Of2(label):
    result = 0
  else:
    if labels.len >= 16:
      os.die("ui2_toolbar() capacity exceeded")
    igPushStyleVar_Float(ImGuiStyleVar_FrameRounding, 0.0'f32)
    var icon = 0
    for i in 0 ..< labels.len:
      if button2(labels[i], ImVec2(x: 0.0'f32, y: 0.0'f32)) != 0:
        icon = i + 1
      if i < labels.len - 1:
        igSameLine(0.0'f32, 0.0'f32)
    igPopStyleVar(1)
    result = label2Of2(icon)

proc radio*(label: string; selected: var int; labels: varargs[string]): int =
  if not label1Of2(label):
    result = 0
  else:
    if labels.len >= 16:
      os.die("ui2_radio() capacity exceeded")
    igPushStyleVar_Float(ImGuiStyleVar_FrameRounding, 0.0'f32)
    var icon = 0
    for i in 0 ..< labels.len:
      let highlighted = i == selected
      if highlighted:
        igPushStyleColor_Vec4(ImGuiCol_Button,
          igGetStyleColorVec4(ImGuiCol_ButtonActive)[])
      if button2(labels[i], ImVec2(x: 0.0'f32, y: 0.0'f32)) != 0:
        icon = i + 1
        selected = i
      if highlighted:
        igPopStyleColor(1)
      if i < labels.len - 1:
        igSameLine(0.0'f32, 0.0'f32)
    igPopStyleVar(1)
    result = label2Of2(icon)

proc dialog*(label: string; text: string; choices: int): int =
  var selected = 0
  var labelBuf = label
  let labelC = toCString(labelBuf)
  if button2(label, ImVec2(x: -1.0'f32, y: 0.0'f32)) != 0:
    igOpenPopup_Str(labelC, 0)
  if igBeginPopupModal(labelC, nil, 0):
    var textBuf = text
    igText("%s", toCString(textBuf))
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
      if button2("Close", ImVec2(x: 0.0'f32, y: 0.0'f32)) != 0:
        selected = 1
        igCloseCurrentPopup()
    igEndPopup()
  result = selected

proc alert*(message: string; open: var int): int =
  if open == 1:
    igOpenPopup_Str("Alert", 0)
    open = 2
  if igBeginPopupModal("Alert", nil, 0):
    var messageBuf = message
    igText("%s", toCString(messageBuf))
    let selected = buttons("OK")
    if selected != 0:
      igCloseCurrentPopup()
      open = 0
    igEndPopup()
  result = open

proc bitmask*(label: string; numbits: int; bits: pointer): int =
  var displayLabel = label
  let nbytes = numbits div 8
  if numbits == 8:
    let v = cast[ptr uint8](bits)[]
    displayLabel = &(label, " (",
      toLowerAscii(toHex(BiggestInt(v), 2)), ")")
  elif numbits == 16:
    let v = cast[ptr uint16](bits)[]
    displayLabel = &(label, " (",
      toLowerAscii(toHex(BiggestInt(v), 4)), ")")
  elif numbits == 32:
    let v = cast[ptr uint32](bits)[]
    displayLabel = &(label, " (",
      toLowerAscii(toHex(BiggestInt(v), 8)), ")")
  elif numbits == 64:
    let v = cast[ptr uint64](bits)[]
    displayLabel = &(label, " (",
      toLowerAscii(toHex(BiggestInt(v), 16)), ")")
  if not label1Of2(displayLabel):
    result = 0
  else:
    let style = igGetStyle()
    let restoreX = style.FramePadding.x
    if numbits > 8:
      style.FramePadding.x = 0.0'f32
    # KIT UB: numbits > 64 overflows KIT's uintptr_t copy and shifts; keep the
    # 64-bit accumulator and treat bits outside 0..63 as unset.
    var value: uint64 = 0'u64
    if nbytes > 0 and nbytes <= 8:
      copyMem(addr value, bits, nbytes)
    var touched = 0
    var i = 0
    while i < numbits:
      let j = when defined(bigEndian): numbits - 1 - i else: i
      if i > 0:
        igSameLine(0.0'f32, 0.0'f32)
      igPushID_Int(cint(i))
      let bitMask = if j >= 0 and j < 64: 1'u64 shl uint64(j)
        else: 0'u64
      let bitText = if (value and bitMask) != 0'u64: "1" else: "0"
      var bitBuf = bitText
      if igSmallButton(toCString(bitBuf)):
        touched = i + 1
        value = value xor bitMask
        if nbytes > 0 and nbytes <= 8:
          copyMem(bits, addr value, nbytes)
      if igIsItemHovered(0):
        var tip = &("Bit ", j)
        igSetTooltip("%s", toCString(tip))
      igPopID()
      inc i
    style.FramePadding.x = restoreX
    result = label2Of2(touched)

proc list*(label: string; selected: var int; items: openArray[string]): int =
  igPushStyleColor_Vec4(ImGuiCol_Header,
    igGetStyleColorVec4(ImGuiCol_ButtonActive)[])
  let height = if items.len > 4: 4 else: items.len
  var resultVal = 0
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
    resultVal = label2Of2(if changed: 1 else: 0)
  igPopStyleColor(1)
  result = resultVal

proc separator*(label: string): int =
  uiHue = (uiHue + 1) mod 7
  let color = ImColor_HSV(float32(uiHue) / 7.0'f32, 0.7'f32, 0.7'f32,
    1.0'f32)
  ui2Hue32 = igGetColorU32_Vec4(color.Value)
  if label.len > 0 and ui2Filter.len > 0 and not strstri(label, ui2Filter):
    result = 0
  else:
    let font = uiFontHandle(1)
    if font != nil:
      igPushFont(font, 0.0'f32)
    var labelBuf = label
    igSeparatorText(toCString(labelBuf))
    if font != nil:
      igPopFont()
    result = 0

proc section*(label: string): int =
  uiHue = (uiHue + 1) mod 7
  let color = ImColor_HSV(float32(uiHue) / 7.0'f32, 0.7'f32, 0.7'f32,
    1.0'f32)
  ui2Hue32 = igGetColorU32_Vec4(color.Value)
  inc ui2GlobalId
  igPushID_Int(cint(ui2GlobalId))
  var labelBuf = label
  let ret = igCollapsingHeader_TreeNodeFlags(toCString(labelBuf), 0)
  igPopID()
  result = if ret: 1 else: 0

proc enable*(on: bool): int =
  if on != (uiIsEnabled != 0):
    if on:
      igEndDisabled()
    else:
      igBeginDisabled(true)
  uiIsEnabled = if on: 1 else: 0
  result = 1

proc enabled*(): int =
  result = uiIsEnabled

proc hide*(hidden: bool): int =
  uiIsHidden = if hidden: 1 else: 0
  result = 1

proc hidden*(): int =
  result = uiIsHidden

proc hovered*(): int =
  if igIsAnyItemHovered() or isAnyWindowHovered():
    result = 1
  else:
    result = 0

proc active*(): int =
  if hovered() != 0 or igIsAnyItemActive():
    result = 1
  else:
    result = 0

proc slider*(label: string; value: var float32): int =
  if label1Of2(label):
    let changed = igSliderFloat("##", addr value, 0.0'f32, 1.0'f32, "%.2f",
      Ui2SliderFlags)
    result = label2Of2(if changed: 1 else: 0)
  else:
    result = 0

proc slider2*(label: string; pct: var float32; caption: string): int =
  if not label1Of2(label):
    result = 0
  else:
    igGetIO_Nil().ConfigWindowsMoveFromTitleBarOnly = true
    let area = igGetContentRegionAvail()
    var ret = 0
    var capBuf = caption
    igProgressBar(pct, ImVec2(x: -1.0'f32, y: 0.0'f32), toCString(capBuf))
    if igIsItemHovered(0) and mouseHeld('l'):
      let click = igGetMousePos()
      let src = igGetItemRectMin()
      pct = (click.x - src.x) / (area.x - 2.0'f32)
      if pct < 0.0'f32:
        pct = 0.0'f32
      elif pct > 1.0'f32:
        pct = 1.0'f32
      ret = 1
    result = label2Of2(ret)

proc link*(label: string; url: string): int =
  if label1Of2(label):
    var urlBuf = url
    let urlC = toCString(urlBuf)
    # KIT bug: ui2_link passes url as both the link label and the target,
    # ignoring label.
    discard igTextLinkOpenURL(urlC, urlC)
    result = label2Of2(0)
  else:
    result = 0

proc collapse*(label, id: string): int =
  if not label1Of2(""):
    result = 0
  else:
    igIndent(12.0'f32)
    var idBuf = id
    var labelBuf = label
    let ret = igTreeNodeEx_StrStr(toCString(idBuf),
      ImGuiTreeNodeFlags_CollapsingHeader, "%s", toCString(labelBuf))
    igIndent(-12.0'f32)
    if ret:
      igIndent(4.0'f32)
    result = label2Of2(if ret: 1 else: 0)

proc collapseEnd*(): int =
  igIndent(-4.0'f32)
  result = 0

proc demo*(doWindows: int): int =
  result = 0
  if panel("UI", UiMenus) != 0:
    if tray() != 0:
      if menu("File") != 0:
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
    if boolean("my bool", demoBoolean) != 0:
      writeLine(stdout, "bool changed")
    if integer("my int", demoInteger) != 0:
      writeLine(stdout, "int changed")
    if floating("my float", demoFloating) != 0:
      writeLine(stdout, "float changed")
    discard separator("Strings")
    if buffer("my buffer", demoBuffer, 64) != 0:
      writeLine(stdout, "buffer changed")
    if str("my string", demoString) != 0:
      writeLine(stdout, "string changed")
    if text("my text", 3, demoText) != 0:
      writeLine(stdout, "text changed")
    discard separator("Lists")
    if toolbar("my toolbar", "STAR", "STAR_HALF", "BOOKMARK",
        "BOOKMARK_STAR") != 0:
      writeLine(stdout, "toolbar changed")
    if radio("my radio", demoRadio, "Radio1", "Radio2", "Radio3") != 0:
      writeLine(stdout, "radio changed")
    let itemList = ["one", "two", "three"]
    if list("my list", demoItem, itemList) != 0:
      writeLine(stdout, "list changed")
    discard separator("Sliders")
    if slider("my slider", demoSlider) != 0:
      writeLine(stdout, "slider changed")
    if slider2("my slider 2", demoSlider2,
        formatFloat(float64(demoSlider2), ffDecimal, 2)) != 0:
      writeLine(stdout, "slider2 changed")
    discard percent("my bar %", demoSlider2)
    discard percent("my bar INF", float32(NaN))
    if doWindows != 0:
      discard separator("Windows")
      let show = buttons("Container", "SubPanel", "SubRender")
      if show == 1:
        demoWindow1 = 1
      if show == 2:
        demoWindow2 = 1
      if show == 3:
        demoWindow3 = 1
    discard separator("Vectors")
    if float2("my float2", demoFloat2) != 0:
      writeLine(stdout, "float2 changed")
    if float3("my float3", demoFloat3) != 0:
      writeLine(stdout, "float3 changed")
    if float4("my float4", demoFloat4) != 0:
      writeLine(stdout, "float4 changed")
    discard separator("Colors")
    if color3("my color3", demoRgb) != 0:
      writeLine(stdout, "color3 changed")
    if color4("my color4@this is a tooltip", demoRgba) != 0:
      writeLine(stdout, "color4 changed")
    if color3f("my color3f", demoRgbF) != 0:
      writeLine(stdout, "color3f changed")
    if color4f("my color4f@this is a tooltip", demoRgbaF) != 0:
      writeLine(stdout, "color4f changed")
    discard separator("Others")
    if bitmask("my bitmask", 8, cast[pointer](addr demoBitmask)) != 0:
      writeLine(stdout, &("bitmask changed ",
        toLowerAscii(toHex(BiggestInt(demoBitmask), 2))))
    discard separator("Buttons")
    demoShowAlert = dialog("my dialog",
      "kits/kit.ui/kit.ui2.h\n" & buildDate &
        "\nPublic Domain.\nPress YES to display an alert.", 2)
    discard alert("Button was pressed", demoShowAlert)
    if button("my toggle") != 0:
      demoDisableAll = demoDisableAll xor 1
    if demoDisableAll != 0:
      discard enable(false)
    if button("my toast") != 0:
      let toastTitle = &("My random toast (", rand(2147483647), ")")
      inc demoHits
      let toastBody = &("This is notification #", demoHits)
      discard notify(toastTitle, toastBody)
    if buttons("yes", "no") != 0:
      writeLine(stdout, "button2 clicked")
    if buttons("yes", "no", "maybe") != 0:
      writeLine(stdout, "button3 clicked")
    if demoDisableAll != 0:
      discard enable(true)
    discard panelEnd()

  if doWindows != 0:
    # KIT bug: these windows pass the char* from ui2_string (capacity
    # strlen+1) as a 64-byte buffer to ui2_buffer; the Nim string mapping uses
    # a full buflen buffer (docs/PORTING.md UB table).
    if window("Container demo", demoWindow1) != 0:
      discard label("label #1")
      discard boolean("my bool", demoBoolean)
      discard integer("my int", demoInteger)
      discard floating("my float", demoFloating)
      discard buffer("my string", demoString, 64)
      discard windowEnd()

    if window("SubPanel demo", demoWindow2) != 0:
      if panel("panel #2", 0) != 0:
        discard label("label #2")
        discard boolean("my bool", demoBoolean)
        discard integer("my int", demoInteger)
        discard floating("my float", demoFloating)
        discard buffer("my string", demoString, 64)
        discard panelEnd()
      discard windowEnd()

    if window("SubRender demo", demoWindow3) != 0:
      if panel("panel #3A", 0) != 0:
        discard boolean("my bool", demoBoolean)
        discard integer("my int", demoInteger)
        discard floating("my float", demoFloating)
        discard buffer("my string", demoString, 64)
        discard separator("")
        if slider("my slider", demoSlider) != 0:
          writeLine(stdout, "slider changed")
        if slider2("my slider 2", demoSlider2,
            formatFloat(float64(demoSlider2), ffDecimal, 2)) != 0:
          writeLine(stdout, "slider2 changed")
        discard panelEnd()
      if panel("panel #3B", 0) != 0:
        discard boolean("my bool", demoBoolean)
        discard integer("my int", demoInteger)
        discard floating("my float", demoFloating)
        discard buffer("my string", demoString, 64)
        discard separator("")
        if slider("my slider", demoSlider) != 0:
          writeLine(stdout, "slider changed")
        if slider2("my slider 2", demoSlider2,
            formatFloat(float64(demoSlider2), ffDecimal, 2)) != 0:
          writeLine(stdout, "slider2 changed")
        discard panelEnd()
      discard windowEnd()
