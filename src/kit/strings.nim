## KIT's string helpers: wildcard match and fnv1a hash.

func lowerAscii(c: char): char =
  if c >= 'A' and c <= 'Z':
    result = char(ord(c) + 32)
  else:
    result = c

func matchAt(s, wildcard: string; si, wi, sl, wl: int; ignoreCase: bool): bool =
  if wi >= wl:
    result = si >= sl
  elif wildcard[wi] == '*':
    result = matchAt(s, wildcard, si, wi + 1, sl, wl, ignoreCase) or
      (si < sl and matchAt(s, wildcard, si + 1, wi, sl, wl, ignoreCase))
  elif wildcard[wi] == '?':
    result = si < sl and s[si] != '.' and
      matchAt(s, wildcard, si + 1, wi + 1, sl, wl, ignoreCase)
  else:
    if si < sl:
      let a = if ignoreCase: lowerAscii(s[si]) else: s[si]
      let b = if ignoreCase: lowerAscii(wildcard[wi]) else: wildcard[wi]
      result = a == b and
        matchAt(s, wildcard, si + 1, wi + 1, sl, wl, ignoreCase)
    else:
      result = false

proc match*(s, pattern: string; ignoreCase = false): bool =
  result = matchAt(s, pattern, 0, 0, s.len, pattern.len, ignoreCase)

proc fnv1a*(s: string): uint64 =
  # KIT's fnv1a in kit.hash.h, including the signed-char extension of bytes
  # >= 0x80 on the reference x86-64 platform.
  var x = 0xcbf29ce484222325'u64
  for i in 0 ..< s.len:
    let b = ord(s[i])
    let u = if b >= 128: (0xFFFFFFFFFFFFFF00'u64 or uint64(b))
            else: uint64(b)
    x = x xor u
    x = x * 0x100000001b3'u64
    x = x xor (x shr 32)
  result = x
