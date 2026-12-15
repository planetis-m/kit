## KIT's app service: entry-point registration, SDL main callbacks and the
## event loop (`kit.c` 13-66, 1048-1089).

{.feature: "assumeSync".}

import std/algorithm
import std/envvars
import std/exitprocs
import std/strutils
import std/syncio as io
import std/posix/posix as posix
import kit/ffi/[sdl_core, sdl_video]
import kit/[dialog, display, file, input, kitapi, os, render, window]

type
  Event* = object
    frame*: uint64
    init*, quit*: bool
    step*: float32
    tick*: float32
    emit*: nil ptr SDL_Event
    kind*: uint32

  EntryPoint* = proc (ev: Event) {.nimcall.}

  Registration = object
    fn: EntryPoint
    name: string
    order: int

# GAP: C argc/argv for SDL_EnterAppMainCallbacks and app.reload are taken from
# the Nimony runtime globals cmdCount/cmdLine, because std/cmdline exports only
# paramStr/paramCount/commandLineParams, not the C argv vector.
let cmdCount {.importc: "cmdCount".}: cint
type CmdLine = ptr UncheckedArray[cstring]
let cmdLine {.importc: "cmdLine".}: CmdLine

proc noEntry(ev: Event) {.nimcall.} =
  discard ev

var registrations: seq[Registration] = @[]
var registrationOrder = 0
var currentEntry: EntryPoint = noEntry
var entryActive = false
var appEvent: Event = default(Event)
var iterateCounter: uint32 = 0
var exitProcRegistered = false
var entrySelected = false
var exitCode = 0

proc dispatchEvent() =
  # GAP: see docs/bugs/byvalue-param-aliases-global.md
  let e = appEvent
  currentEntry(e)

proc sdlErrorString(): string =
  let p = SDL_GetError()
  if p == nil:
    result = ""
  else:
    result = $p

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
          let rewritten = "SDL_" & substr(name, 9)
          var nameBuf = rewritten
          var valueBuf = value
          let nameC = toCString(nameBuf)
          let valueC = toCString(valueBuf)
          sdlCheck(SDL_SetHint(nameC, valueC), "SDL_SetHint(name, value)")
        elif name.startsWith("SDL.app.metadata."):
          var nameBuf = name
          var valueBuf = value
          let nameC = toCString(nameBuf)
          let valueC = toCString(valueBuf)
          sdlCheck(SDL_SetAppMetadataProperty(nameC, valueC),
            "SDL_SetAppMetadataProperty(name, value)")
        else:
          dialog.alert(&("Unknown hint/prop provided: `", name, "`=`", value, "`"))
      if i < n:
        inc i
      else:
        break

proc ansiOff() =
  io.write(io.stdout, "\e[0m")

proc screenshotUrl(i: int): string =
  result = ".screenshot"
  if i < 10:
    result.add "00"
  elif i < 100:
    result.add '0'
  result.addInt int64(i)
  result.add ".png"

proc appInit(appstate: ptr pointer; argc: cint;
    argv: SDL_Argv): SDL_AppResult {.cdecl.} =
  discard appstate
  discard argc
  discard argv
  if entrySelected:
    entryActive = true
    var initEvent = default(Event)
    initEvent.frame = 0
    initEvent.init = true
    appEvent = initEvent
    if entryActive:
      dispatchEvent()
  result = if entryActive: SDL_APP_CONTINUE else: SDL_APP_SUCCESS

proc appIterate(appstate: nil pointer): SDL_AppResult {.cdecl.} =
  discard appstate
  discard kitapi.loop(false)
  iterateCounter = (iterateCounter + 1) mod 10
  if entryActive:
    var tickEvent = default(Event)
    tickEvent.frame = appEvent.frame + 1
    tickEvent.tick = render.delta()
    appEvent = tickEvent
    if entryActive:
      dispatchEvent()
  if iterateCounter == 0 and entryActive:
    # KIT divides by fmod(display.hz(0), 10), which is zero on 60/120 Hz
    # displays; the step covers the ten frames since the previous one.
    let hz = display.hz(0)
    let stepTime: float32 = if hz > 0: 10 / hz else: 1 / 6
    var stepEvent = default(Event)
    stepEvent.frame = appEvent.frame
    stepEvent.step = stepTime
    appEvent = stepEvent
    if entryActive:
      dispatchEvent()
  input.nextFrame()
  result = if entryActive: SDL_APP_CONTINUE else: SDL_APP_SUCCESS

proc appEventCallback(appstate: nil pointer;
    ev: ptr SDL_Event): SDL_AppResult {.cdecl.} =
  discard appstate
  discard SDL_ConvertEventToRenderCoordinates(render.handle(), ev)
  input.pumpEvent(ev)
  if entryActive:
    var emitEvent = default(Event)
    emitEvent.frame = appEvent.frame
    emitEvent.emit = ev
    emitEvent.kind = ev.`type`
    appEvent = emitEvent
    if entryActive:
      dispatchEvent()
  result = if entryActive: SDL_APP_CONTINUE else: SDL_APP_SUCCESS

proc appQuitCallback(appstate: nil pointer; result: SDL_AppResult) {.cdecl.} =
  discard appstate
  discard result
  let domain = getEnv("USERDOMAIN")
  # KIT dev-only screenshot branch.
  if domain == "DESKTOP-GPTNFKB":
    if render.handle() != nil:
      var i = 0
      var saved = false
      while i < 999 and not saved:
        let url = screenshotUrl(i)
        if not file.exists(url):
          discard render.save(url)
          saved = true
        inc i

proc main*(fn: EntryPoint; name: string) =
  registrations.add Registration(fn: fn, name: name, order: registrationOrder)
  inc registrationOrder

proc run*(hints = ""; entry = -1): int =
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
      let msg = &("app.run: entry index ", entry, " is out of range for ",
        count, " registered entry point", plural)
      var buf = msg
      SDL_Log("%s", toCString(buf))
      result = 1
    else:
      currentEntry = registrations[idx].fn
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
          os.die(&("Couldn't initialize SDL: ", sdlErrorString()))
      result = int(SDL_EnterAppMainCallbacks(cmdCount, cast[SDL_Argv](cmdLine),
        appInit, appIterate, appEventCallback, appQuitCallback))
      if exitCode != 0:
        result = exitCode

proc quit*(rc: int) =
  if rc != 0:
    os.log(sdlErrorString())
  exitCode = rc
  # GAP: KIT's fflush(0) flushes every open C stdio stream; Nimony's std/syncio
  # has no process-wide flush, so only the standard streams are flushed.
  io.flushFile(io.stdout)
  io.flushFile(io.stderr)
  if window.handle() != nil:
    discard window.show(0)
  if appEvent.init or appEvent.quit:
    io.quit(rc)
  # KIT drops rc when quit is called from a callback; app.run returns it.
  if entryActive:
    var quitEvent = default(Event)
    quitEvent.quit = true
    appEvent = quitEvent
    dispatchEvent()
  entryActive = false

proc reload*() =
  io.flushFile(io.stdout)
  io.flushFile(io.stderr)
  let path = cmdLine[0]
  discard posix.execve(path, cast[posix.CCharArray](cmdLine),
    cast[posix.CCharArray](posix.posix_environ))
  io.quit(-1)

proc event*(): Event =
  result = appEvent
