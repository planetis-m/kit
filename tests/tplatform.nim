import std/[assertions, syncio, dirs, files, strutils]
import kit/[archive, battery, clipboard, dll, folder, locale, user]
import kit/ffi/[sdl_core, sdl_system]

proc checkFolder(p: string) =
  if p.len > 0:
    assert p[p.len - 1] == '/'

proc isDate(d: string): bool =
  result = d.len == 10
  if result:
    for i in 0 ..< d.len:
      if d[i] == '/':
        discard
      elif d[i] < '0' or d[i] > '9':
        result = false

proc archiveCleanup(base: string) {.raises.} =
  discard tryRemoveFile(path(base & "kitplatform_A.txt"))
  discard tryRemoveFile(path(base & "kitplatform_b.txt"))
  discard tryRemoveFile(path(base & ".kitplatform_hidden.txt"))
  discard tryRemoveFile(path(base & "kitplatform_subdir/kitplatform_sub.txt"))
  removeDir(path(base & "kitplatform_subdir"))

proc main() {.raises.} =
  assert SDL_Init(SDL_INIT_VIDEO)

  # archive: entries live in the executable's folder (title storage)
  let base = folder.install()
  assert base.len > 0
  assert base[base.len - 1] == '/'
  archiveCleanup(base)
  writeFile(base & "kitplatform_A.txt", "a")
  writeFile(base & "kitplatform_b.txt", "b")
  writeFile(base & ".kitplatform_hidden.txt", "h")
  createDir(path(base & "kitplatform_subdir"))
  writeFile(base & "kitplatform_subdir/kitplatform_sub.txt", "s")

  let filtered = archive.dir("kitplatform_*.txt")
  assert filtered == @["kitplatform_A.txt", "kitplatform_b.txt"]
  assert archive.dir("KITPLATFORM_*.TXT") == filtered
  assert archive.dir(".kitplatform_hidden.txt").len == 0
  assert archive.dir("*kitplatform_subdir*").len == 0
  assert archive.dir("**kitplatform_sub.txt") ==
    @["kitplatform_subdir/kitplatform_sub.txt"]

  let all = archive.dir()
  assert all == archive.dir("*")
  var idxA = -1
  var idxB = -1
  for i in 0 ..< all.len:
    let entry = all[i]
    assert entry.len > 0 and entry[0] != '.'
    assert entry != "kitplatform_subdir"
    if entry == "kitplatform_A.txt":
      idxA = i
    elif entry == "kitplatform_b.txt":
      idxB = i
  assert idxA >= 0 and idxB >= 0 and idxA < idxB
  archiveCleanup(base)

  # battery: values are non-negative and percentage is in range
  assert battery.time() >= 0
  let pct = battery.power()
  assert pct >= 0 and pct <= 100
  discard battery.inuse()

  # clipboard: empty() reports whether the clipboard has no text
  clipboard.set("kit platform clipboard test")
  var clipboardOk = clipboard.get() == "kit platform clipboard test"
  if clipboardOk:
    assert not clipboard.empty()
    clipboard.set("")
    assert clipboard.get() == ""
    assert clipboard.empty()

  # dll: cache loads (including failure), load symbols, unload
  let libFile = "libSDL3.so.0"
  assert dll.load(libFile, "SDL_GetVersion") != nil
  assert dll.load(libFile, "SDL_GetError") != nil
  assert dll.load(libFile, "kit_missing_symbol_xyz") == nil
  dll.unload(libFile)
  assert dll.load(libFile, "SDL_GetVersion") != nil
  dll.unload(libFile)
  let missingLib = "libkit_nimony_missing.so.0"
  assert dll.load(missingLib, "anything") == nil
  assert dll.load(missingLib, "anything") == nil
  dll.unload(missingLib)
  assert dll.load(missingLib, "anything") == nil
  dll.unload("libkit_never_loaded.so.0")

  # folder: current directory, base path, user folders and storage
  let cwd = $getCurrentDir()
  let working = folder.working()
  assert working.len > 0
  assert working[working.len - 1] == '/'
  if cwd.len > 0 and cwd[cwd.len - 1] == '/':
    assert working == cwd
  else:
    assert working == cwd & "/"
  checkFolder(folder.home())
  checkFolder(folder.desktop())
  checkFolder(folder.documents())
  checkFolder(folder.downloads())
  checkFolder(folder.music())
  checkFolder(folder.pictures())
  checkFolder(folder.shared())
  checkFolder(folder.savedgames())
  checkFolder(folder.screenshots())
  checkFolder(folder.templates())
  checkFolder(folder.videos())
  assert folder.install() == base
  let pref = folder.storage("kit-nimony-test", "w1-platform")
  assert pref.len > 0 and pref[pref.len - 1] == '/'
  assert pref.find("w1-platform") >= 0
  removeDir(path(pref))

  # locale: date is 10 chars in one of KIT's three date orders; time is
  # 24-hour HH:MM:SS or 12-hour 01..12:MM:SS am/pm
  let date = locale.date()
  assert isDate(date)
  var slashCount = 0
  var slashFirst = -1
  var slashSecond = -1
  for i in 0 ..< date.len:
    if date[i] == '/':
      inc slashCount
      if slashFirst < 0:
        slashFirst = i
      else:
        slashSecond = i
  assert slashCount == 2
  assert (slashFirst == 2 and slashSecond == 5) or
    (slashFirst == 4 and slashSecond == 7)

  let time = locale.time()
  assert time.len == 8 or time.len == 11
  assert time[2] == ':' and time[5] == ':'
  for i in [0, 1, 3, 4, 6, 7]:
    assert time[i] >= '0' and time[i] <= '9'
  let timeHour = (ord(time[0]) - ord('0')) * 10 + (ord(time[1]) - ord('0'))
  if time.len == 11:
    assert timeHour >= 1 and timeHour <= 12
    assert time[8] == ' '
    assert time[10] == 'm' and (time[9] == 'a' or time[9] == 'p')
  else:
    assert timeHour >= 0 and timeHour <= 23

  # user: first preferred locale (skip when the environment provides none)
  let rawList = SDL_GetPreferredLocales(nil)
  if rawList != nil:
    SDL_free(cast[nil pointer](rawList))
    let lang = user.language()
    let country = user.country()
    assert lang.len > 0
    assert lang.find('_') < 0 and lang.find('.') < 0
    assert country.find('_') < 0 and country.find('.') < 0

  SDL_Quit()
  if clipboardOk:
    echo "ok"
  else:
    echo "skip: dummy video driver has no clipboard"

try:
  main()
except:
  quit "FAILURE: tplatform"
