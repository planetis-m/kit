## `language` — KIT's `.mo` translation table (kit.c 532-552).
##
## Reads GNU gettext `.mo` files (magic 0x950412de, revision 0, little-endian)
## into a thread-local table and looks keys up with `translate`.

import std/tables
import std/opt
import kit/file as kitfile

{.feature: "assumeSync".}

var lockit {.threadvar.}: Table[string, string]

func le32(data: string; offset: int): uint32 =
  result = uint32(ord(data[offset])) or
    (uint32(ord(data[offset + 1])) shl 8) or
    (uint32(ord(data[offset + 2])) shl 16) or
    (uint32(ord(data[offset + 3])) shl 24)

proc entryOffsetAt(data: string; table, index: int): Opt[int] =
  # Each offset-table entry is a little-endian (length, offset) pair.
  result = none[int]()
  let pos = table + index * 8
  if pos >= 0 and pos + 8 <= data.len:
    # KIT bug: the length word at pos is ignored; keys and values are read as
    # NUL-terminated C strings instead.
    result = some(int(le32(data, pos + 4)))

proc cStringAt(data: string; offset: int): Opt[string] =
  # KIT bug: length fields are ignored and strings are read up to the next
  # NUL; a missing NUL reads past the buffer in KIT (C UB), while the port
  # stops at the end of the buffer.
  result = none[string]()
  if offset >= 0 and offset < data.len:
    var last = offset
    while last < data.len and data[last] != '\0':
      inc last
    if last == offset:
      result = some("")
    else:
      result = some(substr(data, offset, last - 1))

proc load*(file: string): bool =
  # KIT clears the table before reading, so a failed load also empties it.
  lockit.clear()
  let data = kitfile.read(file)
  if data.len >= 20:
    let magic = le32(data, 0)
    let revision = le32(data, 4)
    if magic == 0x950412de'u32 and revision == 0'u32:
      let numStrings = int(le32(data, 8))
      let keysTable = int(le32(data, 12))
      let valuesTable = int(le32(data, 16))
      var i = 0
      var keepGoing = true
      while i < numStrings and keepGoing:
        let keyOff = entryOffsetAt(data, keysTable, i)
        let valueOff = entryOffsetAt(data, valuesTable, i)
        case keyOff
        of Some(kp):
          case valueOff
          of Some(vp):
            let key = cStringAt(data, kp)
            let value = cStringAt(data, vp)
            case key
            of Some(k):
              case value
              of Some(v):
                lockit[k] = v
              of None():
                # C UB: offset past the buffer; skip this entry.
                discard
            of None():
              discard
          of None():
            keepGoing = false
        of None():
          keepGoing = false
        inc i
  result = lockit.len > 0

proc translate*(key: string): string =
  if lockit.hasKey(key):
    result = lockit.getOrDefault(key)
  else:
    result = &("[[", key, "]]")
