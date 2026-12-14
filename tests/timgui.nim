import std/[assertions, syncio]
import kit/ffi/[cimgui, sdl_core]
import kit/[imgui, render]

block open:
  assert render.open(320, 240, 0.5'f32, 0'u64)
  assert imgui.open()
  let io = igGetIO_Nil()
  assert (io.ConfigFlags and ImGuiConfigFlags_NavEnableKeyboard) != 0
  assert (io.ConfigFlags and ImGuiConfigFlags_NavEnableGamepad) != 0
  assert (io.ConfigFlags and ImGuiConfigFlags_DockingEnable) != 0
  let style = igGetStyle()
  assert style.Alpha == 1.0'f32
  assert style.DisabledAlpha == 0.3'f32
  assert style.FrameRounding == 4.0'f32
  assert style.FontScaleDpi > 0.0'f32
  assert style.Colors[ImGuiCol_Text].x == 1.0'f32
  assert style.Colors[ImGuiCol_Text].w == 1.0'f32

block event_passthrough:
  var ev = default(SDL_Event)
  ev.`type` = SDL_EVENT_USER
  ev.user.`type` = SDL_EVENT_USER
  let outEvent = imgui.event(addr ev)
  assert outEvent != nil
  assert cast[pointer](outEvent) == cast[pointer](addr ev)

block frames:
  var showDemo = false
  var checked = false
  var slider = 0.5'f32
  var color = ImVec4(x: 0.1'f32, y: 0.2'f32, z: 0.3'f32, w: 0.5'f32)
  for frame in 0 ..< 4:
    imgui.begin()
    discard igBegin("timgui", nil, 0)
    var label = "frame"
    var colored = "colored"
    var disabled = "disabled"
    igText("%s", toCString(label))
    igTextColored(ImVec4(x: 1.0'f32, y: 0.8'f32, z: 0.2'f32, w: 1.0'f32),
      "%s", toCString(colored))
    igTextDisabled("%s", toCString(disabled))
    discard igCheckbox("check", addr checked)
    discard igSliderFloat("slider", addr slider, 0.0'f32, 1.0'f32,
      "%.3f", 0)
    discard igColorEdit4("color", addr color.x, 0)
    discard igButton("button", ImVec2(x: 0.0'f32, y: 0.0'f32))
    igSameLine(0.0'f32, -1.0'f32)
    igNewLine()
    igSeparator()
    igProgressBar(0.5'f32, ImVec2(x: 50.0'f32, y: 0.0'f32), "progress")
    igPushStyleColor_Vec4(ImGuiCol_Button,
      ImVec4(x: 0.2'f32, y: 0.4'f32, z: 0.6'f32, w: 1.0'f32))
    igPopStyleColor(1)
    let cursor = igGetCursorScreenPos()
    igDummy(ImVec2(x: 4.0'f32, y: 4.0'f32))
    let drawList = igGetWindowDrawList()
    ImDrawList_AddRect(drawList, cursor,
      ImVec2(x: cursor.x + 4.0'f32, y: cursor.y + 4.0'f32),
      0xFFAAAAAA'u32, 0.0'f32, 0, 1.0'f32)
    ImDrawList_AddCircleFilled(drawList,
      ImVec2(x: cursor.x + 2.0'f32, y: cursor.y + 2.0'f32),
      2.0'f32, 0xFF44FF44'u32, 12)
    igEnd()
    igShowDemoWindow(addr showDemo)
    imgui.finish()
    render.present()

block close:
  assert imgui.close()

echo "ok"
