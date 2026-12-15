import std/[assertions, syncio]
import kit/strings

# match
assert strings.match("", "*")
assert strings.match("", "")
assert not strings.match("", "?")
assert strings.match("abc", "abc")
assert strings.match("abc", "a?c")
assert not strings.match("a.c", "a?c")  # '?' does not match '.'
assert strings.match("a.c", "a.c")
assert strings.match("abc", "a*c")
assert strings.match("abc", "*")
assert strings.match("abc", "*b*")
assert strings.match("abc", "a**c")
assert not strings.match("abc", "ab")
assert not strings.match("ab", "abc")
assert not strings.match("abc", "a?d")
assert not strings.match("abc", "a*d")
assert strings.match("abc", "abc*")
assert strings.match("abc", "*abc")
assert not strings.match("AbC", "abc")
assert strings.match("AbC", "abc", ignoreCase = true)
assert not strings.match("AbC", "a?c")
assert strings.match("AbC", "a?c", ignoreCase = true)
assert strings.match("AbC", "a*C", ignoreCase = true)
assert not strings.match("aXc", "a.c")
assert not strings.match("abc", "A*C")
assert not strings.match("abc", "a.c")
assert strings.match("ab\x00c", "ab*c")
assert strings.match("ab\x00c", "AB*C", ignoreCase = true)

# fnv1a: values from kit.hash.h
assert strings.fnv1a("") == 14695981039346656037'u64
assert strings.fnv1a("a") == 12638187199001669824'u64
assert strings.fnv1a("hello") == 10958308925014080551'u64
assert strings.fnv1a("KIT") == 278974107077328129'u64
assert strings.fnv1a("#rgb") == 16883653380982340992'u64
assert strings.fnv1a("ab\x00bb") != strings.fnv1a("ab")

echo "ok"
