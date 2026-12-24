#!/bin/sh
# Build ./ocean-bake: machin only, no window libraries.
set -e
cd "$(dirname "$0")/.."
mkdir -p build
machin encode src/spectrum.src bake/kit.src bake/main.src > build/bake.mfl
# BAKE_CFLAGS / BAKE_LDFLAGS: where zlib is, on a box without its headers installed
machin build build/bake.mfl -o "${1:-ocean-bake}" --cflags "${BAKE_CFLAGS:-}" --ldflags "${BAKE_LDFLAGS:-}"
