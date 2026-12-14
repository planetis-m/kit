#!/bin/sh
# Smoke runner for the KIT demo ports.
# Usage: sh demos/run.sh [name ...]
#
# Builds each selected demo in debug and release with nimony, runs the binary
# from the KIT root with the dummy SDL video and audio drivers and a 3 second
# timeout, and reports pass when the demo exits 0 or is still running at the
# timeout (exit 124).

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

all_demos="00_entrypoints 01_empty 01_loop 01_tray 01_triangle 01_undecorated"
all_demos="$all_demos 01_vsync 02_list 03_audio 04_webcam 08_font"

selected=""
if [ "$#" -gt 0 ]; then
  for arg in "$@"; do
    name=${arg%.nim}
    case "$name" in
      */*) name=$(basename -- "$name") ;;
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

cache_debug="$root/nimcache/w1-demos"
cache_release="$root/nimcache/w1-demos-rel"
logs="$cache_debug/logs"
wraps="$cache_debug/wraps"
mkdir -p "$cache_debug/bin" "$cache_release/bin" "$logs" "$wraps" || exit 2

# GAP: Nimony rejects module names that start with a digit while KIT's demo file
# names do, so each port keeps the KIT file name and is compiled through a tiny
# generated module in the nimcache that includes it.
make_wrapper() {
  name=$1
  printf 'include "%s/demos/%s.nim"\n' "$root" "$name" >"$wraps/d${name}.nim"
}

run_one() {
  binpath=$1
  name=$2
  shift 2
  if [ "$name" = "01_tray" ]; then
    # dialog.alert() fails with the dummy video driver; SDL's default
    # SDL_assert_release(ok) would abort a debug build, so let SDL ignore the
    # failed assertion and continue like the release build.
    (cd "$kit" && SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy \
      SDL_ASSERT=always_ignore timeout 3 "$binpath" "$@")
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
  make_wrapper "$name" || return 1

  # shellcheck disable=SC2086
  nimony c $defs --nimcache:"$cache" -p:"$root/src" -o:"$bin" \
    "$wraps/d${name}.nim" >"$log" 2>&1
  build_status=$?

  result=FAIL
  if [ "$build_status" -eq 0 ]; then
    result=pass
    case "$name" in
      00_entrypoints)
        for n in 0 1 2 3; do
          run_one "$bin" "$name" "--main=$n" >>"$log" 2>&1
          rc=$?
          if [ "$rc" -ne 0 ] && [ "$rc" -ne 124 ]; then
            result=FAIL
            break
          fi
        done
        ;;
      02_list)
        run_one "$bin" "$name" "*.c" >>"$log" 2>&1
        rc=$?
        if [ "$rc" -ne 0 ] && [ "$rc" -ne 124 ]; then
          result=FAIL
        fi
        ;;
      08_font)
        # KIT's default --font list ends with a Windows path that does not
        # exist on Linux; override it with the two bundled fonts.
        run_one "$bin" "$name" \
          "--font=demos/res/mplus-1p-medium.ttf,demos/art/fonts/EmojiOneColor.otf" \
          >>"$log" 2>&1
        rc=$?
        if [ "$rc" -ne 0 ] && [ "$rc" -ne 124 ]; then
          result=FAIL
        fi
        ;;
      *)
        run_one "$bin" "$name" >>"$log" 2>&1
        rc=$?
        if [ "$rc" -ne 0 ] && [ "$rc" -ne 124 ]; then
          result=FAIL
        fi
        ;;
    esac
  fi

  if [ "$result" = "pass" ]; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
  fi
  printf '%-4s %s (%s)\n' "$result" "$name" "$mode"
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
