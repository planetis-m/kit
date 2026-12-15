import std/[assertions, math, syncio]
import kit/ffi/cimgui
import kit/[imgui, render, ui]

block open:
  assert render.open(320, 240, 0.5, 0)
  assert imgui.open()

var boolValue = false
var intValue = 0
var int2Value: array[2, int] = [0, 0]
var int3Value: array[3, int] = [0, 0, 0]
var uintValue: uint32 = 0
var uint2Value: array[2, uint32] = [0, 0]
var uint3Value: array[3, uint32] = [0, 0, 0]
var floatValue: float32 = 0
var float2Value: array[2, float32] = [0, 0]
var float3Value: array[3, float32] = [0, 0, 0]
var float4Value: array[4, float32] =
  [0, 0, 0, 0]
var ivec2Value: array[2, int] = [0, 0]
var ivec3Value: array[3, int] = [0, 0, 0]
var mat33Value: array[9, float32] = default(array[9, float32])
var mat34Value: array[12, float32] = default(array[12, float32])
var mat44Value: array[16, float32] = default(array[16, float32])
var colorValue: uint32 = 0
var color3fValue: array[3, float32] = [0, 0, 0]
var color4fValue: array[4, float32] =
  [0, 0, 0, 0]
var bitmaskValue: uint8 = 0x55
var bufferValue = "hello"
var stringValue = ""
var textValue = ""
var listSel = 0
var radioSel = 0
var alertState = Closed
var toggleFlags = ui.UiOpen
let listItems = ["one", "two", "three"]

for frame in 0 ..< 7:
  imgui.begin()

  ui.tick()
  if frame < 4:
    assert ui.demo(true) == 0
  else:
    assert ui.demo(false) == 0

  var openFlags = ui.UiOpen
  assert ui.window("Open", openFlags)
  assert (openFlags and ui.UiOpen) != 0
  assert not ui.boolean("Bool", boolValue)
  assert not boolValue
  assert not ui.boolean("Bool@tip", boolValue)
  assert not boolValue
  assert not ui.button("Button")
  assert not ui.button("Button@tip")
  assert ui.buttons() == 0
  assert ui.buttons("One") == 0
  assert ui.buttons("Yes", "No") == 0
  assert ui.buttons("More", "...") == 0
  assert ui.windowEnd()

  var closedFlags = 0
  assert not ui.window("Closed", closedFlags)
  assert closedFlags == 0

  var menuFlags = ui.UiOpen or ui.UiMenus or ui.UiTransparent
  assert ui.window("Menu", menuFlags)
  assert (menuFlags and ui.UiOpen) != 0
  assert (menuFlags and ui.UiMenus) != 0
  assert (menuFlags and ui.UiTransparent) != 0
  assert ui.windowEnd()

  var fullFlags = ui.UiOpen or ui.UiFullscreen
  assert ui.window("Full", fullFlags)
  assert (fullFlags and ui.UiOpen) != 0
  assert (fullFlags and ui.UiFullscreen) != 0
  assert ui.windowEnd()

  if frame == 0:
    assert ui.window("Toggle", toggleFlags)
    assert ui.windowShown("Toggle")
    assert not ui.windowShow("Toggle", false)
    assert not ui.windowShown("Toggle")
    assert ui.windowShow("Toggle", true)
    assert ui.windowShown("Toggle")
    assert ui.windowEnd()

  if frame == 5:
    var widgetFlags = ui.UiOpen or ui.UiMenus
    assert ui.window("Widgets", widgetFlags)
    assert (widgetFlags and ui.UiOpen) != 0

    assert ui.label("Label")
    assert ui.label2("Label2", "value")
    assert not ui.link("Link", "https://example.com")
    assert not ui.separator("Sep")
    assert not ui.section("Section")
    assert not ui.collapse("Collapse", "collapse-id")
    assert not ui.collapseEnd()

    assert not ui.str("String", stringValue)
    assert not ui.text("Text", 3, textValue)
    assert not ui.buffer("Buffer", bufferValue, 64)

    assert not ui.integer("Integer", intValue)
    assert not ui.int2("Int2", int2Value)
    assert not ui.int3("Int3", int3Value)
    assert not ui.unsigned("Unsigned", uintValue)
    assert not ui.unsigned2("Unsigned2", uint2Value)
    assert not ui.unsigned3("Unsigned3", uint3Value)
    assert not ui.percent("Percent", 0.5)
    assert not ui.percent("Percent NAN", float32(NaN))
    assert not ui.floating("Floating", floatValue)
    assert not ui.float2("Float2", float2Value)
    assert not ui.float3("Float3", float3Value)
    assert not ui.float4("Float4", float4Value)
    assert not ui.ivec2("Ivec2", ivec2Value)
    assert not ui.ivec3("Ivec3", ivec3Value)
    assert not ui.vec2("Vec2", float2Value)
    assert not ui.vec3("Vec3", float3Value)
    assert not ui.vec4("Vec4", float4Value)
    assert not ui.mat33("Mat33", mat33Value)
    assert not ui.mat34("Mat34", mat34Value)
    assert not ui.mat44("Mat44", mat44Value)
    assert not ui.color3("Color3", colorValue)
    assert not ui.color3f("Color3f", color3fValue)
    assert not ui.color4("Color4", colorValue)
    assert not ui.color4f("Color4f", color4fValue)
    assert ui.toolbar("Toolbar", "A", "B") == 0
    assert ui.radio("Radio", radioSel, "A", "B") == 0
    assert ui.dialog("Dialog", "text", 2) == 0
    assert ui.alert("Alert", alertState) == Closed
    assert ui.bitmask("Bitmask", 8,
      cast[pointer](addr bitmaskValue)) == 0
    assert not ui.list("List", listSel, listItems)
    assert not ui.slider("Slider", floatValue)
    assert not ui.slider2("Slider2", floatValue, "50%")

    assert ui.enable(false)
    assert not ui.enabled()
    assert ui.enable(true)
    assert ui.enabled()
    assert ui.hide(true)
    assert ui.hidden()
    assert ui.hide(false)
    assert not ui.hidden()
    discard ui.hovered()
    discard ui.active()

    assert ui.tray()
    igOpenPopup_Str("File", 0)
    let menuOpen = ui.menu("File")
    assert menuOpen
    assert not ui.caseItem("Item", false)
    assert ui.menuEnd()
    assert ui.trayEnd()
    assert ui.notify("Info", "body")

    assert ui.windowEnd()

  if frame == 6:
    assert ui.panel("TestPanel", 0)
    assert ui.panelEnd()

  imgui.finish()
  render.present()

block close:
  assert imgui.close()

echo "ok"
