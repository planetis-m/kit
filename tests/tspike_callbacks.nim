import std/[assertions, syncio]
import kit/ffi/sdl_core

{.feature: "assumeSync".}

# GAP: no stdlib API exposes the process's C argc/argv, because std/cmdline
# exports only paramStr/paramCount/commandLineParams; the Nimony runtime's
# cmdCount/cmdLine globals are imported directly and cmdLine (NC8**) is cast
# to the C char** type SDL expects.
let cmdCount {.importc: "cmdCount".}: cint
type CmdLine = ptr UncheckedArray[cstring]
let cmdLine {.importc: "cmdLine".}: CmdLine

var window {.noinit.}: nil ptr SDL_Window
var renderer {.noinit.}: nil ptr SDL_Renderer
var frames = 0
var initArgc = 0'i32
var sawQuitEvent = false
var quitRan = false

proc appInit(appstate: ptr pointer; argc: cint; argv: SDL_Argv): SDL_AppResult {.cdecl.} =
  discard appstate
  discard argv
  initArgc = argc
  assert SDL_Init(SDL_INIT_VIDEO)
  assert SDL_CreateWindowAndRenderer("callbacks", 320, 240, 0'u64,
    addr window, addr renderer)
  assert window != nil
  assert renderer != nil
  SDL_APP_CONTINUE

proc appIterate(appstate: nil pointer): SDL_AppResult {.cdecl.} =
  discard appstate
  inc frames
  if frames == 3:
    var ev = default(SDL_Event)
    ev.`type` = SDL_EVENT_QUIT
    ev.quit.`type` = SDL_EVENT_QUIT
    assert SDL_PushEvent(addr ev)
  if frames >= 10:
    SDL_APP_SUCCESS
  else:
    SDL_APP_CONTINUE

proc appEvent(appstate: nil pointer; event: ptr SDL_Event): SDL_AppResult {.cdecl.} =
  discard appstate
  if event.`type` == SDL_EVENT_QUIT:
    sawQuitEvent = true
  SDL_APP_CONTINUE

proc appQuit(appstate: nil pointer; result: SDL_AppResult) {.cdecl.} =
  discard appstate
  discard result
  quitRan = true

let rc = SDL_EnterAppMainCallbacks(cmdCount, cast[SDL_Argv](cmdLine),
  appInit, appIterate, appEvent, appQuit)
assert rc == 0
assert initArgc >= 1'i32
assert frames == 10
assert sawQuitEvent
assert quitRan
SDL_DestroyRenderer(renderer)
SDL_DestroyWindow(window)
SDL_Quit()
echo "ok"
