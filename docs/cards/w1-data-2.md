# Follow-up for w1-data: language and pushf

Your json, xml and ease work is accepted and committed. `src/kit/file.nim`
now exists (`file.read(url): string`, `""` on failure). Finish the rest of
your card: `json.pushf`, `xml.pushf`, `src/kit/language.nim` and
`tests/tlanguage.nim` (fixtures are already in `tests/data/`), plus pushf
cases in `tests/tjson.nim` and `tests/txml.nim`. Note KIT's behaviour when
the file is missing (`json_push(NULL)`, `xml_push(NULL)`): keep what is
defined and record UB if any. Run all four acceptance tests in debug and
release. Same rules and report format as before.
