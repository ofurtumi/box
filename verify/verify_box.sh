#!/bin/sh
# Compares deckbox.scad at default parameters against the reference blend.
set -e
cd "$(dirname "$0")/.."
BLENDER=${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}
OPENSCAD=${OPENSCAD:-/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD}
mkdir -p out
"$BLENDER" -b reference/box-v4end.blend --python verify/export_reference.py -- "$PWD/out" >/dev/null 2>&1
for part in bottom top clip; do
  for mode in mine ref mine_minus_ref ref_minus_mine; do
    "$OPENSCAD" -q --backend=manifold --export-format binstl \
      -D "ref_part=\"$part\"" -D "mode=\"$mode\"" \
      -o "out/box_${part}_${mode}.stl" verify/verify_box.scad 2>&1 | grep -v "^$" || true
  done
  node verify/stl_volume.mjs out/box_${part}_*.stl
done
