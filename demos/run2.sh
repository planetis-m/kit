#!/bin/sh
# Smoke runner for the Wave 2 KIT demo ports.
# Usage: sh demos/run2.sh [name ...]
#
# Builds each selected demo in debug and release with nimony, runs the binary
# from the KIT root with the dummy SDL video and audio drivers and a 3 second
# timeout, and reports pass when the demo exits 0 or is still running at the
# timeout (exit 124). 09_postfx is also accepted when it exits QuitFailure (status 1)
# under the dummy driver, as KIT's own demo does when fx.open() fails.

set -u

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd) || exit 2

if [ -n "${KIT_ROOT:-}" ]; then
  kit=$KIT_ROOT
elif [ -d "$root/../kit" ]; then
  kit=$(CDPATH= cd -- "$root/../kit" && pwd) || exit 2
else
  kit=/home/ageralis/Projects/kit
fi

if [ ! -d "$kit" ]; then
  echo "error: KIT root not found: $kit" >&2
  exit 2
fi

all_demos="06_imgui1 06_imgui2 06_ui 07_input 09_postfx 10_sprite"

selected=""
if [ "$#" -gt 0 ]; then
  for arg in "$@"; do
    name=${arg%.nim}
    case "$name" in
      */*) name=$(basename -- "$name") ;;
    esac
    case "$name" in
      demo*) name=${name#demo} ;;
    esac
    found=0
    for d in $all_demos; do
      if [ "$d" = "$name" ]; then
        found=1
      fi
    done
    if [ "$found" -eq 0 ]; then
      echo "error: no such demo: $arg" >&2
      exit 2
    fi
    selected="$selected $name"
  done
else
  selected="$all_demos"
fi

cache_debug="$root/nimcache/w2-demos"
cache_release="$root/nimcache/w2-demos-rel"
logs="$cache_debug/logs"
mkdir -p "$cache_debug/bin" "$cache_release/bin" "$logs" || exit 2

run_one() {
  binpath=$1
  name=$2
  shift 2
  if [ "$name" = "10_sprite" ]; then
    # KIT's quit handler calls dialog.prompt(); under the dummy video driver
    # SDL_ShowMessageBox fails, so the demo stays running on SDL_EVENT_QUIT.
    # Let SDL ignore the failed assertion in debug (as run.sh does for
    # 01_tray) and kill at the timeout instead of waiting forever.
    (cd "$kit" && SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy \
      SDL_ASSERT=always_ignore timeout -s KILL 3 "$binpath" "$@")
  else
    (cd "$kit" && SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy \
      timeout 3 "$binpath" "$@")
  fi
}

passed=0
failed=0

run_demo_mode() {
  name=$1
  mode=$2

  if [ "$mode" = "release" ]; then
    cache=$cache_release
    defs=-d:release
  else
    cache=$cache_debug
    defs=""
  fi

  log="$logs/$name-$mode.log"
  bin="$cache/bin/$name"

  # shellcheck disable=SC2086
  nimony c $defs --nimcache:"$cache" -p:"$root/src" -o:"$bin" \
    "$root/demos/demo${name}.nim" >"$log" 2>&1
  build_status=$?

  result=FAIL
  if [ "$build_status" -eq 0 ]; then
    result=pass
    run_one "$bin" "$name" >>"$log" 2>&1
    rc=$?
    if [ "$name" = "10_sprite" ]; then
      if [ "$rc" -ne 0 ] && [ "$rc" -ne 124 ] && [ "$rc" -ne 137 ]; then
        result=FAIL
      fi
    elif [ "$name" = "09_postfx" ]; then
      if [ "$rc" -ne 1 ]; then
        result=FAIL
      fi
    else
      if [ "$rc" -ne 0 ] && [ "$rc" -ne 124 ]; then
        result=FAIL
      fi
    fi
  fi

  if [ "$result" = "pass" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
  fi
  if [ "$name" = "09_postfx" ] && [ "$result" = "pass" ]; then
    printf '%-4s %s (%s; dummy exit -1 as KIT)\n' "$result" "$name" "$mode"
  else
    printf '%-4s %s (%s)\n' "$result" "$name" "$mode"
  fi
}

for name in $selected; do
  run_demo_mode "$name" debug
  run_demo_mode "$name" release
done

printf 'summary: %d passed, %d failed\n' "$passed" "$failed"
if [ "$failed" -ne 0 ]; then
  exit 1
fi
exit 0
