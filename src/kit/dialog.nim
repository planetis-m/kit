## KIT's dialog service: message boxes, prompts and async file dialogs.

import kit/ffi/sdl_core
import kit/ffi/sdl_runtime
import kit/trace

type
  FileSlot* = ref object
    path*: string
    done*: bool

func lowerAscii(c: char): char =
  if c >= 'A' and c <= 'Z':
    result = char(ord(c) + 32)
  else:
    result = c

func containsAsciiCI(text, sub: string): bool =
  result = false
  if sub.len == 0:
    result = true
  elif sub.len <= text.len:
    var i = 0
    var searching = true
    while searching and i + sub.len <= text.len:
      var j = 0
      var matches = true
      while matches and j < sub.len:
        if lowerAscii(text[i + j]) != lowerAscii(sub[j]):
          matches = false
        else:
          inc j
      if matches:
        result = true
        searching = false
      else:
        inc i

func stripBangPrefix(s: string): (string, bool) =
  var i = 0
  while i < s.len and s[i] == '!':
    inc i
  if i == 0:
    result = (s, false)
  else:
    result = (substr(s, i, s.len - 1), true)

proc prompt*(head, body: string; buttons: int; labels: varargs[string]): int =
  let severe = buttons < 0
  let n = if buttons < 0: -buttons else: buttons
  result = 0
  if n >= 1 and n <= 5:
    var callstack = false
    let (headText, headBang) = stripBangPrefix(head)
    var title = headText
    if headBang:
      callstack = true
    let (bodyText, bodyBang) = stripBangPrefix(body)
    var message = bodyText
    if bodyBang:
      callstack = true
    if callstack:
      message = message & "\n\n" & trace(16)

    var texts: array[5, string] = ["", "", "", "", ""]
    var ctexts = default(array[5, nil cstring])
    var btnData = default(array[5, SDL_MessageBoxButtonData])
    for i in 0 ..< n:
      if i < labels.len:
        texts[i] = labels[i]
      else:
        # KIT reads a missing vararg; use "Button" for that undefined case.
        texts[i] = "Button"
      ctexts[i] = toCString(texts[i])
      btnData[i].flags =
        if i == 0: SDL_MESSAGEBOX_BUTTON_RETURNKEY_DEFAULT else: 0'u32
      btnData[i].buttonID = cint(i + 1)
      btnData[i].text = ctexts[i]

    var flags = SDL_MESSAGEBOX_INFORMATION
    if severe or containsAsciiCI(title, "fail") or
        containsAsciiCI(title, "err") or containsAsciiCI(title, "fatal"):
      flags = SDL_MESSAGEBOX_ERROR
    elif containsAsciiCI(title, "warn") or containsAsciiCI(title, "alert") or
        containsAsciiCI(title, "cann") or containsAsciiCI(title, "couldn"):
      flags = SDL_MESSAGEBOX_WARNING

    let titleC = toCString(title)
    let messageC = toCString(message)
    var data = default(SDL_MessageBoxData)
    data.flags = flags
    data.window = nil
    data.title = titleC
    data.message = messageC
    data.numbuttons = cint(n)
    data.buttons = addr btnData[0]
    data.colorScheme = nil

    var buttonId = 0'i32
    let ok = SDL_ShowMessageBox(addr data, addr buttonId)
    # KIT uses SDL_assert_release here, not SDL_CHECK (which would recurse).
    SDL_assert_release(ok)
    if ok and buttonId > 0:
      result = int(buttonId)

proc alert*(msg: string) =
  discard prompt("Alert", msg, 1, "Ok")

proc fatal*(msg: string) =
  discard prompt("Fatal", msg & "\n\n" & trace(16), -1, "Ok")

proc dialogCallback(userdata: pointer; filelist: SDL_DialogFileList;
    filter: cint) {.cdecl.} =
  discard filter
  # KIT's SDL dialog callback runs on SDL's dialog thread and writes through
  # the same userdata pointer.
  let slot = cast[FileSlot](userdata)
  slot.path = ""
  if filelist != nil:
    let files = cast[ptr UncheckedArray[ptr cchar]](filelist)
    if files[0] != nil:
      slot.path = $cast[cstring](files[0])
  # Set done last: the callback runs on SDL's dialog thread, so another thread
  # checking done must see the selected path already published.
  slot.done = true

proc loadfile*(slot: FileSlot) =
  SDL_ShowOpenFileDialog(dialogCallback, cast[pointer](slot), nil, nil, 0'i32,
    nil, false)

proc savefile*(slot: FileSlot) =
  SDL_ShowSaveFileDialog(dialogCallback, cast[pointer](slot), nil, nil, 0'i32,
    nil)

proc folder*(slot: FileSlot) =
  SDL_ShowOpenFolderDialog(dialogCallback, cast[pointer](slot), nil, nil, false)

proc sdlCheck*(ok: bool; expr: string) =
  when not (defined(release) or defined(danger)):
    if not ok:
      let err = SDL_GetError()
      let errStr = if err == nil: "" else: $err
      discard prompt("Fatal", expr & "\n" & errStr & "\n\n" & trace(16),
        1, "Ok")
