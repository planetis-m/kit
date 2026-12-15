## KIT's file service on the Nimony stdlib.

import std/os as stdos
from std/syncio import readFile, writeFile
import std/paths

# GAP: readFile, writeFile, fileExists and getFileSize take string paths,
# because std/syncio and std/os have no Path overloads yet; see
# docs/bugs/std-path-overloads.md.
proc read*(url: Path): string =
  result = ""
  try:
    result = readFile($url)
  except ErrorCode as e:
    discard e
    result = ""

proc write*(url: Path; data: string): bool =
  result = false
  try:
    writeFile($url, data)
    result = true
  except ErrorCode as e:
    discard e
    result = false

proc exists*(url: Path): bool =
  result = stdos.fileExists($url)

proc size*(url: Path): int =
  result = 0
  if stdos.fileExists($url):
    try:
      result = int(stdos.getFileSize($url))
    except ErrorCode as e:
      discard e
      result = 0
