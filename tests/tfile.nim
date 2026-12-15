import std/[assertions, syncio, dirs, paths, files]
import kit/file

proc main() {.raises.} =
  let tmp = path("nimcache/w1-runtime/tmp")
  createDir(tmp)
  let fp = tmp / path("tfile_test.bin")
  discard tryRemoveFile(fp)

  assert not file.exists(fp)
  assert file.size(fp) == 0

  assert file.write(fp, "hello file")
  assert file.exists(fp)
  assert file.size(fp) == 10
  assert file.read(fp) == "hello file"

  # binary data with NUL bytes round-trips exactly
  let bin = "a\x00b\xFFc"
  assert file.write(fp, bin)
  assert file.size(fp) == 5
  assert file.read(fp) == bin

  assert file.write(fp, "hi")
  assert file.size(fp) == 2
  assert file.read(fp) == "hi"

  assert file.write(fp, "")
  assert file.exists(fp)
  assert file.size(fp) == 0
  assert file.read(fp) == ""

  let missing = tmp / path("missing.bin")
  assert not file.exists(missing)
  assert file.read(missing) == ""
  assert file.size(missing) == 0

  # KIT only reports regular files as existing
  assert not file.exists(tmp)
  assert file.size(tmp) == 0
  let bad = tmp / path("no_such_dir") / path("file.bin")
  assert not file.exists(bad)
  assert not file.write(bad, "x")

  discard tryRemoveFile(fp)
  echo "ok"

try:
  main()
except:
  quit "FAILURE: tfile"
