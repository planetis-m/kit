#!/bin/sh
# Build the raylib BVH benchmark. Clones raylib 6.2 into
# nimcache/a7-raylib/raylib when missing, builds it static Release with its
# SDL desktop backend against the system SDL3, then compiles bvh.c with the
# same release flags Nimony applies to generated C.
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)
cache="$root/nimcache/a7-raylib"
raylib="$cache/raylib"
marker="$cache/raylib-sdl3-release.marker"

mkdir -p "$cache"

if [ ! -f "$raylib/src/raylib.h" ]; then
  git clone --depth 1 --branch 6.2 \
    https://github.com/raysan5/raylib.git "$raylib"
fi

sdl_include=$(pkg-config --variable=includedir sdl3)
sdl_libdir=$(pkg-config --variable=libdir sdl3)
sdl_libs=$(pkg-config --libs sdl3)
sdl_cflags=$(pkg-config --cflags sdl3)

if [ ! -f "$raylib/src/libraylib.a" ] || [ ! -f "$marker" ]; then
  jobs=$(nproc 2>/dev/null || echo 2)
  make -C "$raylib/src" clean
  make -C "$raylib/src" -j"$jobs" \
    RAYLIB_BUILD_MODE=RELEASE \
    PLATFORM=PLATFORM_DESKTOP_SDL \
    SDL_INCLUDE_PATH="$sdl_include" \
    SDL_LIBRARY_PATH="$sdl_libdir" \
    SDL_LIBRARIES="$sdl_libs" \
    CUSTOM_CFLAGS="-DUSING_SDL3_PACKAGE $sdl_cflags"
  touch "$marker"
fi

# Same compiler flags Nimony's release build applies to generated C
# (nimcache build manifest), omitting defines that only apply to kit's C TUs.
# shellcheck disable=SC2086
gcc -O3 -fwrapv -fno-math-errno -Wno-attributes \
  -Wno-stringop-overflow -Wno-builtin-declaration-mismatch -pthread \
  -o "$root/bench/raylib_bvh/bvh" \
  "$root/bench/raylib_bvh/bvh.c" \
  -I"$raylib/src" \
  "$raylib/src/libraylib.a" \
  -lGL -lm -lpthread -ldl -lrt \
  $sdl_libs
