#!/bin/sh
# Build and run the KIT C reference probe and its Nimony twin, then diff output.
set -u

root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd) || exit 2
cd "$root" || exit 2

export SDL_VIDEO_DRIVER=dummy
export SDL_AUDIO_DRIVER=dummy

if [ "$#" -eq 0 ]; then
  set -- --flag --key=passed --test=no --empty=
fi

sh tools/kitref/build.sh || exit $?

mkdir -p build/diff || exit 2
nimony c --nimcache:nimcache/qa-diff -p:src -o:build/diff/probe_nim \
  tests/diff/probe.nim || exit $?

build/kitref/probe "$@" > build/kitref/probe.out || exit $?
build/diff/probe_nim "$@" > build/diff/probe_nim.out || exit $?

known=tests/diff/known.txt
if [ ! -f "$known" ]; then
  echo "error: missing $known" >&2
  exit 2
fi

filter_out() {
  awk -F '\t' '
    NR==FNR {
      if ($0 == "" || substr($0, 1, 1) == "#") next
      known[$1] = 1
      next
    }
    !($1 in known) { print }
  ' "$known" "$1"
}

skipped=$(awk -F '\t' '
  NR==FNR {
    if ($0 == "" || substr($0, 1, 1) == "#") next
    known[$1] = 1
    next
  }
  ($1 in known) { skipped[$1] = 1 }
  END {
    n = 0
    for (k in skipped) n++
    print n + 0
  }
' "$known" build/kitref/probe.out build/diff/probe_nim.out)
total=$(awk 'NF && substr($0, 1, 1) != "#" { n++ } END { print n + 0 }' "$known")

filter_out build/kitref/probe.out > build/kitref/probe.filtered.out
filter_out build/diff/probe_nim.out > build/diff/probe_nim.filtered.out

echo "known differences: $skipped skipped ($total listed)"
if diff -u build/kitref/probe.filtered.out build/diff/probe_nim.filtered.out; then
  lines=$(wc -l < build/kitref/probe.filtered.out)
  echo "diff: identical ($lines lines after known differences)"
else
  echo "diff: FAILED" >&2
  exit 1
fi
