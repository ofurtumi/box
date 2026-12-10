// Places the library parts where they sit in box-v4end.blend and compares them
// with the reference meshes. Driven by verify.sh:
//   part = "bottom" | "top" | "clip"
//   mode = "mine" | "ref" | "mine_minus_ref" | "ref_minus_mine"
include <../hinge.scad>

part = "bottom";
mode = "mine";

// Reference placement (mm)
cx = -1;
seam_z = 72.6;
hinge_wall_y = 81.95;
latch_wall_y = -58.45;
drop = 77.69;
rise = 21;
// Compare only what sticks out past the 2 mm seam rim: that is all hinge / latch.
rim = 2.05;

module at_hinge() { translate([cx, hinge_wall_y, seam_z]) children(); }
module at_latch() { translate([cx, latch_wall_y, seam_z]) rotate([0, 0, 180]) children(); }

module region() {
  if (part == "clip") cube(1000, center = true);
  else {
    translate([-100, hinge_wall_y + rim, -100]) cube([200, 100, 300]);
    translate([-100, latch_wall_y - rim - 100, -100]) cube([200, 100, 300]);
  }
}

module mine() {
  if (part == "bottom") difference() {
    union() { at_hinge() hinge_bottom(drop); at_latch() latch_bottom(drop); }
    at_hinge() hinge_cut();
    at_latch() latch_cut_bottom(flip = true);
  }
  if (part == "top") difference() {
    union() { at_hinge() hinge_top(rise); at_latch() latch_top(rise); }
    at_hinge() hinge_cut();
    at_latch() latch_cut_top(flip = true);
  }
  if (part == "clip") at_latch() latch_clip();
}

module ref() { import(str("../out/ref_", part, ".stl"), convexity = 10); }

intersection() {
  region();
  if (mode == "mine") mine();
  if (mode == "ref") ref();
  if (mode == "mine_minus_ref") difference() { mine(); ref(); }
  if (mode == "ref_minus_mine") difference() { ref(); mine(); }
}
