import std/[assertions, math, syncio]
import kit/ffi/cimgui
import kit/[imgui, render, ui]

block open:
  assert render.open(320, 240, 0.5'f32, 0'u64)
  assert imgui.open()

var boolValue = false
var intValue = 0
var int2Value: array[2, int] = [0, 0]
var int3Value: array[3, int] = [0, 0, 0]
var uintValue: uint32 = 0'u32
var uint2Value: array[2, uint32] = [0'u32, 0'u32]
var uint3Value: array[3, uint32] = [0'u32, 0'u32, 0'u32]
var floatValue = 0.0'f32
var float2Value: array[2, float32] = [0.0'f32, 0.0'f32]
var float3Value: array[3, float32] = [0.0'f32, 0.0'f32, 0.0'f32]
var float4Value: array[4, float32] =
  [0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32]
var ivec2Value: array[2, int] = [0, 0]
var ivec3Value: array[3, int] = [0, 0, 0]
var mat33Value: array[9, float32] = default(array[9, float32])
var mat34Value: array[12, float32] = default(array[12, float32])
var mat44Value: array[16, float32] = default(array[16, float32])
var colorValue: uint32 = 0'u32
var color3fValue: array[3, float32] = [0.0'f32, 0.0'f32, 0.0'f32]
var color4fValue: array[4, float32] =
  [0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32]
var bitmaskValue: uint8 = 0x55'u8
var bufferValue = "hello"
var stringValue = ""
var textValue = ""
var listSel = 0
var radioSel = 0
var alertState = 0
var toggleFlags = ui.uiOpen
let listItems = ["one", "two", "three"]

for frame in 0 ..< 7:
  imgui.begin()

  ui.tick()
  if frame < 4:
    assert ui.demo(1) == 0
  else:
    assert ui.demo(0) == 0

  var openFlags = ui.uiOpen
  assert ui.window("Open", openFlags) == 1
  assert (openFlags and ui.uiOpen) != 0
  assert ui.boolean("Bool", boolValue) == 0
  assert not boolValue
  assert ui.boolean("Bool@tip", boolValue) == 0
  assert not boolValue
  assert ui.button("Button") == 0
  assert ui.button("Button@tip") == 0
  assert ui.buttons("One") == 0
  assert ui.buttons("Yes", "No") == 0
  assert ui.buttons("More", "...") == 0
  assert ui.windowEnd() == 1

  var closedFlags = 0
  assert ui.window("Closed", closedFlags) == 0
  assert closedFlags == 0

  var menuFlags = ui.uiOpen or ui.uiMenus or ui.uiTransparent
  assert ui.window("Menu", menuFlags) == 1
  assert (menuFlags and ui.uiOpen) != 0
  assert (menuFlags and ui.uiMenus) != 0
  assert (menuFlags and ui.uiTransparent) != 0
  assert ui.windowEnd() == 1

  var fullFlags = ui.uiOpen or ui.uiFullscreen
  assert ui.window("Full", fullFlags) == 1
  assert (fullFlags and ui.uiOpen) != 0
  assert (fullFlags and ui.uiFullscreen) != 0
  assert ui.windowEnd() == 1

  if frame == 0:
    assert ui.window("Toggle", toggleFlags) == 1
    assert ui.windowShown("Toggle") == 1
    assert ui.windowShow("Toggle", 0) == 0
    assert ui.windowShown("Toggle") == 0
    assert ui.windowShow("Toggle", 1) == 1
    assert ui.windowShown("Toggle") == 1
    assert ui.windowEnd() == 1

  if frame == 5:
    var widgetFlags = ui.uiOpen or ui.uiMenus
    assert ui.window("Widgets", widgetFlags) == 1
    assert (widgetFlags and ui.uiOpen) != 0

    assert ui.label("Label") == 1
    assert ui.label2("Label2", "value") == 1
    assert ui.link("Link", "https://example.com") == 0
    assert ui.separator("Sep") == 0
    assert ui.section("Section") == 0
    assert ui.collapse("Collapse", "collapse-id") == 0
    assert ui.collapseEnd() == 0

    assert ui.str("String", stringValue) == 0
    assert ui.text("Text", 3, textValue) == 0
    assert ui.buffer("Buffer", bufferValue, 64) == 0

    assert ui.clampi("Clampi", intValue, 0, 10) == 0
    assert ui.clampf("Clampf", floatValue, 0.0'f32, 1.0'f32) == 0
    assert ui.integer("Integer", intValue) == 0
    assert ui.int2("Int2", int2Value) == 0
    assert ui.int3("Int3", int3Value) == 0
    assert ui.unsigned("Unsigned", uintValue) == 0
    assert ui.unsigned2("Unsigned2", uint2Value) == 0
    assert ui.unsigned3("Unsigned3", uint3Value) == 0
    assert ui.percent("Percent", 0.5'f32) == 0
    assert ui.percent("Percent NAN", float32(NaN)) == 0
    assert ui.floating("Floating", floatValue) == 0
    assert ui.floatabs("FloatAbs", floatValue) == 0
    assert ui.float2("Float2", float2Value) == 0
    assert ui.float3("Float3", float3Value) == 0
    assert ui.float4("Float4", float4Value) == 0
    assert ui.ivec2("Ivec2", ivec2Value) == 0
    assert ui.ivec3("Ivec3", ivec3Value) == 0
    assert ui.vec2("Vec2", float2Value) == 0
    assert ui.vec3("Vec3", float3Value) == 0
    assert ui.vec4("Vec4", float4Value) == 0
    assert ui.mat33("Mat33", mat33Value) == 1
    assert ui.mat34("Mat34", mat34Value) == 1
    assert ui.mat44("Mat44", mat44Value) == 1
    assert ui.color3("Color3", colorValue) == 0
    assert ui.color3f("Color3f", color3fValue) == 0
    assert ui.color4("Color4", colorValue) == 0
    assert ui.color4f("Color4f", color4fValue) == 0
    assert ui.toolbar("Toolbar", "A", "B") == 0
    assert ui.radio("Radio", radioSel, "A", "B") == 0
    assert ui.dialog("Dialog", "text", 2) == 0
    assert ui.alert("Alert", alertState) == 0
    assert ui.bitmask("Bitmask", 8,
      cast[pointer](addr bitmaskValue)) == 0
    assert ui.list("List", listSel, listItems) == 0
    assert ui.slider("Slider", floatValue) == 0
    assert ui.slider2("Slider2", floatValue, "50%") == 0

    assert ui.enable(false) == 1
    assert ui.enabled() == 0
    assert ui.enable(true) == 1
    assert ui.enabled() == 1
    assert ui.hide(true) == 1
    assert ui.hidden() == 1
    assert ui.hide(false) == 1
    assert ui.hidden() == 0
    let hov = ui.hovered()
    assert hov == 0 or hov == 1
    let act = ui.active()
    assert act == 0 or act == 1

    assert ui.tray() == 1
    igOpenPopup_Str("File", 0)
    let menuOpen = ui.menu("File")
    assert menuOpen == 1
    assert ui.caseItem("Item", false) == 0
    assert ui.menuEnd() == 1
    assert ui.trayEnd() == 1
    assert ui.notify("Info", "body") == 1

    assert ui.windowEnd() == 1

  if frame == 6:
    assert ui.panel("TestPanel", 0) == 1
    assert ui.panelEnd() == 1

  imgui.finish()
  render.present()

block close:
  assert imgui.close()

echo "ok"
