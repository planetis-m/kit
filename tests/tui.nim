import std/[assertions, syncio]
import kit/[imgui, render, ui]

block open:
  assert render.open(320, 240, 0.5'f32, 0'u64)
  assert imgui.open()

var boolValue = false
for frame in 0 ..< 4:
  imgui.begin()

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

  imgui.finish()
  render.present()

block close:
  assert imgui.close()

echo "ok"
