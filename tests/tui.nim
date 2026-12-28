import std/[assertions, colors, math, syncio]
import kit/ffi/cimgui
import kit/[imgui, render, types, ui]

block open:
  try:
    openRender(320, 240, area = 0.5)
    openImGui()
  except ErrorCode as e:
    quit("FAILURE: tui: " & $e)

var boolValue = false
var intValue = 0
var int2Value: array[2, int] = [0, 0]
var int3Value: array[3, int] = [0, 0, 0]
var uintValue: uint32 = 0
var uint2Value: array[2, uint32] = [0, 0]
var uint3Value: array[3, uint32] = [0, 0, 0]
var floatValue: float32 = 0
var vec2Value = vec2(0, 0)
var vec3Value = vec3(0, 0, 0)
var vec4Value = vec4(0, 0, 0, 0)
var ivec2Value: array[2, int] = [0, 0]
var ivec3Value: array[3, int] = [0, 0, 0]
var mat33Value: array[9, float32] = default(array[9, float32])
var mat34Value: array[12, float32] = default(array[12, float32])
var mat44Value: array[16, float32] = default(array[16, float32])
var colorValue = Color(0)
var bitmaskValue: uint8 = 0x55
var bitmask16Value: uint16 = 0x55AA
var bitmask32Value: uint32 = 0x12345678'u32
var bitmask64Value: uint64 = 0x0102030405060708'u64
var bufferValue = "hello"
var stringValue = ""
var textValue = ""
var listSel = 0
var radioSel = 0
var alertState = Closed
var toggleFlags: set[UiFlag] = {Open}
let listItems = ["one", "two", "three"]

for frame in 0 ..< 7:
  beginImGui()

  tick()
  if frame < 4:
    demo(true)
  else:
    demo(false)

  var openFlags: set[UiFlag] = {Open}
  assert window("Open", openFlags)
  assert Open in openFlags
  assert not boolean("Bool", boolValue)
  assert not boolValue
  assert not boolean("Bool@tip", boolValue)
  assert not boolValue
  assert not button("Button")
  assert not button("Button@tip")
  assert buttons() == 0
  assert buttons("One") == 0
  assert buttons("Yes", "No") == 0
  assert buttons("More", "...") == 0
  windowEnd()

  var closedFlags: set[UiFlag] = {}
  assert not window("Closed", closedFlags)
  assert closedFlags == {}

  var menuFlags: set[UiFlag] = {Open, Menus, Transparent}
  assert window("Menu", menuFlags)
  assert Open in menuFlags
  assert Menus in menuFlags
  assert Transparent in menuFlags
  windowEnd()

  var fullFlags: set[UiFlag] = {Open, Fullscreen}
  assert window("Full", fullFlags)
  assert Open in fullFlags
  assert Fullscreen in fullFlags
  windowEnd()

  if frame == 0:
    assert window("Toggle", toggleFlags)
    assert Open in toggleFlags
    windowEnd()

  if frame == 5:
    var widgetFlags: set[UiFlag] = {Open, Menus}
    assert window("Widgets", widgetFlags)
    assert Open in widgetFlags

    assert label("Label")
    assert label2("Label2", "value")
    link("Link", "https://example.com")
    separator("Sep")
    assert not section("Section")
    assert not collapse("Collapse", "collapse-id")
    collapseEnd()

    assert not str("String", stringValue)
    assert not text("Text", lines = 3, value = textValue)
    assert not buffer("Buffer", bufferValue, maxLen = 64)

    assert not integer("Integer", intValue)
    assert not int2("Int2", int2Value)
    assert not int3("Int3", int3Value)
    assert not unsigned("Unsigned", uintValue)
    assert not unsigned2("Unsigned2", uint2Value)
    assert not unsigned3("Unsigned3", uint3Value)
    percent("Percent", 0.5)
    percent("Percent NAN", float32(NaN))
    assert not floating("Floating", floatValue)
    assert not ivec2("Ivec2", ivec2Value)
    assert not ivec3("Ivec3", ivec3Value)
    assert not vec2("Vec2", vec2Value)
    assert not vec3("Vec3", vec3Value)
    assert not vec4("Vec4", vec4Value)
    assert not mat33("Mat33", mat33Value)
    assert not mat34("Mat34", mat34Value)
    assert not mat44("Mat44", mat44Value)
    assert not color3("Color3", colorValue)
    assert not color4("Color4", colorValue)
    assert toolbar("Toolbar", "A", "B") == 0
    assert radio("Radio", radioSel, "A", "B") == 0
    assert dialog("Dialog", "text", choices = 2) == 0
    assert alertPopup("Alert", alertState) == Closed
    assert not bitmask("Bitmask", bitmaskValue)
    assert not bitmask("Bitmask16", bitmask16Value)
    assert not bitmask("Bitmask32", bitmask32Value)
    assert not bitmask("Bitmask64", bitmask64Value)
    assert not list("List", listSel, listItems)
    let noItems: array[0, string] = []
    assert not list("Empty list", listSel, noItems)
    assert not list("Long list", listSel, ["1", "2", "3", "4", "5"])
    assert not slider("Slider", floatValue)
    assert not slider2("Slider2", floatValue, "50%")

    enable(false)
    assert not enabled()
    enable(true)
    assert enabled()
    hide(true)
    assert hidden()
    hide(false)
    assert not hidden()
    discard hovered()
    discard active()

    assert tray()
    igOpenPopup_Str("File", 0)
    let menuOpen = menu("File")
    assert menuOpen
    assert not caseItem("Item", false)
    menuEnd()
    trayEnd()
    notify("Info", "body")

    windowEnd()

  if frame == 6:
    assert panel("TestPanel", {})
    panelEnd()

  finishImGui()
  presentRender()

proc pickFrame(names: openArray[string]; pick: var int; row: float32;
    down: bool; wheel: float32): bool =
  ## One frame with the mouse over a row of a list; whether it was picked.
  result = false
  beginImGui()
  tick()
  var flags: set[UiFlag] = {Open}
  if window("Pick", flags):
    result = list("Names", pick, names)
    let io = igGetIO_Nil()
    let low = igGetItemRectMin()
    let high = igGetItemRectMax()
    ImGuiIO_AddMousePosEvent(io, high.x - 40,
      low.y + (high.y - low.y) * (row + 0.5) / 4.5)
    ImGuiIO_AddMouseButtonEvent(io, 0, down)
    if wheel != 0: ImGuiIO_AddMouseWheelEvent(io, 0, wheel)
    windowEnd()
  finishImGui()
  presentRender()

proc click(names: openArray[string]; pick: var int; row: float32): int =
  ## How many frames said that something was picked.
  result = 0
  for frame in 0 ..< 12:
    if pickFrame(names, pick, row, frame in 4 .. 6, 0): inc result

block picking:
  # a list longer than its box, clicked and scrolled
  var names: seq[string] = @[]
  for i in 0 ..< 50:
    names.add "a rather long name, number " & $i
  var pick = 0
  discard click(names, pick, 0)
  assert click(names, pick, 2) == 1
  assert pick == 2
  discard pickFrame(names, pick, 2, false, -3)
  assert click(names, pick, 2) == 1
  assert pick > 4 and pick < names.len

proc windowsWith(text: string; isButton, over: bool): int =
  ## How many windows are drawn with the mouse over a widget, or away from it.
  let io = igGetIO_Nil()
  for frame in 0 ..< 4:
    beginImGui()
    tick()
    var flags: set[UiFlag] = {Open}
    if window("Tips", flags):
      if isButton: discard button(text)
      else: discard label(text)
      let low = igGetItemRectMin()
      let high = igGetItemRectMax()
      if over:
        ImGuiIO_AddMousePosEvent(io, low.x + 12, (low.y + high.y) / 2)
      else:
        ImGuiIO_AddMousePosEvent(io, -1000, -1000)
      windowEnd()
    finishImGui()
    presentRender()
  result = int(io.MetricsRenderWindows)

block tips:
  for text in ["Name@tip", "Name@a tip that is rather long, 50% %s", "Name@"]:
    for isButton in [false, true]:
      let away = windowsWith(text, isButton, over = false)
      assert windowsWith(text, isButton, over = true) == away + 1
  assert windowsWith("Name", true, over = true) ==
    windowsWith("Name", true, over = false)

block close:
  closeImGui()

echo "ok"
