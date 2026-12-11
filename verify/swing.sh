#!/bin/sh
# Checks that the lid closes over full-height contents for a range of box sizes.
set -e
cd "$(dirname "$0")/.."
OPENSCAD=${OPENSCAD:-/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD}
mkdir -p out
check() {
  name=$1; shift
  "$OPENSCAD" -q --backend=manifold --export-format binstl "$@" \
    -o "out/swing_${name}.stl" verify/swing.scad 2>&1 | grep -v "^$" || true
  # the marker cube accounts for 1 mm^3
  node verify/stl_volume.mjs "out/swing_${name}.stl"
}
check default
check single -D compartments=1
check single_pouch -D compartments=1 -D pouch=30
check short -D compartments=1 -D inside_width=40 -D card_w=30 -D card_h=41
check tall_lid -D compartments=1 -D card_w=40 -D lid_h=40
check wide -D compartments=3 -D inside_width=90
