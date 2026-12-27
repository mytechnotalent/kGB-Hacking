#!/usr/bin/env bash
#
# build.sh - assemble, link and fix the kGB ROM with RGBDS.
#
# Usage: ./build.sh
# Output: kgb.gb (32 KiB) and kgb.sym (symbol map).
#
set -euo pipefail
cd "$(dirname "$0")"

# Module link order. Dependencies are resolved by the linker, but keeping a
# deliberate order documents how the engine is layered.
MODS="header oam_dma input rng math levels state player enemy bullet game password demo hud video oam tiles main"

mkdir -p build
OBJS=""
for f in $MODS; do
  rgbasm -i src/ -o "build/$f.o" "src/$f.asm"
  OBJS="$OBJS build/$f.o"
done

rgblink -o kgb.gb -n kgb.sym $OBJS
rgbfix -v -p 0xFF kgb.gb

echo "built kgb.gb: $(wc -c < kgb.gb) bytes"
