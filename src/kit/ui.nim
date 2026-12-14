## KIT's immediate-mode ui widgets over Dear ImGui (`kit.ui2.h` subset:
## `ui2_window`, `ui2_button`, `ui2_buttons`, `ui2_bool`, `ui2_window_end`
## plus the label/table helpers they reach).

{.feature: "assumeSync".}

import std/strutils
import kit/ffi/cimgui
import kit/os

const
  uiOpen* = 1
  uiMenus* = 2
  uiTransparent* = 8
  uiFullscreen* = 16

  negFltMin = -1.1754943508222875e-38'f32

var ui2GlobalId = 0
var ui2Filter = ""
var uiLabelUseColor = false
var uiLabelHovered = false
var uiLabelMin: ImVec2 = ImVec2(x: 0.0'f32, y: 0.0'f32)
var uiLabelMax: ImVec2 = ImVec2(x: 0.0'f32, y: 0.0'f32)
var uiLabelRestore: float32 = 0.0'f32
var ui2Hue32: uint32 = 0'u32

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
  if ui2Filter.len > 0 and
      toLowerAscii(label).find(toLowerAscii(ui2Filter)) < 0:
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

proc window*(label: string; flags: var int): int =
  var wopen = (flags and uiOpen) != 0
  if wopen:
    inc ui2GlobalId
    igPushID_Int(cint(ui2GlobalId))

    igSetNextWindowSize(ImVec2(x: 250.0'f32, y: 375.0'f32),
      ImGuiCond_FirstUseEver)

    # KIT bug: the center branch tests UI2_OPEN (always true here) where the
    # comment and flag table say UI2_CENTER, so every open window is centered.
    if (flags and uiOpen) != 0:
      let center = ImGuiViewport_GetCenter(igGetMainViewport())
      igSetNextWindowPos(center, ImGuiCond_FirstUseEver,
        ImVec2(x: 0.5'f32, y: 0.5'f32))

    var igFlags: cint = 0
    if (flags and uiMenus) != 0:
      igFlags = igFlags or ImGuiWindowFlags_MenuBar
    if (flags and uiFullscreen) != 0:
      igFlags = igFlags or ImGuiWindowFlags_NoDecoration
      igFlags = igFlags or ImGuiWindowFlags_NoMove or
        ImGuiWindowFlags_NoSavedSettings
      let viewport = igGetMainViewport()
      igSetNextWindowPos(viewport.WorkPos, ImGuiCond_Always,
        ImVec2(x: 0.0'f32, y: 0.0'f32))
      igSetNextWindowSize(viewport.WorkSize, ImGuiCond_Always)
    if (flags and uiTransparent) != 0:
      igFlags = igFlags or ImGuiWindowFlags_NoDecoration
      igFlags = igFlags or ImGuiWindowFlags_NoBackground
      igFlags = igFlags or ImGuiWindowFlags_NoTitleBar
      igFlags = igFlags or ImGuiWindowFlags_NoFocusOnAppearing
      igFlags = igFlags or ImGuiWindowFlags_NoBringToFrontOnFocus

    var labelBuf = label
    discard igBegin(toCString(labelBuf), addr wopen, igFlags)
    igPushItemWidth(negFltMin)
    flags = (flags and not uiOpen) or (if wopen: uiOpen else: 0)
    result = 1
  else:
    result = 0

proc windowEnd*(): int =
  igEnd()
  igPopID()
  result = 1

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

proc boolean*(label: string; b: var bool): int =
  if label1Of2(label):
    let checked = igCheckbox("##", addr b)
    let rc = if checked: 1 else: 0
    result = label2Of2(rc)
  else:
    result = 0
