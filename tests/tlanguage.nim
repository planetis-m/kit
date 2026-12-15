import std/[assertions, dirs, files, syncio]
import kit/language

proc addU32(s: var string; v: uint32) =
  s.add char(int(v and 0xFF))
  s.add char(int((v shr 8) and 0xFF))
  s.add char(int((v shr 16) and 0xFF))
  s.add char(int((v shr 24) and 0xFF))

proc load(file: Path): ErrorCode =
  # The code importLanguage raised, or Success.
  try:
    importLanguage(file)
    result = Success
  except ErrorCode as e:
    result = e

block load_and_translate:
  assert load(path("tests/data/lang_a.mo")) == Success
  assert translateText("hello") == "bonjour"
  assert translateText("world") == "monde"
  assert translateText("missing") == "[[missing]]"

block reload_replaces_table:
  assert load(path("tests/data/lang_b.mo")) == Success
  assert translateText("hello") == "hallo"
  assert translateText("goodbye") == "au revoir"
  assert translateText("world") == "[[world]]"

block missing_file:
  # KIT clears the table before reading, so a failed load leaves it empty.
  assert load(path("tests/data/no_such_file.mo")) == IOError
  assert translateText("hello") == "[[hello]]"
  assert translateText("goodbye") == "[[goodbye]]"

block not_a_mo_file:
  assert load(path("tests/data/lang_a.mo")) == Success
  assert load(path("tests/data/lang_a.po")) == SyntaxError
  assert translateText("hello") == "[[hello]]"
  assert load(path("tests/data/no_such_file.mo")) == IOError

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
  assert load(moPath) == Success
  assert translateText("abc") == "xyz"
  assert translateText("abcdef") == "[[abcdef]]"

proc writeMo(name: string; mo: string): Path =
  result = path("nimcache/w10-fix-rt/tmp") / path(name)
  try:
    createDir(path("nimcache/w10-fix-rt/tmp"))
    writeFile($result, mo)
  except:
    quit "FAILURE: tlanguage"

proc moHeader(numStrings, keysTable, valuesTable: uint32): string =
  result = ""
  addU32(result, 0x950412de'u32)
  addU32(result, 0)
  addU32(result, numStrings)
  addU32(result, keysTable)
  addU32(result, valuesTable)

block no_strings:
  # A .mo file with no strings is valid and leaves the table empty.
  assert load(writeMo("lang_empty.mo", moHeader(0, 20, 20))) == Success
  assert translateText("k") == "[[k]]"

block count_past_tables_stops:
  # Two strings are declared, but the second value entry would start past the
  # end of the data, so loading stops there and keeps the first entry.
  var mo = moHeader(2, 20, 28)
  addU32(mo, 1)
  addU32(mo, 36)
  addU32(mo, 1)
  addU32(mo, 38)
  mo.add "k\0v\0"
  let moPath = writeMo("lang_short.mo", mo)
  assert load(moPath) == Success
  assert translateText("k") == "v"

block string_ends_at_data_end:
  # The value runs to the last byte of the file with no NUL after it.
  var mo = moHeader(1, 20, 28)
  addU32(mo, 1)
  addU32(mo, 36)
  addU32(mo, 2)
  addU32(mo, 38)
  mo.add "k\0vw"
  let moPath = writeMo("lang_tail.mo", mo)
  assert load(moPath) == Success
  assert translateText("k") == "vw"

echo "ok"
