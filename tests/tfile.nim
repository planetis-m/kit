import std/[assertions, syncio, dirs, paths, files]
import kit/file

proc main() {.raises.} =
  createDir(path("nimcache/w1-runtime/tmp"))
  let base = "nimcache/w1-runtime/tmp/"
  let fp = base & "tfile_test.bin"
  discard tryRemoveFile(path(fp))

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

  assert not file.exists(base & "missing.bin")
  assert file.read(base & "missing.bin") == ""
  assert file.size(base & "missing.bin") == 0

  # KIT only reports regular files as existing
  assert not file.exists("nimcache/w1-runtime/tmp")
  assert file.size("nimcache/w1-runtime/tmp") == 0
  assert not file.exists(base & "no_such_dir/file.bin")
  assert not file.write(base & "no_such_dir/file.bin", "x")

  discard tryRemoveFile(path(fp))
  echo "ok"

try:
  main()
except:
  quit "FAILURE: tfile"
