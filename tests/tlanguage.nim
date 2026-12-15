import std/[syncio, assertions, dirs, files]
import kit/language

proc addU32(s: var string; v: uint32) =
  s.add char(int(v and 0xFF))
  s.add char(int((v shr 8) and 0xFF))
  s.add char(int((v shr 16) and 0xFF))
  s.add char(int((v shr 24) and 0xFF))

block load_and_translate:
  assert language.load(path("tests/data/lang_a.mo"))
  assert language.translate("hello") == "bonjour"
  assert language.translate("world") == "monde"
  assert language.translate("missing") == "[[missing]]"

block reload_replaces_table:
  assert language.load(path("tests/data/lang_b.mo"))
  assert language.translate("hello") == "hallo"
  assert language.translate("goodbye") == "au revoir"
  assert language.translate("world") == "[[world]]"

block missing_file:
  # KIT clears the table before reading, so a failed load leaves it empty.
  assert not language.load(path("tests/data/no_such_file.mo"))
  assert language.translate("hello") == "[[hello]]"
  assert language.translate("goodbye") == "[[goodbye]]"

block not_a_mo_file:
  assert language.load(path("tests/data/lang_a.mo"))
  assert not language.load(path("tests/data/lang_a.po"))
  assert language.translate("hello") == "[[hello]]"
  assert not language.load(path("tests/data/no_such_file.mo"))

block length_fields_bound_strings:
  # Each string declares 3 bytes though the backing data continues to a later
  # NUL; the length word bounds the read.
  let moPath = path("nimcache/w10-fix-rt/tmp/lang_len.mo")
  try:
    createDir(path("nimcache/w10-fix-rt/tmp"))
    var mo = ""
    addU32(mo, 0x950412de'u32)
    addU32(mo, 0)
    addU32(mo, 1)
    addU32(mo, 28)
    addU32(mo, 36)
    addU32(mo, 0)
    addU32(mo, 0)
    addU32(mo, 3)
    addU32(mo, 44)
    addU32(mo, 3)
    addU32(mo, 51)
    mo.add "abcdef\0xyz123\0"
    writeFile($moPath, mo)
  except:
    quit "FAILURE: tlanguage"
  assert language.load(moPath)
  assert language.translate("abc") == "xyz"
  assert language.translate("abcdef") == "[[abcdef]]"

echo "ok"
