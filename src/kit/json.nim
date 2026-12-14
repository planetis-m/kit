## `json` — KIT's JSON query service on top of Nimony's `std/json`.
##
## KIT's original backend (3rd_json5) parses a permissive JSON5 dialect and
## keeps a thread-local stack of parsed documents. The port keeps the stack and
## query behaviour on `std/json`.

import std/[json as stdjson, opt]
import kit/file

{.feature: "assumeSync".}

var docs {.threadvar.}: seq[stdjson.JsonTree]

const PathDelims = {'/', '[', '.', ']'}

# Iterator: split a path on the same delimiters as KIT's each_string("/[.]").
# Empty components from leading, trailing or repeated delimiters are skipped.
# KIT bug: glibc strsep keeps a trailing empty token after `]`, making
# bracketed lookups miss on Linux; skipping empties gives the behaviour KIT's
# own AUTOTEST expects (and Windows KIT has).
iterator pathSegments(key: string): string =
  var start = 0
  for i in 0 ..< key.len:
    if key[i] in PathDelims:
      if i > start:
        yield substr(key, start, i - 1)
      start = i + 1
  if start < key.len:
    yield substr(key, start, key.len - 1)

# C atoi: leading whitespace, optional sign, then leading decimal digits.
# Anything unparsed yields 0.
func atoiPrefix(s: string): int =
  var i = 0
  while i < s.len and s[i] in {' ', '\t', '\n', '\r', '\v', '\f'}:
    inc i
  var neg = false
  if i < s.len and s[i] in {'+', '-'}:
    neg = s[i] == '-'
    inc i
  var val = 0
  var any = false
  while i < s.len and s[i] in {'0'..'9'}:
    any = true
    val = val * 10 + ord(s[i]) - ord('0')
    inc i
  if not any:
    result = 0
  elif neg:
    result = -val
  else:
    result = val

proc arrayAt(n: stdjson.JsonNode; idx: int): Opt[stdjson.JsonNode] =
  result = none[stdjson.JsonNode]()
  if idx >= 0:
    var i = 0
    for item in stdjson.items(n):
      if i == idx:
        return some(item)
      inc i

proc objectAt(n: stdjson.JsonNode; key: string): Opt[stdjson.JsonNode] =
  result = none[stdjson.JsonNode]()
  # KIT: a path component starting with a digit indexes an object's members by
  # position instead of looking the key up by name.
  let byIndex = key.len > 0 and key[0] in {'0'..'9'}
  let wanted = if byIndex: atoiPrefix(key) else: 0
  var i = 0
  for k, v in stdjson.pairs(n):
    if byIndex:
      if i == wanted:
        return some(v)
    else:
      if k == key:
        return some(v)
    inc i

proc resolve(key: string): Opt[stdjson.JsonNode] =
  result = none[stdjson.JsonNode]()
  if docs.len == 0:
    return
  var cur = docs[docs.len - 1].root
  var ok = true
  for seg in pathSegments(key):
    if ok:
      case stdjson.kind(cur)
      of stdjson.JArray:
        # KIT: array lookup uses atoi on the component. KIT bug / C UB: an
        # out-of-range index reads past the array; the port treats it as
        # missing.
        let found = arrayAt(cur, atoiPrefix(seg))
        case found
        of Some(v):
          cur = v
        of None():
          ok = false
      of stdjson.JObject:
        let found = objectAt(cur, seg)
        case found
        of Some(v):
          cur = v
        of None():
          ok = false
      else:
        ok = false
  if ok:
    result = some(cur)

proc push*(source: string): bool =
  result = false
  # GAP: std/json rejects JSON5 unquoted keys, single-quoted strings, hex and
  # leading-plus numbers, NaN/Infinity and braceless/empty documents; KIT
  # accepts them.
  var tree = stdjson.parseJson(source)
  if not stdjson.hasError(tree):
    docs.add move(tree)
    result = true

proc pushf*(pathfile: string): bool =
  # KIT's json_pushf passes file.read's NULL to json_push, which calls
  # SDL_strdup(NULL) (libc strdup(NULL) on Linux: C UB). The port reads ""
  # for a missing file and push("") refuses it, leaving the stack unchanged.
  result = push(file.read(pathfile))

proc pop*(): bool =
  result = false
  if docs.len > 0:
    discard docs.pop()
    result = true

proc node*(pathkey: string): bool =
  case resolve(pathkey)
  of Some(_):
    result = true
  of None():
    result = false

proc integer*(pathkey: string): int =
  result = 0
  case resolve(pathkey)
  of Some(n):
    case stdjson.kind(n)
    of stdjson.JInt:
      result = int(stdjson.getInt(n))
    of stdjson.JBool:
      if stdjson.getBool(n):
        result = 1
      else:
        result = 0
    else:
      # KIT bug: the union read in json_get turns a real or string node's
      # bits (or pointer) into an integer. Only bool true/false is meaningful
      # and kept; other non-integers map to 0.
      discard
  of None():
    discard

proc floating*(pathkey: string): float64 =
  result = 0.0
  case resolve(pathkey)
  of Some(n):
    case stdjson.kind(n)
    of stdjson.JFloat, stdjson.JInt:
      result = stdjson.getFloat(n)
    else:
      discard
  of None():
    discard

proc str*(pathkey: string): string =
  result = ""
  case resolve(pathkey)
  of Some(n):
    if stdjson.kind(n) == stdjson.JString:
      result = stdjson.getStr(n)
  of None():
    discard

proc count*(pathkey: string): int =
  result = 0
  case resolve(pathkey)
  of Some(n):
    result = stdjson.len(n)
  of None():
    discard
