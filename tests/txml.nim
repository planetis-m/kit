import std/[syncio, assertions]
import kit/xml

const Xmldoc = "<!-- XML representation of a person record -->" &
  "<person created=\"2006-11-11T19:23\" modified=\"2006-12-31T23:59\">" &
  "    <firstName>Robert</firstName>" &
  "    <lastName>Smith</lastName>" &
  "    <address type=\"home\">" &
  "        <street>12345 Sixth Ave</street>" &
  "        <city>Anytown</city>" &
  "        <state>CA</state>" &
  "        <postalCode>98765-4321</postalCode>" &
  "    </address>" &
  "</person>"

const Numdoc = "<root>" &
  "<item>first</item><item>second</item><item>third</item>" &
  "<num>42</num><dec>12.5xyz</dec><sci>1.5e2</sci>" &
  "<ent>a &amp; b</ent><empty/>" &
  "</root>"

block kit_autotest:
  assert xml.push(Xmldoc)
  assert xml.str("/person/firstName/$") == "Robert"
  assert xml.str("/person/lastName/$") == "Smith"
  assert xml.str("/person/address/@type") == "home"
  assert xml.str("/person/@created") == "2006-11-11T19:23"
  xml.pop()

block paths_and_counts:
  assert xml.push(Numdoc)
  assert xml.str("/root/item/$") == "first"
  assert xml.str("/root/item[0]/$") == "first"
  assert xml.str("/root/item[1]/$") == "second"
  assert xml.str("/root/item[2]/$") == "third"
  assert xml.count("/root/item") == 3
  assert xml.count("/root/item[1]") == 2
  assert xml.count("/root/num") == 1
  assert xml.str("/root/ent/$") == "a & b"
  assert xml.str("/root/item/@missing") == ""
  assert xml.str("/root/num/$") == "42"
  # KIT bug: `$` on a childless element returns its tag name.
  assert xml.str("/root/empty/$") == "empty"

block numbers:
  assert xml.integer("/root/num/$") == 42
  assert xml.integer("/root/dec/$") == 12
  assert xml.floating("/root/dec/$") == 12.5
  assert xml.integer("/root/sci/$") == 1
  assert xml.floating("/root/sci/$") == 150.0
  assert xml.integer("/root/item/$") == 0
  assert xml.floating("/root/item/$") == 0.0

block missing_paths:
  assert xml.str("/root/nope/$") == ""
  assert xml.integer("/root/nope/$") == 0
  assert xml.floating("/root/nope/$") == 0.0
  assert xml.count("/root/nope") == 0
  assert xml.str("/root/nope/@attr") == ""
  assert xml.integer("/root/nope/@attr") == 0
  assert xml.floating("/root/nope/@attr") == 0.0
  assert xml.count("/root/nope") == 0

block stack_behaviour:
  assert xml.push(Xmldoc)
  assert xml.push(Numdoc)
  assert xml.str("/root/item/$") == "first"
  xml.pop()
  assert xml.str("/person/firstName/$") == "Robert"
  xml.pop()
  assert xml.str("/person/firstName/$") == ""
  assert xml.integer("/person/firstName/$") == 0
  assert xml.floating("/person/firstName/$") == 0.0
  assert xml.count("/person") == 0
  xml.pop()
  assert not xml.push("")
  assert not xml.push("   ")

block pushf_behaviour:
  assert xml.pushf("tests/data/numdoc.xml")
  assert xml.integer("/root/num/$") == 42
  assert xml.str("/root/item[1]/$") == "second"
  xml.pop()
  assert xml.pushf("tests/data/tiny.xml")
  assert xml.str("/root/value/$") == "hello"
  assert xml.str("/root/value[1]/$") == "world"
  assert xml.count("/root/value") == 2
  xml.pop()
  # KIT's xml_push(NULL) returns 0 without touching the stack.
  assert xml.push("<keep>yes</keep>")
  assert not xml.pushf("tests/data/no_such_file.xml")
  assert xml.str("/keep/$") == "yes"
  xml.pop()
  assert not xml.pushf("tests/data/no_such_file.xml")
  assert xml.str("/keep/$") == ""
  assert xml.count("/keep") == 0
  xml.pop()

echo "ok"
