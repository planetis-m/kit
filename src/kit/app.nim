## KIT's app service: entry-point registration, SDL main callbacks and the
## event loop (`kit.c` 13-66, 1048-1089).

{.feature: "assumeSync".}
{.feature: "staticContracts".}

import std/[algorithm, envvars, exitprocs, paths, strutils]
import std/os as stdos
import std/posix/posix as posix
import std/syncio as io
import kit/ffi/[sdl_core, sdl_video]
import kit/[dialog, kitapi, platform, render, window]
import kit/private/[inputstate, sdlcheck, sdllog]

type
  EventKind* {.pure.} = enum
    First = 0x0
    Quit = 0x100
    Terminating = 0x101
    LowMemory = 0x102
    WillEnterBackground = 0x103
    DidEnterBackground = 0x104
    WillEnterForeground = 0x105
    DidEnterForeground = 0x106
    LocaleChanged = 0x107
    SystemThemeChanged = 0x108
    DisplayOrientation = 0x151
    DisplayAdded = 0x152
    DisplayRemoved = 0x153
    DisplayMoved = 0x154
    DisplayDesktopModeChanged = 0x155
    DisplayCurrentModeChanged = 0x156
    DisplayContentScaleChanged = 0x157
    DisplayUsableBoundsChanged = 0x158
    WindowShown = 0x202
    WindowHidden = 0x203
    WindowExposed = 0x204
    WindowMoved = 0x205
    WindowResized = 0x206
    WindowPixelSizeChanged = 0x207
    WindowMetalViewResized = 0x208
    WindowMinimized = 0x209
    WindowMaximized = 0x20a
    WindowRestored = 0x20b
    WindowMouseEnter = 0x20c
    WindowMouseLeave = 0x20d
    WindowFocusGained = 0x20e
    WindowFocusLost = 0x20f
    WindowCloseRequested = 0x210
    WindowHitTest = 0x211
    WindowIccProfChanged = 0x212
    WindowDisplayChanged = 0x213
    WindowDisplayScaleChanged = 0x214
    WindowSafeAreaChanged = 0x215
    WindowOccluded = 0x216
    WindowEnterFullscreen = 0x217
    WindowLeaveFullscreen = 0x218
    WindowDestroyed = 0x219
    WindowHdrStateChanged = 0x21a
    KeyDown = 0x300
    KeyUp = 0x301
    TextEditing = 0x302
    TextInput = 0x303
    KeymapChanged = 0x304
    KeyboardAdded = 0x305
    KeyboardRemoved = 0x306
    TextEditingCandidates = 0x307
    ScreenKeyboardShown = 0x308
    ScreenKeyboardHidden = 0x309
    MouseMotion = 0x400
    MouseButtonDown = 0x401
    MouseButtonUp = 0x402
    MouseWheel = 0x403
    MouseAdded = 0x404
    MouseRemoved = 0x405
    JoystickAxisMotion = 0x600
    JoystickBallMotion = 0x601
    JoystickHatMotion = 0x602
    JoystickButtonDown = 0x603
    JoystickButtonUp = 0x604
    JoystickAdded = 0x605
    JoystickRemoved = 0x606
    JoystickBatteryUpdated = 0x607
    JoystickUpdateComplete = 0x608
    GamepadAxisMotion = 0x650
    GamepadButtonDown = 0x651
    GamepadButtonUp = 0x652
    GamepadAdded = 0x653
    GamepadRemoved = 0x654
    GamepadRemapped = 0x655
    GamepadTouchpadDown = 0x656
    GamepadTouchpadMotion = 0x657
    GamepadTouchpadUp = 0x658
    GamepadSensorUpdate = 0x659
    GamepadUpdateComplete = 0x65a
    GamepadSteamHandleUpdated = 0x65b
    FingerDown = 0x700
    FingerUp = 0x701
    FingerMotion = 0x702
    FingerCanceled = 0x703
    PinchBegin = 0x710
    PinchUpdate = 0x711
    PinchEnd = 0x712
    ClipboardUpdate = 0x900
    DropFile = 0x1000
    DropText = 0x1001
    DropBegin = 0x1002
    DropComplete = 0x1003
    DropPosition = 0x1004
    AudioDeviceAdded = 0x1100
    AudioDeviceRemoved = 0x1101
    AudioDeviceFormatChanged = 0x1102
    SensorUpdate = 0x1200
    PenProximityIn = 0x1300
    PenProximityOut = 0x1301
    PenDown = 0x1302
    PenUp = 0x1303
    PenButtonDown = 0x1304
    PenButtonUp = 0x1305
    PenMotion = 0x1306
    PenAxis = 0x1307
    CameraDeviceAdded = 0x1400
    CameraDeviceRemoved = 0x1401
    CameraDeviceApproved = 0x1402
    CameraDeviceDenied = 0x1403
    RenderTargetsReset = 0x2000
    RenderDeviceReset = 0x2001
    RenderDeviceLost = 0x2002
    Private0 = 0x4000
    Private1 = 0x4001
    Private2 = 0x4002
    Private3 = 0x4003
    PollSentinel = 0x7f00
    User = 0x8000
    Last = 0xffff
    EnumPadding = 0x7fffffff

  Event* = object
    ## What `runApp` passes to the entry point. `Init` comes once before the
    ## first frame, `Tick` every frame with the frame's delta in seconds,
    ## `Step` every tenth frame with the time those frames covered, `Sdl`
    ## for each SDL event (`kind` is `emit.type`; SDL's close request is
    ## `EventKind.Quit`), and `Quit` once when `quitApp` ends the app.
    ## After an `EventKind.Quit`, `runApp` calls `quitApp()`
    ## unless the callback ended the app itself.
    ## Branch fields are bound by position: `of Sdl(emit, kind):`,
    ## `of Sdl(_, kind):`.
    frame*: uint64
    case
    of Init, Quit: discard
    of Tick, Step: dt*: float32
    of Sdl:
      emit*: ptr SDL_Event
      kind*: EventKind

  EntryPoint* = proc (ev: Event) {.nimcall, raises.}
    ## A program's event callback. An error it lets escape ends the app:
    ## `runApp` logs it and returns 1.

  Registration = object
    fn: EntryPoint
    name: string
    order: int

# GAP: C argc/argv for SDL_EnterAppMainCallbacks and reloadApp are taken from
# the Nimony runtime globals cmdCount/cmdLine, because std/cmdline exports only
# paramStr/paramCount/commandLineParams, not the C argv vector.
let cmdCount {.importc: "cmdCount".}: cint
type CmdLine = ptr UncheckedArray[cstring]
let cmdLine {.importc: "cmdLine".}: CmdLine

proc noEntry(ev: Event) {.nimcall, raises.} =
  discard ev

var registrations: seq[Registration] = @[]
var registrationOrder = 0
var currentEntry: EntryPoint = noEntry
var entryActive = false
var event*: Event = default(Event)
var iterateCounter: uint32 = 0
var exitProcRegistered = false
var entrySelected = false
var entryName = ""
var exitCode = 0

proc dispatchEvent() =
  # GAP: see https://github.com/planetis-m/nimony-bugs-llms/issues/930
  let e = event
  try:
    currentEntry(e)
  except ErrorCode as err:
    error(entryName & ": " & $err & ": " & $SDL_GetError())
    exitCode = 1
    entryActive = false

proc cmpRegistration(a, b: Registration): int =
  let byName = cmp(a.name, b.name)
  if byName != 0:
    result = byName
  elif a.order < b.order:
    result = -1
  elif a.order > b.order:
    result = 1
  else:
    result = 0

proc applyHints(hints: string) =
  if hints.len > 0:
    var i = 0
    let n = hints.len
    while i <= n:
      let start = i
      while i < n and hints[i] != '\r' and hints[i] != '\n':
        inc i
      let line = if start < i: substr(hints, start, i - 1) else: ""
      let eq = line.find('=')
      if eq >= 0:
        let name = if eq > 0: substr(line, 0, eq - 1) else: ""
        let value =
          if eq + 1 < line.len: substr(line, eq + 1, line.len - 1) else: ""
        if name.startsWith("SDL_HINT_"):
          var hintName = "SDL_" & substr(name, 9)
          var hintValue = value
          sdlCheck(SDL_SetHint(toCString(hintName), toCString(hintValue)),
            "SDL_SetHint(name, value)")
        elif name.startsWith("SDL.app.metadata."):
          var propName = name
          var propValue = value
          sdlCheck(SDL_SetAppMetadataProperty(toCString(propName),
            toCString(propValue)), "SDL_SetAppMetadataProperty(name, value)")
        else:
          alertDialog(&("Unknown hint/prop provided: `", name, "`=`", value, "`"))
      if i < n:
        inc i
      else:
        break

proc ansiOff() =
  io.write(io.stdout, "\e[0m")

proc screenshotUrl(i: int): Path =
  var name = ".screenshot"
  if i < 10:
    name.add "00"
  elif i < 100:
    name.add '0'
  name.addInt int64(i)
  name.add ".png"
  result = path(name)

proc quitApp*(code = QuitSuccess) =
  if code != 0:
    info(SDL_GetError())
  exitCode = code
  # GAP: KIT's fflush(0) flushes every open C stdio stream; Nimony's std/syncio
  # has no process-wide flush, so only the standard streams are flushed.
  io.flushFile(io.stdout)
  io.flushFile(io.stderr)
  if windowHandle() != nil:
    windowShow(false)
  if entrySelected:
    case event
    of Init, Quit:
      io.quit(code)
    else:
      discard
  # KIT drops code when quitApp is called from a callback; runApp returns it.
  if entryActive:
    event = Quit(frame: 0)
    dispatchEvent()
  entryActive = false

proc appInit(appstate: ptr pointer; argc: cint;
    argv: SDL_Argv): SDL_AppResult {.cdecl.} =
  discard appstate
  discard argc
  discard argv
  if entrySelected:
    entryActive = true
    event = Init(frame: 0)
    if entryActive:
      dispatchEvent()
  result = if entryActive: SDL_APP_CONTINUE else: SDL_APP_SUCCESS

proc appIterate(appstate: nil pointer): SDL_AppResult {.cdecl.} =
  discard appstate
  discard kitLoop(false)
  iterateCounter = (iterateCounter + 1) mod 10
  if entryActive:
    event = Tick(frame: event.frame + 1, dt: renderDelta())
    if entryActive:
      dispatchEvent()
  if iterateCounter == 0 and entryActive:
    # KIT divides by fmod(display.hz(0), 10), which is zero on 60/120 Hz
    # displays; the step covers the ten frames since the previous one.
    let screens = displays()
    let hz = if screens.len > 0: screens[0].hz else: 0
    let stepTime: float32 = if hz > 0: 10 / hz else: 1 / 6
    event = Step(frame: event.frame, dt: stepTime)
    if entryActive:
      dispatchEvent()
  nextFrame()
  result = if entryActive: SDL_APP_CONTINUE else: SDL_APP_SUCCESS

proc appEventCallback(appstate: nil pointer;
    ev: ptr SDL_Event): SDL_AppResult {.cdecl.} =
  discard appstate
  discard SDL_ConvertEventToRenderCoordinates(renderHandle(), ev)
  pumpEvent(ev)
  if entryActive:
    event = Sdl(frame: event.frame, emit: ev, kind: EventKind(ev.`type`))
    if entryActive:
      dispatchEvent()
    # SDL's quit request ends the app unless the callback already did.
    if entryActive and ev.`type` == SDL_EVENT_QUIT:
      quitApp()
  result = if entryActive: SDL_APP_CONTINUE else: SDL_APP_SUCCESS

proc appQuitCallback(appstate: nil pointer; result: SDL_AppResult) {.cdecl.} =
  discard appstate
  discard result
  let domain = getEnv("USERDOMAIN")
  # KIT dev-only screenshot branch.
  if domain == "DESKTOP-GPTNFKB":
    if renderHandle() != nil:
      var i = 0
      var saved = false
      while i < 999 and not saved:
        let url = screenshotUrl(i)
        if not stdos.fileExists($url):
          try:
            saveScreenshot(url)
          except ErrorCode:
            discard  # best effort: a dev-only screenshot on exit
          saved = true
        inc i

proc registerApp*(entry: EntryPoint; name: string) =
  ## Registers an entry point for a multi-entry program (KIT's `app.main`).
  registrations.add Registration(fn: entry, name: name, order: registrationOrder)
  inc registrationOrder

proc runApp*(hints = ""; entry = -1): int =
  sort(registrations, cmpRegistration)
  let count = registrations.len
  result = 0
  if count == 0:
    discard
  else:
    var idx = entry
    if idx < 0:
      idx += count
    if idx < 0 or idx >= count:
      let plural = if count == 1: "" else: "s"
      sdlLog(&("runApp: entry index ", entry, " is out of range for ",
        count, " registered entry point", plural))
      result = 1
    else:
      let registration = registrations[idx]
      currentEntry = registration.fn
      entryName = registration.name
      entrySelected = true
      entryActive = false
      exitCode = 0
      if not exitProcRegistered:
        exitProcRegistered = true
        addExitProc(ansiOff)
      discard SDL_SetAppMetadata("Kit", "0.0.0", "com.kit.example")
      when not (defined(release) or defined(danger)):
        when defined(linux):
          discard SDL_SetHint(SDL_HINT_VIDEO_DRIVER, "x11")
        discard SDL_SetHint(SDL_HINT_NO_SIGNAL_HANDLERS, "1")
      applyHints(hints)
      if SDL_WasInit(SDL_INIT_VIDEO) == 0:
        if not SDL_Init(SDL_INIT_VIDEO):
          fatalDialog(&("Couldn't initialize SDL: ", $SDL_GetError()))
      result = int(SDL_EnterAppMainCallbacks(cmdCount, cast[SDL_Argv](cmdLine),
        appInit, appIterate, appEventCallback, appQuitCallback))
      if exitCode != 0:
        result = exitCode

proc runApp*(entry: EntryPoint; name: string): int =
  ## Registers one entry point and runs it (KIT's `app.main` + `app.run`).
  registerApp(entry, name)
  result = runApp()

proc reloadApp*() =
  io.flushFile(io.stdout)
  io.flushFile(io.stderr)
  let path = cmdLine[0]
  discard posix.execve(path, cast[posix.CCharArray](cmdLine),
    cast[posix.CCharArray](posix.posix_environ))
  io.quit(-1)

