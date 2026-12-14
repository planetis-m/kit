import std/[syncio, assertions]
import kit/language

block load_and_translate:
  assert language.load("tests/data/lang_a.mo")
  assert language.translate("hello") == "bonjour"
  assert language.translate("world") == "monde"
  assert language.translate("missing") == "[[missing]]"

block reload_replaces_table:
  assert language.load("tests/data/lang_b.mo")
  assert language.translate("hello") == "hallo"
  assert language.translate("goodbye") == "au revoir"
  assert language.translate("world") == "[[world]]"

block missing_file:
  # KIT clears the table before reading, so a failed load leaves it empty.
  assert not language.load("tests/data/no_such_file.mo")
  assert language.translate("hello") == "[[hello]]"
  assert language.translate("goodbye") == "[[goodbye]]"

block not_a_mo_file:
  assert language.load("tests/data/lang_a.mo")
  assert not language.load("tests/data/lang_a.po")
  assert language.translate("hello") == "[[hello]]"
  assert not language.load("tests/data/no_such_file.mo")

echo "ok"
