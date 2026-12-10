// Plain box using hinge.scad: shows how the hinge and latch drop onto any wall.
include <hinge.scad>

/* [Box] */
width = 80;
depth = 50;
bottom_h = 40;
top_h = 20;
wall = 2;
// Hinge positions along the back wall, measured from the centre
hinge_x = [-22, 22];
latch_x = [0];

/* [View] */
// "assembled" | "bottom" | "top" | "clip"
part = "assembled";
open_angle = 0;

assert(min(hinge_x) - hl_width / 2 >= -width / 2 && max(hinge_x) + hl_width / 2 <= width / 2,
       "hinge sticks out past the side of the box");
assert(len(hinge_x) < 2 || hinge_x[1] - hinge_x[0] >= hl_width + 2, "hinges overlap");

module shell(h) {
  difference() {
    translate([-width / 2, -depth / 2, 0]) cube([width, depth, h]);
    translate([-width / 2 + wall, -depth / 2 + wall, wall])
      cube([width - 2 * wall, depth - 2 * wall, h]);
  }
}

module at_back(x) { translate([x, depth / 2, 0]) children(); }
module at_front(x) { translate([x, -depth / 2, 0]) rotate([0, 0, 180]) children(); }

module bottom() {
  difference() {
    union() {
      translate([0, 0, -bottom_h]) shell(bottom_h);
      for (x = hinge_x) at_back(x) hinge_bottom(bottom_h, end_chamfer = 0);
      for (x = latch_x) at_front(x) latch_bottom(bottom_h, end_chamfer = 0);
    }
    for (x = hinge_x) at_back(x) hinge_cut();
    for (x = latch_x) at_front(x) latch_cut_bottom(flip = true);
  }
}

module top() {
  difference() {
    union() {
      mirror([0, 0, 1]) translate([0, 0, -top_h]) shell(top_h);
      for (x = hinge_x) at_back(x) hinge_top(top_h, end_chamfer = 0);
      for (x = latch_x) at_front(x) latch_top(top_h, end_chamfer = 0);
    }
    for (x = hinge_x) at_back(x) hinge_cut();
    for (x = latch_x) at_front(x) latch_cut_top(flip = true);
  }
}

module lid_swing() {
  translate([0, depth / 2 + hl_pin_offset, 0]) rotate([-open_angle, 0, 0])
    translate([0, -depth / 2 - hl_pin_offset, 0]) children();
}

if (part == "bottom") bottom();
if (part == "top") rotate([180, 0, 0]) top();
if (part == "clip") latch_clip(flat = true);
if (part == "assembled") {
  color("SteelBlue") bottom();
  lid_swing() {
    color("Peru") top();
    color("YellowGreen") for (x = latch_x) at_front(x) latch_clip();
  }
}
