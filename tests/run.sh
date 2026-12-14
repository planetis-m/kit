#!/bin/sh
# Run tests/t*.nim (or the tests named on the command line) in debug and release.
# A test passes when it exits 0 and its last output line is "ok".
# A last line starting with "skip: " counts as skipped.
# Failing output is kept in nimcache/qa/logs/<test>-<mode>.log.

set -u

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 2
cd "$root" || exit 2

export SDL_VIDEO_DRIVER=dummy
export SDL_AUDIO_DRIVER=dummy

logs=nimcache/qa/logs
mkdir -p "$logs" || exit 2

passed=0
skipped=0
failed=0

run_mode() {
  test_file=$1
  mode=$2
  base=$(basename "$test_file")
  name=${base%.nim}
  log="$logs/$name-$mode.log"

  if [ "$mode" = release ]; then
    nimony c -r -d:release --nimcache:nimcache/qa-rel -p:src "$test_file" >"$log" 2>&1
  else
    nimony c -r --nimcache:nimcache/qa -p:src "$test_file" >"$log" 2>&1
  fi
  status=$?
  last=$(tail -n 1 "$log" 2>/dev/null || true)

  result=FAIL
  if [ "$status" -eq 0 ]; then
    case "$last" in
      ok) result=pass ;;
      'skip: '*) result=skip ;;
    esac
  fi

  case "$result" in
    pass)
      passed=$((passed + 1))
      rm -f "$log"
      ;;
    skip)
      skipped=$((skipped + 1))
      rm -f "$log"
      ;;
    *)
      failed=$((failed + 1))
      ;;
  esac

  printf '%-4s %s (%s)\n' "$result" "$base" "$mode"
}

run_test() {
  run_mode "$1" debug
  run_mode "$1" release
}

if [ "$#" -gt 0 ]; then
  for arg in "$@"; do
    resolved=""
    case "$arg" in
      */*)
        if [ -f "$arg" ]; then
          resolved=$arg
        elif [ -f "$arg.nim" ]; then
          resolved="$arg.nim"
        fi
        ;;
      *)
        for candidate in "$arg" "$arg.nim" "tests/$arg" "tests/$arg.nim"; do
          if [ -z "$resolved" ] && [ -f "$candidate" ]; then
            resolved=$candidate
          fi
        done
        ;;
    esac
    if [ -z "$resolved" ]; then
      echo "error: no such test: $arg" >&2
      exit 2
    fi
    run_test "$resolved"
  done
else
  found=0
  for f in tests/t*.nim; do
    [ -f "$f" ] || continue
    found=1
    run_test "$f"
  done
  if [ "$found" -eq 0 ]; then
    echo "no tests found in tests/t*.nim"
  fi
fi

printf 'summary: %d passed, %d skipped, %d failed\n' "$passed" "$skipped" "$failed"
if [ "$failed" -ne 0 ]; then
  exit 1
fi
exit 0
