## KIT's string helpers: character count, wildcard match and fnv1a hash.

func cLen(s: string): int =
  # KIT treats text as NUL-terminated C strings; stop at an embedded NUL.
  result = 0
  while result < s.len and s[result] != '\0':
    inc result

proc count*(s: string; ch: char): int =
  let n = cLen(s)
  result = 0
  for i in 0 ..< n:
    if s[i] == ch:
      inc result

func lowerAscii(c: char): char =
  if c >= 'A' and c <= 'Z':
    result = char(ord(c) + 32)
  else:
    result = c

func matchAt(s, wildcard: string; si, wi, sl, wl: int): bool =
  if wi >= wl:
    result = si >= sl
  elif wildcard[wi] == '*':
    result = matchAt(s, wildcard, si, wi + 1, sl, wl) or
      (si < sl and matchAt(s, wildcard, si + 1, wi, sl, wl))
  elif wildcard[wi] == '?':
    result = si < sl and s[si] != '.' and
      matchAt(s, wildcard, si + 1, wi + 1, sl, wl)
  else:
    result = si < sl and s[si] == wildcard[wi] and
      matchAt(s, wildcard, si + 1, wi + 1, sl, wl)

func matchiAt(s, wildcard: string; si, wi, sl, wl: int): bool =
  if wi >= wl:
    result = si >= sl
  elif wildcard[wi] == '*':
    result = matchiAt(s, wildcard, si, wi + 1, sl, wl) or
      (si < sl and matchiAt(s, wildcard, si + 1, wi, sl, wl))
  elif wildcard[wi] == '?':
    result = si < sl and s[si] != '.' and
      matchiAt(s, wildcard, si + 1, wi + 1, sl, wl)
  else:
    result = si < sl and lowerAscii(s[si]) == lowerAscii(wildcard[wi]) and
      matchiAt(s, wildcard, si + 1, wi + 1, sl, wl)

proc match*(s, wildcard: string): bool =
  result = matchAt(s, wildcard, 0, 0, cLen(s), cLen(wildcard))

proc matchi*(s, wildcard: string): bool =
  result = matchiAt(s, wildcard, 0, 0, cLen(s), cLen(wildcard))

proc hash*(s: string): uint64 =
  # KIT's fnv1a in kit.hash.h, including the signed-char extension of bytes
  # >= 0x80 on the reference x86-64 platform.
  let n = cLen(s)
  var x = 0xcbf29ce484222325'u64
  for i in 0 ..< n:
    let b = ord(s[i])
    let u = if b >= 128: (0xFFFFFFFFFFFFFF00'u64 or uint64(b))
            else: uint64(b)
    x = x xor u
    x = x * 0x100000001b3'u64
    x = x xor (x shr 32)
  result = x
