import std/[assertions, files, paths, strutils, syncio]
from std/dirs import createDir, removeDir
import kit/[files]
import kit/ffi/sdl_core

proc checkFolder(p: Path) =
  assert $p != ""
  let joined = $(p / path("x"))
  assert joined.endsWith("/x") and "//" notin joined

proc checkFolder(dir: Opt[Path]) =
  # A folder the platform doesn't have is none, never an empty path.
  case dir
  of Some(p): checkFolder(p)
  of None(): discard

proc archiveCleanup(base: Path) {.raises.} =
  discard tryRemoveFile(base / path("kitplatform_A.txt"))
  discard tryRemoveFile(base / path("kitplatform_b.txt"))
  discard tryRemoveFile(base / path(".kitplatform_hidden.txt"))
  discard tryRemoveFile(base / path("kitplatform_subdir") /
    path("kitplatform_sub.txt"))
  removeDir(base / path("kitplatform_subdir"))

proc main() {.raises.} =
  assert SDL_Init(SDL_INIT_VIDEO)

  # titleFiles: entries live in the executable's folder (title storage)
  let base = installFolder()
  assert $base != ""
  checkFolder(base)
  archiveCleanup(base)
  writeFile($(base / path("kitplatform_A.txt")), "a")
  writeFile($(base / path("kitplatform_b.txt")), "b")
  writeFile($(base / path(".kitplatform_hidden.txt")), "h")
  createDir(base / path("kitplatform_subdir"))
  writeFile($(base / path("kitplatform_subdir") /
    path("kitplatform_sub.txt")), "s")

  let filtered = titleFiles("kitplatform_*.txt")
  assert filtered == @[path("kitplatform_A.txt"), path("kitplatform_b.txt")]
  assert titleFiles("KITPLATFORM_*.TXT") == filtered
  assert titleFiles(".kitplatform_hidden.txt").len == 0
  assert titleFiles("*kitplatform_subdir*").len == 0
  assert titleFiles("*/kitplatform_sub.txt") ==
    @[path("kitplatform_subdir") / path("kitplatform_sub.txt")]

  let all = titleFiles()
  assert all == titleFiles("*")
  var idxA = -1
  var idxB = -1
  for i in 0 ..< all.len:
    let entry = all[i]
    let name = $entry
    assert name.len > 0 and name[0] != '.'
    assert entry != path("kitplatform_subdir")
    if entry == path("kitplatform_A.txt"):
      idxA = i
    elif entry == path("kitplatform_b.txt"):
      idxB = i
  assert idxA >= 0 and idxB >= 0 and idxA < idxB
  archiveCleanup(base)

  # folder: current directory, base path, user folders and storage
  let cwd = getCurrentDir()
  assert $cwd != ""
  checkFolder(cwd)
  assert $getHomeDir() != ""
  assert $getConfigDir() != ""
  assert $getDataDir() != ""
  assert $getCacheDir() != ""
  assert $getTempDir() != ""
  checkFolder(desktopFolder())
  checkFolder(documentsFolder())
  checkFolder(downloadsFolder())
  checkFolder(musicFolder())
  checkFolder(picturesFolder())
  checkFolder(sharedFolder())
  checkFolder(savedGamesFolder())
  checkFolder(screenshotsFolder())
  checkFolder(templatesFolder())
  checkFolder(videosFolder())
  assert installFolder() == base
  let pref = storageFolder("kit-nimony-test", "w1-platform")
  let prefName = $pref
  assert prefName.len > 0
  checkFolder(pref)
  assert prefName.find("w1-platform") >= 0
  removeDir(pref)

  # file dialog slots hold the selected path and completion flag
  let slot = FileSlot(path: path(""), done: false)
  assert slot.path == path("")
  assert not slot.done
  slot.path = path("some/path")
  slot.done = true
  assert slot.path == path("some/path") and slot.done

  SDL_Quit()
  echo "ok"

try:
  main()
except:
  quit "FAILURE: tfiles"
