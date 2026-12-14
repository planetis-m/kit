# Follow-up: NULL-able pointers in the manifest

Your work is accepted and committed. The manifest was wrong to use non-nil
`pointer` where KIT returns or accepts NULL. It now says:

- `image.open(path; w, h, n: var int): nil pointer` and
  `image.close(pixels: var nil pointer)` (owner `w1-media`)
- `dll.load(file, name: string): nil pointer` (owner `w1-platform`)

Change the signature in the module you own, drop any `cast[pointer](nil)`
in your files and tests, and run your acceptance tests
(`sh tests/run.sh timage tfont` or `sh tests/run.sh tplatform`). Edit only
your own files. Same rules and report format as before.
