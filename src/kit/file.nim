## KIT's file service on the Nimony stdlib.

import std/os as stdos
from std/syncio import readFile, writeFile

proc read*(url: string): string =
  result = ""
  try:
    result = readFile(url)
  except ErrorCode as e:
    discard e
    result = ""

proc write*(url: string; data: string): bool =
  result = false
  try:
    writeFile(url, data)
    result = true
  except ErrorCode as e:
    discard e
    result = false

proc exists*(url: string): bool =
  stdos.fileExists(url)

proc size*(url: string): int =
  result = 0
  if stdos.fileExists(url):
    try:
      result = int(stdos.getFileSize(url))
    except ErrorCode as e:
      discard e
      result = 0
