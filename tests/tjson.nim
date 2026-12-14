import std/[syncio, assertions]
import kit/json

const json5Doc = "  /* json5 */ // comment\n" &
  "  abc: 42.67, def: true, integer:0x100 \n" &
  "  huge: 2.2239333e5, \n" &
  "  hello: 'world /*comment in string*/ //again', \n" &
  "  children : { a: 1, b: 2, c: 3 },\n" &
  "  array: [+1,2,-3,4,5],    \n" &
  "  invalids : [ nan, NaN, -nan, -NaN, inf, Infinity, -inf, -Infinity ],"

const strictDoc = "{\n" &
  "  \"abc\": 42.67,\n" &
  "  \"def\": true,\n" &
  "  \"integer\": 256,\n" &
  "  \"huge\": 2.2239333e5,\n" &
  "  \"hello\": \"world /*comment in string*/ //again\",\n" &
  "  \"children\": { \"a\": 1, \"b\": 2, \"c\": 3 },\n" &
  "  \"array\": [1, 2, -3, 4, 5],\n" &
  "  \"invalids\": [1e999, -1e999, null, 4, 5, 6, 7, 8]\n" &
  "}"

block json5_gap:
  # GAP: std/json rejects JSON5 unquoted keys, single-quoted strings, hex and
  # leading-plus numbers, NaN/Infinity and braceless objects, so KIT's JSON5
  # AUTOTEST document is refused.
  assert not json.push(json5Doc)
  assert not json.node("/abc")
  assert json.integer("/abc") == 0
  assert json.floating("/abc") == 0.0
  assert json.str("/abc") == ""
  assert json.count("/abc") == 0

block kit_autotest_strict:
  assert json.push(strictDoc)
  assert json.floating("/abc") == 42.67
  assert json.integer("/def") == 1
  assert json.integer("/integer") == 0x100
  assert json.floating("/huge") > 2.22e5
  assert json.str("/hello").len == 35
  assert json.integer("/children/a") == 1
  assert json.integer("/children.b") == 2
  assert json.integer("/children[c]") == 3
  assert json.integer("/array[2]") == -3
  assert json.count("/invalids") == 8
  # Strict JSON has no NaN literal; 1e999 parses as +Infinity in std/json.
  assert json.floating("/invalids[0]") > 1e300
  assert json.floating("/invalids[1]") < -1e300
  assert json.str("/invalids[2]") == ""
  assert json.integer("/invalids[2]") == 0
  assert not json.node("/non_existing")

block value_contract:
  assert json.floating("/children/a") == 1.0
  assert json.integer("/non_existing") == 0
  assert json.floating("/non_existing") == 0.0
  assert json.str("/non_existing") == ""
  assert json.count("/non_existing") == 0
  assert not json.node("/non_existing")
  assert json.str("/abc") == ""
  assert json.count("/array") == 5
  assert json.pop()
  assert not json.pop()

block stack_behaviour:
  assert json.push("{\"a\": 1}")
  assert json.push("{\"a\": 2, \"b\": [10, 20]}")
  assert json.integer("/a") == 2
  assert json.integer("/b[1]") == 20
  assert json.pop()
  assert json.integer("/a") == 1
  assert not json.node("/b")
  assert json.pop()
  assert not json.pop()
  assert json.integer("/a") == 0
  assert json.floating("/a") == 0.0
  assert json.str("/a") == ""
  assert json.count("/a") == 0
  assert not json.node("/a")

block object_numeric_component:
  # KIT indexes object members by position when a path component starts with a digit.
  assert json.push("{\"a\": 11, \"b\": 22}")
  assert json.integer("/0") == 11
  assert json.integer("/1") == 22
  assert not json.node("/2")
  assert json.pop()

block pushf_behaviour:
  assert json.pushf("tests/data/strict.json")
  assert json.floating("/abc") == 42.67
  assert json.integer("/integer") == 0x100
  assert json.pop()
  assert json.pushf("tests/data/tiny.json")
  assert json.str("/greeting") == "hi"
  assert json.integer("/n") == 7
  assert json.pop()
  # KIT's missing-file path is UB (strdup(NULL)); the port returns false and
  # leaves the stack unchanged.
  assert json.push("{\"keep\": 5}")
  assert not json.pushf("tests/data/no_such_file.json")
  assert json.integer("/keep") == 5
  assert json.pop()
  assert not json.pushf("tests/data/no_such_file.json")
  assert not json.node("/keep")
  assert not json.pop()

echo "ok"
