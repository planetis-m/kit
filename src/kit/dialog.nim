## KIT's dialog service: message boxes, prompts and async file dialogs.

import std/syncio
import std/paths
import kit/ffi/sdl_core
import kit/ffi/sdl_runtime
import kit/trace

type
  Severity* {.pure.} = enum
    Error = 0x10
    Warning = 0x20
    Info = 0x40

  FileSlot* = ref object
    path*: Path
    done*: bool

proc prompt*(title, message: string; labels: openArray[string];
    severity = Info; callstack = false): int =
  ## Shows a message box with up to five buttons and returns the 1-based
  ## index of the one pressed; 0 when there are no labels or more than five.
  result = 0
  if labels.len >= 1 and labels.len <= 5:
    var msg = message
    if callstack:
      msg = msg & "\n\n" & trace(16)

    var texts: array[5, string] = ["", "", "", "", ""]
    var btnData = default(array[5, SDL_MessageBoxButtonData])
    for i in 0 ..< labels.len:
      texts[i] = labels[i]
      btnData[i].flags =
        if i == 0: SDL_MESSAGEBOX_BUTTON_RETURNKEY_DEFAULT else: 0
      btnData[i].buttonID = cint(i + 1)
      btnData[i].text = toCString(texts[i])

    var data = default(SDL_MessageBoxData)
    var titleC = title
    var msgC = msg
    data.flags = SDL_MessageBoxFlags(ord(severity))
    data.window = nil
    data.title = toCString(titleC)
    data.message = toCString(msgC)
    data.numbuttons = cint(labels.len)
    data.buttons = addr btnData[0]
    data.colorScheme = nil

    var buttonId: cint = 0
    let ok = SDL_ShowMessageBox(addr data, addr buttonId)
    # KIT uses SDL_assert_release here, not SDL_CHECK (which would recurse).
    SDL_assert_release(ok)
    if ok and buttonId > 0:
      result = int(buttonId)

proc alert*(msg: string) =
  discard prompt("Alert", msg, ["Ok"], Warning)

proc fatal*(msg: string) {.noreturn.} =
  writeLine(stderr, msg)
  discard prompt("Fatal", msg, ["Ok"], Error, callstack = true)
  quit(1)

proc dialogCallback(userdata: pointer; filelist: SDL_DialogFileList;
    filter: cint) {.cdecl.} =
  discard filter
  # KIT's SDL dialog callback runs on SDL's dialog thread and writes through
  # the same userdata pointer.
  let slot = cast[FileSlot](userdata)
  slot.path = path("")
  if filelist != nil:
    let files = cast[ptr UncheckedArray[ptr cchar]](filelist)
    slot.path = path($cast[cstring](files[0]))
  # Set done last: the callback runs on SDL's dialog thread, so another thread
  # checking done must see the selected path already published.
  slot.done = true

proc openFile*(slot: FileSlot) =
  SDL_ShowOpenFileDialog(dialogCallback, cast[pointer](slot), nil, nil, 0,
    nil, false)

proc saveFile*(slot: FileSlot) =
  SDL_ShowSaveFileDialog(dialogCallback, cast[pointer](slot), nil, nil, 0,
    nil)

proc openFolder*(slot: FileSlot) =
  SDL_ShowOpenFolderDialog(dialogCallback, cast[pointer](slot), nil, nil, false)
