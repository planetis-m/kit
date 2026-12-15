## `language` — KIT's `.mo` translation table (kit.c 532-552).
##
## Reads GNU gettext `.mo` files (magic 0x950412de, revision 0, little-endian)
## into a thread-local table and looks keys up with `translateText`.

import std/[opt, paths, tables]
from std/syncio import readFile
import kit/private/sdllog

{.feature: "assumeSync".}
{.feature: "staticContracts".}

var lockit {.threadvar.}: Table[string, string]

func le32(data: string; offset: int): uint32
    {.requires: 0 <= offset and offset < data.len - 3.} =
  result = uint32(ord(data[offset])) or
    (uint32(ord(data[offset + 1])) shl 8) or
    (uint32(ord(data[offset + 2])) shl 16) or
    (uint32(ord(data[offset + 3])) shl 24)

type
  Entry = object
    length: int
    offset: int

proc entryAt(data: string; table, index: int): Opt[Entry] =
  # Each offset-table entry is a little-endian (length, offset) pair; KIT
  # ignores the length word.
  result = none[Entry]()
  let pos = table + index * 8
  if pos >= 0 and pos <= data.len - 8:
    result = some(Entry(length: int(le32(data, pos)),
      offset: int(le32(data, pos + 4))))

proc stringAt(data: string; entry: Entry): Opt[string] =
  # .mo strings are NUL-terminated; stop at the NUL within the declared length.
  result = none[string]()
  if entry.offset >= 0 and entry.offset <= data.len and entry.length >= 0 and
      entry.length <= data.len - entry.offset:
    let limit = entry.offset + entry.length
    {.assume: limit <= data.len.}  # length <= data.len - offset, checked above
    var last = entry.offset
    while last < limit and data[last] != '\0':
      inc last
    if last == entry.offset:
      result = some("")
    else:
      result = some(substr(data, entry.offset, last - 1))

proc importLanguage*(file: Path) {.raises.} =
  ## Replaces the translation table with the strings of a GNU gettext `.mo`
  ## file. Raises `IOError` when the file can't be read and `SyntaxError`
  ## when it isn't a little-endian revision 0 `.mo` file.
  # KIT clears the table before reading, so a failed load also empties it.
  lockit.clear()
  var data = ""
  try:
    data = readFile($file)
  except ErrorCode as e:
    sdlFail(e, "importLanguage: " & $file)
  if data.len < 20:
    sdlFail(SyntaxError, "importLanguage: " & $file & ": not a .mo file")
  let magic = le32(data, 0)
  let revision = le32(data, 4)
  if magic != 0x950412de'u32 or revision != 0:
    sdlFail(SyntaxError, "importLanguage: " & $file & ": not a .mo file")
  let numStrings = int(le32(data, 8))
  let keysTable = int(le32(data, 12))
  let valuesTable = int(le32(data, 16))
  for i in 0 ..< numStrings:
    let keyEntry = entryAt(data, keysTable, i)
    let valueEntry = entryAt(data, valuesTable, i)
    case keyEntry
    of Some(ke):
      case valueEntry
      of Some(ve):
        let key = stringAt(data, ke)
        let value = stringAt(data, ve)
        case key
        of Some(k):
          case value
          of Some(v):
            lockit[k] = v
          of None():
            # Out-of-range value offset: skip this entry.
            discard
        of None():
          discard
      of None():
        break
    of None():
      break

proc translateText*(key: string): string =
  if lockit.hasKey(key):
    result = lockit.getOrDefault(key)
  else:
    result = &("[[", key, "]]")
