import std/[assertions, dirs, syncio]
import kit/ffi/sdl_core

{.feature: "assumeSync".}

var logCalls = 0
var logPriority: SDL_LogPriority = 0
var logMessage = ""

proc onLog(userdata: nil pointer; category: cint; priority: SDL_LogPriority;
    message: SDL_ConstCString) {.cdecl.} =
  discard userdata
  discard category
  inc logCalls
  logPriority = priority
  logMessage = $cast[cstring](message)

proc checkSizes() =
  assert sizeof(SDL_Event) == 128
  assert sizeof(SDL_CommonEvent) == 16
  assert sizeof(SDL_DisplayEvent) == 32
  assert sizeof(SDL_WindowEvent) == 32
  assert sizeof(SDL_KeyboardDeviceEvent) == 24
  assert sizeof(SDL_KeyboardEvent) == 40
  assert sizeof(SDL_TextEditingEvent) == 40
  assert sizeof(SDL_TextInputEvent) == 32
  assert sizeof(SDL_MouseDeviceEvent) == 24
  assert sizeof(SDL_MouseMotionEvent) == 48
  assert sizeof(SDL_MouseButtonEvent) == 40
  assert sizeof(SDL_MouseWheelEvent) == 56
  assert sizeof(SDL_JoyDeviceEvent) == 24
  assert sizeof(SDL_GamepadDeviceEvent) == 24
  assert sizeof(SDL_GamepadAxisEvent) == 32
  assert sizeof(SDL_GamepadButtonEvent) == 24
  assert sizeof(SDL_GamepadTouchpadEvent) == 40
  assert sizeof(SDL_GamepadSensorEvent) == 48
  assert sizeof(SDL_TouchFingerEvent) == 56
  assert sizeof(SDL_PinchFingerEvent) == 24
  assert sizeof(SDL_DropEvent) == 48
  assert sizeof(SDL_QuitEvent) == 16
  assert sizeof(SDL_UserEvent) == 40
  assert sizeof(SDL_Rect) == 16
  assert sizeof(SDL_FRect) == 16
  assert sizeof(SDL_Point) == 8
  assert sizeof(SDL_FPoint) == 8
  assert sizeof(SDL_Color) == 4
  assert sizeof(SDL_FColor) == 16
  assert sizeof(SDL_Surface) == 48
  assert sizeof(SDL_Texture) == 16
  assert sizeof(SDL_PathInfo) == 40

proc main() {.raises.} =
  createDir(path("nimcache/w0-spike/tmp"))
  checkSizes()

  assert SDL_Init(SDL_INIT_VIDEO)

  var window {.noinit.}: nil ptr SDL_Window
  var renderer {.noinit.}: nil ptr SDL_Renderer
  assert SDL_CreateWindowAndRenderer("spike", 320, 240, 0'u64,
    addr window, addr renderer)
  assert window != nil
  assert renderer != nil

  for frame in 0..<3:
    discard frame
    assert SDL_SetRenderDrawColor(renderer, 0x20'u8, 0x40'u8, 0x60'u8, 0xff'u8)
    assert SDL_RenderClear(renderer)
    assert SDL_RenderPresent(renderer)
    SDL_PumpEvents()
    var ev {.noinit.}: SDL_Event
    while SDL_PollEvent(addr ev):
      discard

  var userEvent = default(SDL_Event)
  userEvent.`type` = SDL_EVENT_USER
  userEvent.user.`type` = SDL_EVENT_USER
  userEvent.user.code = 42'i32
  assert SDL_PushEvent(addr userEvent)

  var got {.noinit.}: SDL_Event
  var sawUser = false
  while SDL_PollEvent(addr got):
    if got.`type` == SDL_EVENT_USER:
      assert got.user.code == 42'i32
      sawUser = true
      break
  assert sawUser

  let before = SDL_GetTicksNS()
  SDL_DelayNS(1000000'u64)
  let after = SDL_GetTicksNS()
  assert after > before

  let perf = SDL_GetPerformanceCounter()
  assert perf > 0'u64
  assert SDL_GetPerformanceFrequency() > 0'u64
  var now {.noinit.}: SDL_Time
  assert SDL_GetCurrentTime(addr now)
  assert now > 0'i64

  SDL_SetLogOutputFunction(onLog, nil)
  SDL_Log("spike log")
  assert logCalls == 1
  assert logMessage == "spike log"
  SDL_LogMessage(0'i32, SDL_LOG_PRIORITY_WARN, "spike log")
  assert logCalls == 2
  assert logPriority == SDL_LOG_PRIORITY_WARN

  assert SDL_SetHint(SDL_HINT_NO_SIGNAL_HANDLERS, "1")
  assert SDL_GetHint(SDL_HINT_NO_SIGNAL_HANDLERS) != nil
  assert SDL_SetAppMetadata("Spike", "1.0", "com.example.spike")
  let name = SDL_GetAppMetadataProperty(SDL_PROP_APP_METADATA_NAME_STRING)
  assert name != nil
  assert $name == "Spike"
  assert SDL_ClearError()

  var payload = "kit spike file contents\n"
  let payloadC = payload.toCString
  var filePath = "nimcache/w0-spike/tmp/tspike_file.txt"
  let pathC = filePath.toCString
  assert SDL_SaveFile(pathC, cast[nil pointer](payloadC), csize_t(payload.len))

  var info {.noinit.}: SDL_PathInfo
  assert SDL_GetPathInfo(pathC, addr info)
  assert info.`type` == SDL_PATHTYPE_FILE
  assert info.size == uint64(payload.len)

  var loadedSize {.noinit.}: csize_t
  let dataPtr = SDL_LoadFile(pathC, addr loadedSize)
  assert dataPtr != nil
  assert loadedSize == csize_t(payload.len)
  if dataPtr != nil:
    let bytes = cast[ptr UncheckedArray[uint8]](dataPtr)
    for i in 0 ..< payload.len:
      assert bytes[i] == uint8(payload[i])
  SDL_free(dataPtr)

  SDL_DestroyRenderer(renderer)
  SDL_DestroyWindow(window)
  SDL_Quit()
  assert SDL_WasInit(SDL_INIT_VIDEO) == 0'u32
  echo "ok"

try:
  main()
except:
  quit "FAILURE: tspike"
