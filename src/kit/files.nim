## KIT's file locations: user folders, title-storage files and async file
## dialogs. Home, config, data, cache and temp come from `std/appdirs`,
## re-exported; the working directory is `std/paths` `getCurrentDir`.

{.feature: "assumeSync".}

import std/[algorithm, opt, strutils]
import std/appdirs
import std/os as stdos
import std/paths
import kit/ffi/[sdl_core, sdl_runtime, sdl_system]
import kit/private/sdllog

export appdirs, opt

proc userFolder(folder: SDL_Folder): Opt[Path] =
  # SDL returns NULL when the platform has no such folder.
  let dir = SDL_GetUserFolder(folder)
  if dir == nil:
    result = none[Path]()
  else:
    result = some(path($dir))

proc desktopFolder*(): Opt[Path] =
  result = userFolder(SDL_FOLDER_DESKTOP)

proc documentsFolder*(): Opt[Path] =
  result = userFolder(SDL_FOLDER_DOCUMENTS)

proc downloadsFolder*(): Opt[Path] =
  result = userFolder(SDL_FOLDER_DOWNLOADS)

proc musicFolder*(): Opt[Path] =
  result = userFolder(SDL_FOLDER_MUSIC)

proc picturesFolder*(): Opt[Path] =
  result = userFolder(SDL_FOLDER_PICTURES)

proc sharedFolder*(): Opt[Path] =
  result = userFolder(SDL_FOLDER_PUBLICSHARE)

proc savedGamesFolder*(): Opt[Path] =
  result = userFolder(SDL_FOLDER_SAVEDGAMES)

proc screenshotsFolder*(): Opt[Path] =
  result = userFolder(SDL_FOLDER_SCREENSHOTS)

proc templatesFolder*(): Opt[Path] =
  result = userFolder(SDL_FOLDER_TEMPLATES)

proc videosFolder*(): Opt[Path] =
  result = userFolder(SDL_FOLDER_VIDEOS)

proc installFolder*(): Path =
  # GAP: std/os getAppDir returns a string path, because it has no Path
  # result yet; see https://github.com/planetis-m/nimony-bugs-llms/issues/948.
  result = path(stdos.getAppDir())

proc storageFolder*(company, appname: string): Path {.raises.} =
  ## The app's writable data folder, created if missing. Raises `IOError`
  ## when SDL can't find or create it.
  var company = company
  var appname = appname
  let pref = SDL_GetPrefPath(toCString(company), toCString(appname))
  if pref == nil:
    sdlFail(IOError, "storageFolder: " & $SDL_GetError())
  result = path($cast[cstring](pref))
  SDL_free(pref)

var storage: StoragePtr = nil

proc titleFiles*(filter = "*"): seq[Path] {.raises.} =
  ## Files in title storage whose relative path matches the glob `filter`
  ## (SDL's storage glob, case ignored): `*` and `?` stay within one path
  ## part, so `*/name.txt` finds `name.txt` one folder down. Raises `IOError`
  ## when the storage or an entry can't be read.
  result = @[]
  if storage == nil:
    storage = SDL_OpenTitleStorage(nil, 0)
    if storage == nil:
      sdlFail(IOError, "titleFiles: " & $SDL_GetError())
  var filter = filter
  var count = cint(0)
  let entries = SDL_GlobStorageDirectory(storage, "", toCString(filter),
    SDL_GLOB_CASEINSENSITIVE, addr count)
  if entries == nil:
    sdlFail(IOError, "titleFiles: " & $SDL_GetError())
  defer: SDL_free(cast[nil pointer](entries))
  for i in 0 ..< int(count):
    let entry = cast[cstring](entries[i])
    let name = $entry
    if not name.startsWith("."):
      var info {.noinit.}: SDL_PathInfo
      if not SDL_GetStoragePathInfo(storage, entry, addr info):
        sdlFail(IOError, "titleFiles: " & name & ": " & $SDL_GetError())
      if info.`type` != SDL_PATHTYPE_DIRECTORY:
        result.add path(name)
  sort(result, proc (a, b: Path): int = cmpIgnoreCase($a, $b))

type
  FileSlot* = ref object
    path*: Path
    done*: bool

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

proc openFileDialog*(slot: FileSlot) =
  SDL_ShowOpenFileDialog(dialogCallback, cast[pointer](slot), nil, nil, 0,
    nil, false)

proc saveFileDialog*(slot: FileSlot) =
  SDL_ShowSaveFileDialog(dialogCallback, cast[pointer](slot), nil, nil, 0,
    nil)

proc openFolderDialog*(slot: FileSlot) =
  SDL_ShowOpenFolderDialog(dialogCallback, cast[pointer](slot), nil, nil, false)
