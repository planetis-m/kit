import std/[assertions, syncio]
import kit/strings

# count
assert strings.count("banana", 'a') == 3
assert strings.count("", 'a') == 0
assert strings.count("a,b,,c", ',') == 3
assert strings.count("aaaa", 'a') == 4
assert strings.count("abc", 'z') == 0
# an embedded NUL is an ordinary character of a Nim string
assert strings.count("ab\x00bb", 'b') == 3

# match / matchi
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
assert strings.matchi("AbC", "abc")
assert not strings.match("AbC", "a?c")
assert strings.matchi("AbC", "a?c")
assert strings.matchi("AbC", "a*C")
assert not strings.match("aXc", "a.c")
assert not strings.match("abc", "A*C")
assert not strings.match("abc", "a.c")
assert strings.match("ab\x00c", "ab*c")
assert strings.matchi("ab\x00c", "AB*C")

# hash: fnv1a values from kit.hash.h
assert strings.hash("") == 14695981039346656037'u64
assert strings.hash("a") == 12638187199001669824'u64
assert strings.hash("hello") == 10958308925014080551'u64
assert strings.hash("KIT") == 278974107077328129'u64
assert strings.hash("#rgb") == 16883653380982340992'u64
assert strings.hash("ab\x00bb") != strings.hash("ab")

echo "ok"
