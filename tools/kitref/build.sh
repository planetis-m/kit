#!/bin/sh
# Build the KIT C reference and the pure-function probe into build/kitref/.
# KIT is read-only: all objects, logs and generated include shims stay here.
set -u

root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd) || exit 2
kit=${KIT_DIR:-/home/ageralis/Projects/kit}
out="$root/build/kitref"
cd "$root" || exit 2

if [ ! -f "$kit/kit.c" ] || [ ! -f "$kit/kits.c" ]; then
  echo "error: KIT tree not found at $kit (set KIT_DIR)" >&2
  exit 2
fi

for pkg in sdl3 sdl3-ttf sdl3-net; do
  if ! pkg-config --exists "$pkg"; then
    echo "error: pkg-config cannot find $pkg" >&2
    exit 2
  fi
done

mkdir -p "$out/include/SDL3" || exit 2
rm -f "$out/kit.o" "$out/kits.o" "$out/hey_imgui.o" "$out/probe.o" "$out/probe"
# KIT's kits.c includes <SDL3/sdl.h>; Linux SDL3 packages only ship
# SDL3/SDL.h. This forwarding header points at the system header, never at
# KIT's vendored 3rd/SDL3 copy.
printf '#include <SDL3/SDL.h>\n' >"$out/include/SDL3/sdl.h"

pkg_cflags=$(pkg-config --cflags sdl3 sdl3-ttf sdl3-net)
pkg_libs=$(pkg-config --libs sdl3 sdl3-ttf sdl3-net)

# -idirafter keeps KIT/3rd after the system include path, so <SDL3/SDL.h>
# resolves to the system headers while cimgui headers still resolve for
# hey_imgui.cc.
cflags="-std=gnu11 -D_GNU_SOURCE -fno-strict-aliasing -g -I$out/include -I$kit -I$kit/kit -I$kit/kits -idirafter $kit/3rd"
cxxflags="-std=c++17 -D_GNU_SOURCE -fno-strict-aliasing -g -I$out/include -I$kit -I$kit/kit -I$kit/kits -idirafter $kit/3rd"

failed=0
failed_units=
check_failure() {
  label=$1
  log=$2
  failed_units="$failed_units $label"
  echo "$label failed:"
  if [ -s "$log" ]; then
    if grep -q -E 'error:|fatal error:' "$log"; then
      grep -E 'error:|fatal error:' "$log" | sed 's/^/  /'
    else
      tail -n 30 "$log" | sed 's/^/  /'
    fi
  else
    echo "  (no compiler output)"
  fi
  echo "  (full log: ${log#$root/})"
  failed=1
}

# Smallest translation-unit set from docs/CMakeLists.txt: kit.c, kits.c and
# 3rd/hey_imgui.cc (the other CMake unit, hey_sdl3.c, is Windows pragmas only).
g++ $cxxflags $pkg_cflags -c "$kit/3rd/hey_imgui.cc" -o "$out/hey_imgui.o" >"$out/hey_imgui.log" 2>&1 ||
  check_failure "3rd/hey_imgui.cc (g++)" "$out/hey_imgui.log"

gcc $cflags $pkg_cflags -c "$kit/kits.c" -o "$out/kits.o" >"$out/kits.log" 2>&1 ||
  check_failure "kits.c (gcc)" "$out/kits.log"

gcc $cflags $pkg_cflags -c "$kit/kit.c" -o "$out/kit.o" >"$out/kit.log" 2>&1 ||
  check_failure "kit.c (gcc)" "$out/kit.log"

if [ "$failed" -ne 0 ] || [ ! -s "$out/kit.o" ] || [ ! -s "$out/kits.o" ] || [ ! -s "$out/hey_imgui.o" ]; then
  echo "KIT reference build FAILED on Linux without changing KIT sources."
  echo "Failed translation units:$failed_units"
  echo "See the compiler diagnostics above and build/kitref/*.log."
  exit 1
fi

# Probe entry point must stay an ordinary main(); kit.h overrides `main`.
gcc $cflags $pkg_cflags -I"$root/tools/kitref" -c "$root/tools/kitref/probe.c" \
  -o "$out/probe.o" >"$out/probe.log" 2>&1
status=$?
if [ "$status" -ne 0 ]; then
  check_failure "tools/kitref/probe.c (gcc)" "$out/probe.log"
  echo "KIT reference probe build FAILED."
  exit 1
fi

g++ "$out/kit.o" "$out/kits.o" "$out/hey_imgui.o" "$out/probe.o" \
  $pkg_libs -lm -ldl -lpthread -o "$out/probe" >"$out/link.log" 2>&1
status=$?
if [ "$status" -ne 0 ]; then
  echo "KIT reference link FAILED:"
  sed 's/^/  /' "$out/link.log"
  exit 1
fi

echo "built $out/probe"
