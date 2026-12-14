#!/bin/sh
# Build the KIT C reference and the pure-function probe into build/kitref/.
# A fresh copy of the needed KIT sources goes to build/kitref/src/, is patched
# with tools/kitref/linux.patch, and is built against system SDL3/SDL3_ttf/
# SDL3_net. The KIT tree itself is never written to.
set -u

root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd) || exit 2
kit=${KIT_DIR:-/home/ageralis/Projects/kit}
out="$root/build/kitref"
src="$out/src"
patchfile="$root/tools/kitref/linux.patch"
cd "$root" || exit 2

if [ ! -f "$kit/kit.c" ] || [ ! -f "$kit/kits.c" ]; then
  echo "error: KIT tree not found at $kit (set KIT_DIR)" >&2
  exit 2
fi
if [ ! -f "$patchfile" ]; then
  echo "error: missing $patchfile" >&2
  exit 2
fi

for pkg in sdl3 sdl3-ttf sdl3-net; do
  if ! pkg-config --exists "$pkg"; then
    echo "error: pkg-config cannot find $pkg" >&2
    exit 2
  fi
done

mkdir -p "$out" || exit 2
rm -f "$out/kit.o" "$out/kits.o" "$out/hey_imgui.o" "$out/shims.o" \
      "$out/probe.o" "$out/probe"

# Fresh source copy each run. Only the needed KIT sources are copied; in
# particular KIT's vendored 3rd/SDL3 headers are not copied, so system SDL3
# headers are always used.
rm -rf "$src"
mkdir -p "$src/3rd" "$src/kits" || exit 2
cp "$kit/kit.h" "$kit/kit.c" "$kit/kits.c" "$kit/kits.h" "$src/" || exit 2
cp -R "$kit/kit" "$src/kit" || exit 2
for d in kit.al kit.data kit.dd kit.ease kit.fx kit.io kit.ui; do
  cp -R "$kit/kits/$d" "$src/kits/$d" || exit 2
done
cp "$kit/kits/kit.h" "$src/kits/kit.h" || exit 2
cp "$kit"/3rd/*.h "$kit/3rd/hey_imgui.cc" "$src/3rd/" || exit 2
cp -R "$kit/3rd/cimgui" "$src/3rd/cimgui" || exit 2

if command -v patch >/dev/null 2>&1; then
  if ! (cd "$src" && patch -p1 <"$patchfile") >"$out/patch.log" 2>&1; then
    echo "error: tools/kitref/linux.patch did not apply:"
    sed 's/^/  /' "$out/patch.log"
    exit 1
  fi
else
  echo "note: patch(1) is not installed; applying tools/kitref/linux.patch with git apply"
  if ! (cd "$src" && git apply "$patchfile") >"$out/patch.log" 2>&1; then
    echo "error: tools/kitref/linux.patch did not apply:"
    sed 's/^/  /' "$out/patch.log"
    exit 1
  fi
fi

pkg_cflags=$(pkg-config --cflags sdl3 sdl3-ttf sdl3-net)
pkg_libs=$(pkg-config --libs sdl3 sdl3-ttf sdl3-net)
ttf_version=$(pkg-config --modversion sdl3-ttf)
echo "note: linking no-op shims for TTF_SetFontCharSpacing/TTF_GetFontCharSpacing (SDL3_ttf $ttf_version lacks them)"
echo "note: compiling with -DSDL_MAIN_HANDLED so probe.c keeps its own main()"

# compat.h parses system headers before renaming KIT's random/sleep service
# globals away from glibc's random()/sleep(); -Dstrcmpi=strcasecmp resolves
# KIT's Linux strcmpi call; -idirafter keeps KIT/3rd after system headers.
cflags="-std=gnu11 -D_GNU_SOURCE -Dstrcmpi=strcasecmp -DSDL_MAIN_HANDLED -fno-strict-aliasing -g -include $root/tools/kitref/compat.h -I$src -I$src/kit -I$src/kits -idirafter $src/3rd"
cxxflags="-std=c++17 -D_GNU_SOURCE -fno-strict-aliasing -g -I$src -I$src/kit -I$src/kits -idirafter $src/3rd"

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
# 3rd/hey_imgui.cc (hey_sdl3.c is Windows pragmas only).
g++ $cxxflags $pkg_cflags -c "$src/3rd/hey_imgui.cc" -o "$out/hey_imgui.o" >"$out/hey_imgui.log" 2>&1 ||
  check_failure "3rd/hey_imgui.cc (g++)" "$out/hey_imgui.log"

gcc $cflags $pkg_cflags -c "$src/kits.c" -o "$out/kits.o" >"$out/kits.log" 2>&1 ||
  check_failure "kits.c (gcc)" "$out/kits.log"

gcc $cflags $pkg_cflags -c "$src/kit.c" -o "$out/kit.o" >"$out/kit.log" 2>&1 ||
  check_failure "kit.c (gcc)" "$out/kit.log"

gcc $cflags $pkg_cflags -c "$root/tools/kitref/shims.c" -o "$out/shims.o" >"$out/shims.log" 2>&1 ||
  check_failure "tools/kitref/shims.c (gcc)" "$out/shims.log"

if [ "$failed" -ne 0 ] || [ ! -s "$out/kit.o" ] || [ ! -s "$out/kits.o" ] ||
   [ ! -s "$out/hey_imgui.o" ] || [ ! -s "$out/shims.o" ]; then
  echo "KIT reference build FAILED."
  echo "Failed translation units:$failed_units"
  echo "See the compiler diagnostics above and build/kitref/*.log."
  exit 1
fi

gcc $cflags $pkg_cflags -I"$root/tools/kitref" -c "$root/tools/kitref/probe.c" \
  -o "$out/probe.o" >"$out/probe.log" 2>&1
status=$?
if [ "$status" -ne 0 ]; then
  check_failure "tools/kitref/probe.c (gcc)" "$out/probe.log"
  echo "KIT reference probe build FAILED."
  exit 1
fi

g++ "$out/kit.o" "$out/kits.o" "$out/hey_imgui.o" "$out/shims.o" "$out/probe.o" \
  $pkg_libs -lm -ldl -lpthread -o "$out/probe" >"$out/link.log" 2>&1
status=$?
if [ "$status" -ne 0 ]; then
  echo "KIT reference link FAILED:"
  sed 's/^/  /' "$out/link.log"
  exit 1
fi

echo "built $out/probe"
