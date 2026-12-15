## KIT's file locations: user folders, title-storage files and async file
## dialogs. Home, config, data, cache and temp come from `std/appdirs`,
## re-exported; the working directory is `std/paths` `getCurrentDir`.

{.feature: "assumeSync".}

import std/[algorithm, strutils]
import std/appdirs
import std/paths
import std/os as stdos
import kit/ffi/[sdl_core, sdl_runtime, sdl_system]
import kit/private/sdllog

export appdirs

proc userFolder(folder: SDL_Folder): Path =
  result = path($SDL_GetUserFolder(folder))
  result.normalizePathEnd(trailingSep = false)

proc desktopDir*(): Path =
  result = userFolder(SDL_FOLDER_DESKTOP)

proc documentsDir*(): Path =
  result = userFolder(SDL_FOLDER_DOCUMENTS)

proc downloadsDir*(): Path =
  result = userFolder(SDL_FOLDER_DOWNLOADS)

proc musicDir*(): Path =
  result = userFolder(SDL_FOLDER_MUSIC)

proc picturesDir*(): Path =
  result = userFolder(SDL_FOLDER_PICTURES)

proc sharedDir*(): Path =
  result = userFolder(SDL_FOLDER_PUBLICSHARE)

proc savedGamesDir*(): Path =
  result = userFolder(SDL_FOLDER_SAVEDGAMES)

proc screenshotsDir*(): Path =
  result = userFolder(SDL_FOLDER_SCREENSHOTS)

proc templatesDir*(): Path =
  result = userFolder(SDL_FOLDER_TEMPLATES)

proc videosDir*(): Path =
  result = userFolder(SDL_FOLDER_VIDEOS)

proc installDir*(): Path =
  # GAP: std/os getAppDir returns a string path, because it has no Path
  # result yet; see docs/bugs/std-path-overloads.md.
  result = path(stdos.getAppDir())
  result.normalizePathEnd(trailingSep = false)

proc storageDir*(company, appname: string): Path =
  var company = company
  var appname = appname
  let pref = SDL_GetPrefPath(toCString(company), toCString(appname))
  result = path($cast[cstring](pref))
  SDL_free(pref)
  result.normalizePathEnd(trailingSep = false)

var storage: StoragePtr = nil

proc titleFiles*(filter = "*"): seq[Path] =
  ## Files in title storage whose relative path matches the glob `filter`
  ## (SDL's storage glob, case ignored): `*` and `?` stay within one path
  ## part, so `*/name.txt` finds `name.txt` one folder down.
  result = @[]
  if storage == nil:
    storage = SDL_OpenTitleStorage(nil, 0)
    if storage == nil:
      sdlLog(&("Unable to open storage ", $SDL_GetError()))
      return
  var filter = filter
  var count = cint(0)
  let entries = SDL_GlobStorageDirectory(storage, "", toCString(filter),
    SDL_GLOB_CASEINSENSITIVE, addr count)
  if entries == nil:
    return
  for i in 0 ..< int(count):
    let entry = cast[cstring](entries[i])
    let name = $entry
    if not name.startsWith("."):
      var info {.noinit.}: SDL_PathInfo
      if not SDL_GetStoragePathInfo(storage, entry, addr info):
        sdlLog(&("GetStoragePathInfo failed (", name, "): ",
          $SDL_GetError()))
      elif info.`type` != SDL_PATHTYPE_DIRECTORY:
        result.add path(name)
  SDL_free(cast[nil pointer](entries))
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
