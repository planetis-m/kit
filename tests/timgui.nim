import std/[assertions, syncio]
import kit/ffi/[cimgui, sdl_core]
import kit/[imgui, render]

block open:
  try:
    openRender(320, 240, area = 0.5)
    openImGui()
  except ErrorCode as e:
    quit("FAILURE: timgui: " & $e)
  let io = igGetIO_Nil()
  assert (io.ConfigFlags and ImGuiConfigFlags_NavEnableKeyboard) != 0
  assert (io.ConfigFlags and ImGuiConfigFlags_NavEnableGamepad) != 0
  assert (io.ConfigFlags and ImGuiConfigFlags_DockingEnable) != 0
  let style = igGetStyle()
  assert style.Alpha == 1
  assert style.DisabledAlpha == 0.3
  assert style.FrameRounding == 4
  assert style.FontScaleDpi > 0
  assert style.Colors[ImGuiCol_Text].x == 1
  assert style.Colors[ImGuiCol_Text].w == 1

block event_passthrough:
  var ev = default(SDL_Event)
  ev.`type` = SDL_EVENT_USER
  ev.user.`type` = SDL_EVENT_USER
  let outEvent = imguiEvent(addr ev)
  assert outEvent != nil
  assert cast[pointer](outEvent) == cast[pointer](addr ev)

block frames:
  var showDemo = false
  var checked = false
  var slider: float32 = 0.5
  var color = ImVec4(x: 0.1, y: 0.2, z: 0.3, w: 0.5)
  for frame in 0 ..< 4:
    beginImGui()
    discard igBegin("timgui", nil, 0)
    var label = "frame"
    var colored = "colored"
    var disabled = "disabled"
    igText("%s", toCString(label))
    igTextColored(ImVec4(x: 1, y: 0.8, z: 0.2, w: 1),
      "%s", toCString(colored))
    igTextDisabled("%s", toCString(disabled))
    discard igCheckbox("check", addr checked)
    discard igSliderFloat("slider", addr slider, 0, 1,
      "%.3f", 0)
    discard igColorEdit4("color", addr color.x, 0)
    discard igButton("button", ImVec2(x: 0, y: 0))
    igSameLine(0, -1)
    igNewLine()
    igSeparator()
    igProgressBar(0.5, ImVec2(x: 50, y: 0), "progress")
    igPushStyleColor_Vec4(ImGuiCol_Button,
      ImVec4(x: 0.2, y: 0.4, z: 0.6, w: 1))
    igPopStyleColor(1)
    let cursor = igGetCursorScreenPos()
    igDummy(ImVec2(x: 4, y: 4))
    let drawList = igGetWindowDrawList()
    ImDrawList_AddRect(drawList, cursor,
      ImVec2(x: cursor.x + 4, y: cursor.y + 4),
      0xFFAAAAAA'u32, 0, 0, 1)
    ImDrawList_AddCircleFilled(drawList,
      ImVec2(x: cursor.x + 2, y: cursor.y + 2),
      2, 0xFF44FF44'u32, 12)
    igEnd()
    igShowDemoWindow(addr showDemo)
    finishImGui()
    presentRender()

block close:
  closeImGui()

echo "ok"
