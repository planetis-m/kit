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

if diff -u build/kitref/probe.out build/diff/probe_nim.out; then
  lines=$(wc -l < build/kitref/probe.out)
  echo "diff: identical ($lines lines)"
else
  echo "diff: FAILED" >&2
  exit 1
fi
