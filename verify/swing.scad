// Swings the lid shut over a box filled to the roof and keeps whatever the lid
// would cut out of the contents. Driven by swing.sh; nothing left means it closes.
include <../deckbox.scad>
part = "none";

// Lid angles to test, in degrees
angles = [for (a = [0.5 : 0.5 : 100]) a];
// Volume of the marker that keeps the export from being empty
marker = 1;

// Everything that fits in the bottom, standing straight up to the roof.
module contents() {
  depth = drop - floor_t;
  translate([-inner_x / 2 + 0.01, inner_y / 2 - slot_y, -depth])
    cube([inner_x - 0.02, slot_y, depth + lid_h - roof_t - 0.01]);
}

intersection() {
  contents();
  union() for (a = angles)
    translate([0, outer_y / 2 + hl_pin_offset, 0]) rotate([-a, 0, 0])
      translate([0, -outer_y / 2 - hl_pin_offset, 0]) top();
}
translate([0, 0, 500]) cube(marker);
