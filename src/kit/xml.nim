## `xml` — KIT's XML query service on top of Nimony's `std/parsexml`.
##
## KIT's 3rd_xml tree is kept as a small arena of nodes (text nodes have an
## empty tag name). The path language is KIT's xml_path: `/tag`, `[n]`, `@attr`
## and `$`.

import std/[parsexml, streams, syncio, parseutils]
import kit/file

{.feature: "assumeSync".}

type
  XmlAttr = object
    name: string
    value: string
  XmlElem = object
    name: string       # "" for a text node
    text: string
    atts: seq[XmlAttr]
    down: int          # first child index, -1 for none
    next: int          # next sibling index, -1 for none
    tail: int          # last child index, used while building
  XmlDoc = object
    nodes: seq[XmlElem]
    root: int          # first top-level node index, -1 for none
    tail: int
  PathKind = enum
    pkNone, pkNode, pkText
  PathVal = object
    kind: PathKind
    node: int
    text: string
  AttrVal = object
    found: bool
    value: string

var docs {.threadvar.}: seq[XmlDoc]

func normalizeTag(raw: string): string =
  # KIT skips namespace prefixes on tag names and truncates to 39 bytes.
  var start = 0
  for i in 0 ..< raw.len:
    if raw[i] == ':':
      start = i + 1
  var length = raw.len - start
  if length > 39:
    length = 39
  if length <= 0:
    result = ""
  else:
    result = substr(raw, start, start + length - 1)

func normalizeAttrName(raw: string): string =
  # KIT truncates attribute names to 39 bytes (no namespace stripping).
  let length = if raw.len > 39: 39 else: raw.len
  if length <= 0:
    result = ""
  else:
    result = substr(raw, 0, length - 1)

func addRoot(doc: var XmlDoc; index: int) =
  if doc.root < 0:
    doc.root = index
    doc.tail = index
  else:
    doc.nodes[doc.tail].next = index
    doc.tail = index

func addChild(doc: var XmlDoc; parent, index: int) =
  if doc.nodes[parent].down < 0:
    doc.nodes[parent].down = index
    doc.nodes[parent].tail = index
  else:
    let last = doc.nodes[parent].tail
    doc.nodes[last].next = index
    doc.nodes[parent].tail = index

func hasNonWhitespace(s: string): bool =
  result = false
  for i in 0 ..< s.len:
    let c = s[i]
    if c != ' ' and c != '\t' and c != '\r' and c != '\n':
      result = true
      break

proc flushText(doc: var XmlDoc; stack: seq[int]; pending: var string) =
  if pending.len > 0:
    if stack.len > 0 and hasNonWhitespace(pending):
      let index = doc.nodes.len
      doc.nodes.add XmlElem(name: "", text: pending, atts: @[],
        down: -1, next: -1, tail: -1)
      addChild(doc, stack[stack.len - 1], index)
    pending = ""

proc addTextNode(doc: var XmlDoc; stack: seq[int]; text: string) =
  let index = doc.nodes.len
  doc.nodes.add XmlElem(name: "", text: text, atts: @[],
    down: -1, next: -1, tail: -1)
  if stack.len > 0:
    addChild(doc, stack[stack.len - 1], index)
  else:
    addRoot(doc, index)

proc openElement(doc: var XmlDoc; stack: var seq[int]; rawName: string) =
  let index = doc.nodes.len
  doc.nodes.add XmlElem(name: normalizeTag(rawName), text: "", atts: @[],
    down: -1, next: -1, tail: -1)
  if stack.len > 0:
    addChild(doc, stack[stack.len - 1], index)
  else:
    addRoot(doc, index)
  stack.add index

proc parseDoc(source: string; doc: var XmlDoc; errMsg: var string): bool =
  doc = XmlDoc(nodes: newSeq[XmlElem](), root: -1, tail: -1)
  var stream = newStringStream(source)
  var x = XmlParser()
  open(x, stream, "xml", {reportWhitespace, reportComments})
  var stack: seq[int] = @[]
  var pending = ""
  errMsg = ""
  result = true
  var done = false
  while not done:
    x.next()
    case x.kind
    of xmlEof:
      flushText(doc, stack, pending)
      done = true
    of xmlError:
      errMsg = x.errorMsg()
      result = false
      done = true
    of xmlCharData, xmlWhitespace:
      pending.add x.charData()
    of xmlComment, xmlPI, xmlSpecial:
      flushText(doc, stack, pending)
    of xmlElementStart, xmlElementOpen:
      flushText(doc, stack, pending)
      openElement(doc, stack, x.elementName())
    of xmlAttribute:
      if stack.len > 0:
        let index = stack[stack.len - 1]
        doc.nodes[index].atts.add XmlAttr(name: normalizeAttrName(x.attrKey()),
          value: x.attrValue())
    of xmlElementClose:
      discard
    of xmlElementEnd:
      flushText(doc, stack, pending)
      if stack.len > 0:
        discard stack.pop()
    of xmlCData:
      flushText(doc, stack, pending)
      addTextNode(doc, stack, x.charData())
    of xmlEntity:
      pending.add '&'
      pending.add x.entityName()
      pending.add ';'
  close(x)

proc push*(source: string): bool =
  result = false
  var doc = XmlDoc(nodes: newSeq[XmlElem](), root: -1, tail: -1)
  var errMsg = ""
  if parseDoc(source, doc, errMsg):
    if doc.root >= 0:
      docs.add move(doc)
      result = true
  else:
    if errMsg.len > 0:
      writeLine(stderr, errMsg)

proc pushf*(pathfile: string): bool =
  # KIT's xml_pushf passes file.read's NULL to xml_push, whose `if(xml_source)`
  # check returns 0 for NULL; file.read returns "" and push("") returns false.
  result = push(file.read(pathfile))

proc pop*() =
  if docs.len > 0:
    discard docs.pop()

func findNode(doc: var XmlDoc; start: int; tag: string): int =
  result = -1
  var i = start
  while i >= 0:
    if doc.nodes[i].name == tag:
      result = i
      break
    i = doc.nodes[i].next

func findDown(doc: var XmlDoc; node: int; tag: string): int =
  result = -1
  if node >= 0:
    let child = doc.nodes[node].down
    if child >= 0:
      result = findNode(doc, child, tag)

func findNext(doc: var XmlDoc; node: int; tag: string): int =
  result = -1
  if node >= 0:
    let sibling = doc.nodes[node].next
    if sibling >= 0:
      result = findNode(doc, sibling, tag)

func atoiAt(s: string; start: int): int =
  var i = start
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

proc atoiPrefix(s: string): int =
  result = atoiAt(s, 0)

proc atofPrefix(s: string): float64 =
  var i = 0
  while i < s.len and s[i] in {' ', '\t', '\n', '\r', '\v', '\f'}:
    inc i
  var value: float64 = 0.0
  let n = parseFloat(s, value, i)
  if n > 0:
    result = value
  else:
    result = 0.0

func xmlAtt(doc: var XmlDoc; node: int; name: string): AttrVal =
  result = AttrVal(found: false, value: "")
  if node >= 0:
    # KIT prepends attributes, so a duplicated name resolves to the last one.
    var i = doc.nodes[node].atts.len - 1
    var done = false
    while i >= 0 and not done:
      if doc.nodes[node].atts[i].name == name:
        result = AttrVal(found: true, value: doc.nodes[node].atts[i].value)
        done = true
      else:
        dec i

proc xmlPath(doc: var XmlDoc; node: int; path: string; pos: int;
    down: bool): PathVal =
  result = PathVal(kind: pkNone, node: -1, text: "")
  if pos >= path.len:
    if node >= 0:
      result = PathVal(kind: pkNode, node: node, text: "")
  elif node >= 0:
    var p = pos
    var typ = path[p]
    if typ == '/':
      inc p
      var sep = p
      while sep < path.len and path[sep] != '/' and path[sep] != '[' and
          path[sep] != '@' and path[sep] != '$':
        inc sep
      if sep == p:
        if p < path.len:
          typ = path[p]
        else:
          typ = '\0'
      else:
        var tag = substr(path, p, sep - 1)
        # KIT bug: xml_path copies the tag into char[32], truncating it to 31 bytes.
        if tag.len > 31:
          tag = substr(tag, 0, 30)
        let nextNode = if down: findDown(doc, node, tag)
          else: findNode(doc, node, tag)
        return xmlPath(doc, nextNode, path, sep, true)
    if typ == '$':
      let child = doc.nodes[node].down
      if child >= 0:
        if doc.nodes[child].name.len == 0:
          result = PathVal(kind: pkText, node: -1, text: doc.nodes[child].text)
        else:
          result = PathVal(kind: pkNone, node: -1, text: "")
      else:
        if doc.nodes[node].name.len > 0:
          result = PathVal(kind: pkText, node: -1, text: doc.nodes[node].name)
        else:
          result = PathVal(kind: pkNone, node: -1, text: "")
    elif typ == '@':
      let attrName = if p + 1 < path.len: substr(path, p + 1, path.len - 1)
        else: ""
      let found = xmlAtt(doc, node, attrName)
      if found.found:
        result = PathVal(kind: pkText, node: -1, text: found.value)
      else:
        result = PathVal(kind: pkNone, node: -1, text: "")
    elif typ == '[':
      let atoiStart = p + 1
      let count = atoiAt(path, atoiStart)
      var cur = node
      var missing = false
      var i = 0
      while i < count and not missing:
        let tag = doc.nodes[cur].name
        let nx = findNext(doc, cur, tag)
        if nx < 0:
          missing = true
        else:
          cur = nx
        inc i
      if not missing:
        var q = atoiStart
        while q < path.len and path[q] in {'0'..'9'}:
          inc q
        # KIT advances past one character after the digits (the closing `]`).
        # C UB: a malformed `[n` without `]` advances past the terminating NUL;
        # the port treats the end of the string as the end of the path.
        if q < path.len:
          inc q
        result = xmlPath(doc, cur, path, q, true)

proc topDoc(): int =
  result = docs.len - 1

proc str*(key: string): string =
  result = ""
  if docs.len > 0:
    let top = topDoc()
    let value = xmlPath(docs[top], docs[top].root, key, 0, false)
    if value.kind == pkText:
      result = value.text

proc count*(key: string): int =
  result = 0
  if docs.len > 0:
    let top = topDoc()
    let value = xmlPath(docs[top], docs[top].root, key, 0, false)
    # KIT casts whatever xml_path returned to a node pointer; a text/attr path
    # would dereference a string as a node (C UB). The port counts only nodes.
    if value.kind == pkNode:
      let tag = docs[top].nodes[value.node].name
      var cur = value.node
      result = 1
      var more = true
      while more:
        let nx = findNext(docs[top], cur, tag)
        if nx < 0:
          more = false
        else:
          result = result + 1
          cur = nx

proc integer*(key: string): int =
  result = atoiPrefix(str(key))

proc floating*(key: string): float64 =
  result = atofPrefix(str(key))
