// Modular screw hinge + swing latch, measured from box-v4end.blend.
//
// Usage:  include <hinge.scad>
//
//   difference() {
//     union() { my_bottom(); translate(p) hinge_bottom(drop = 60); }
//     translate(p) hinge_cut();
//   }
//
// Every module uses the same local frame:
//   X  along the screw, centred on the block
//   Y  outward from the wall, wall outer face at y = 0
//   Z  up, seam between bottom and top at z = 0
//
// Each feature has "add" modules (union into the part) and "cut" modules
// (subtract from the part after the union).
//
// Hardware: 3x M3x25 screw + nut (1 hinge, 2 latch).

/* [Block] */
// Overall width, outer rib face to outer rib face
hl_width = 25;
// Width of the middle section (top hinge knuckle / gap the clip sits in)
hl_mid_w = 12.134;
// Axial clearance on each side of the middle knuckle
hl_gap = 0.1;
// How far the add-shapes sink into the wall
hl_embed = 0.2;

/* [Screw] */
hl_pin_d = 3.2;
hl_pocket_d = 6;
hl_head_pocket = 1.05;
hl_nut_pocket = 2.65;

/* [Hinge] */
hl_knuckle_r = 5;
// Screw axis distance from the wall face
hl_pin_offset = 8;
// Thickness of the rib that carries the knuckle down the wall
hl_rib_t = 6;
// Vertical face below the knuckle before the support slope starts
hl_gusset_top = 3;
// Height of the support slope (7 out over 12 down = printable without supports)
hl_gusset_h = 12;

/* [Latch] */
hl_latch_rib_t = 8;
// 45 degree chamfer on the latch ribs at the seam
hl_latch_seam_chamfer = 3;
// Latch screw distance from the wall face
hl_latch_pin_y = 4.14;
// Pivot screw height in the top part
hl_latch_pivot_z = 10.5;
// Catch screw height in the bottom part
hl_latch_catch_z = -12.1;
hl_clip_w = 11.52;
hl_clip_hole_d = 3.52;
// Gap between clip and wall
hl_clip_wall_gap = 0.34;
hl_clip_t = 7.6;

hl_eps = 0.1;
hl_fn = 128;

// Thickest seam rim the hinge clears (1 mm to the swinging knuckle)
function hl_max_rim() = hl_pin_offset - hl_knuckle_r - 1;

// How much longer the lid's cavity must be than the bottom's at the end away
// from the hinge, so that contents standing `height` above the seam clear the
// closing lid. `reach` runs from the outer face of the hinge wall to the far
// inside wall of the bottom.
function hl_swing_gap(reach, height) =
  let (r = reach + hl_pin_offset) sqrt(r * r + height * height) - r;

function _hl_side_x0() = hl_mid_w / 2 + hl_gap;
function _hl_arc(c, r, a0, a1) =
  let (n = max(2, ceil(abs(a1 - a0) / 360 * hl_fn)))
  [for (i = [0 : n]) c + r * [cos(a0 + (a1 - a0) * i / n), sin(a0 + (a1 - a0) * i / n)]];

// Extrude a (y, z) profile along X from x0 to x1.
module _hl_extrude_x(x0, x1) {
  translate([x0, 0, 0]) rotate([90, 0, 90]) linear_extrude(x1 - x0) children();
}

module _hl_cyl_x(d, x0, x1, y, z) {
  translate([x0, y, z]) rotate([0, 90, 0]) cylinder(d = d, h = x1 - x0, $fn = 64);
}

// End of a rib that runs to the chamfered edge of the part: chamfered on the
// outside, flat to the edge plane, filling the wedge left by the wall chamfer.
function _hl_rib_end(t, len, ch) = [
  [t, -(len - ch)], [t - ch, -len], [-ch, -len], [0, -(len - ch)], [-hl_embed, -(len - ch)]
];

// Bottom-leaf profile; the top leaf is the same mirrored in z.
// len = undef gives the knuckle with its support slope only (no rib).
function _hl_leaf_profile(len, ch) = concat(
  [[-hl_embed, 0]],
  _hl_arc([hl_pin_offset, 0], hl_knuckle_r, 180, 0),
  [[hl_pin_offset + hl_knuckle_r, -hl_gusset_top],
   [hl_rib_t, -(hl_gusset_top + hl_gusset_h)]],
  is_undef(len)
    ? [[-hl_embed, -(hl_gusset_top + hl_gusset_h)
          - (hl_rib_t + hl_embed) * hl_gusset_h / (hl_pin_offset + hl_knuckle_r - hl_rib_t)]]
    : _hl_rib_end(hl_rib_t, len, ch)
);

function _hl_latch_rib_profile(len, ch) = concat(
  [[-hl_embed, 0],
   [hl_latch_rib_t - hl_latch_seam_chamfer, 0],
   [hl_latch_rib_t, -hl_latch_seam_chamfer]],
  _hl_rib_end(hl_latch_rib_t, len, ch)
);

module _hl_check_len(len, ch, min_len) {
  assert(is_undef(len) || len >= min_len + ch,
         str("rib length ", len, " is too short, needs at least ", min_len + ch));
}

// ---------------------------------------------------------------- hinge

// Two outer knuckles with ribs running `drop` down the wall of the bottom part.
module hinge_bottom(drop, end_chamfer = 2) {
  _hl_check_len(drop, end_chamfer, hl_gusset_top + hl_gusset_h);
  for (s = [0, 1]) mirror([s, 0, 0])
    _hl_extrude_x(_hl_side_x0(), hl_width / 2)
      polygon(_hl_leaf_profile(drop, end_chamfer));
}

// Middle knuckle with a rib running `rise` up the wall of the top part.
module hinge_top(rise, end_chamfer = 2) {
  _hl_check_len(rise, end_chamfer, hl_gusset_top + hl_gusset_h);
  mirror([0, 0, 1])
    _hl_extrude_x(-hl_mid_w / 2, hl_mid_w / 2)
      polygon(_hl_leaf_profile(rise, end_chamfer));
}

// Screw hole, head pocket (+x) and nut pocket (-x). flip swaps head and nut.
module _hl_screw_cut(y, z, flip = false) {
  w = hl_width / 2;
  mirror([flip ? 1 : 0, 0, 0]) {
    _hl_cyl_x(hl_pin_d, -w - hl_eps, w + hl_eps, y, z);
    _hl_cyl_x(hl_pocket_d, w - hl_head_pocket, w + hl_eps, y, z);
    _hl_cyl_x(hl_pocket_d, -w - hl_eps, -w + hl_nut_pocket, y, z);
  }
}

// Subtract from both the bottom and the top part.
module hinge_cut(flip = false) {
  _hl_screw_cut(hl_pin_offset, 0, flip);
}

// ---------------------------------------------------------------- latch

module _hl_latch_ribs(len, ch) {
  _hl_check_len(len, ch, hl_latch_seam_chamfer);
  for (s = [0, 1]) mirror([s, 0, 0])
    _hl_extrude_x(_hl_side_x0(), hl_width / 2)
      polygon(_hl_latch_rib_profile(len, ch));
}

module latch_bottom(drop, end_chamfer = 2) {
  _hl_latch_ribs(drop, end_chamfer);
}

module latch_top(rise, end_chamfer = 2) {
  mirror([0, 0, 1]) _hl_latch_ribs(rise, end_chamfer);
}

// Catch screw; the clip hooks onto it between the ribs.
module latch_cut_bottom(flip = false) {
  _hl_screw_cut(hl_latch_pin_y, hl_latch_catch_z, flip);
}

// Pivot screw the clip hangs from.
module latch_cut_top(flip = false) {
  _hl_screw_cut(hl_latch_pin_y, hl_latch_pivot_z, flip);
}

// Clears anything on the wall (a seam rim, for example) out of the clip's way.
// below / above are measured from the seam.
module latch_slot(below, above) {
  x = _hl_side_x0();
  translate([-x, 0, -below]) cube([2 * x, hl_latch_rib_t + hl_eps, below + above]);
}

module _hl_clip_2d() {
  y0 = hl_clip_wall_gap;
  y1 = y0 + hl_clip_t;
  py = hl_latch_pin_y;
  // heights relative to the catch screw
  cz = hl_latch_catch_z;
  head_z = hl_latch_pivot_z + 0.1;
  notch_top = cz + 1.29;
  notch_bot = cz - 1.29;
  hook_bot = cz - 6.8;
  tab_z = cz - 12.4;
  difference() {
    polygon(concat(
      _hl_arc([py, head_z], hl_clip_t / 2, 180, 0),
      // finger tab
      _hl_arc([y1 - 1.9, tab_z], 1.9, 0, -180),
      _hl_arc([py - 1.5, hook_bot - 1.5], 1.5, 0, 90),
      // hook
      _hl_arc([y0 + 1, hook_bot + 1], 1, -90, -180),
      _hl_arc([y0 + 1, notch_bot - 1], 1, 180, 90),
      [[py + 0.1, notch_bot], [py + 0.1, notch_top]],
      _hl_arc([y0 + 1, notch_top + 1], 1, -90, -180)
    ));
    // slot that slides over the catch screw, open towards the wall
    hull() {
      translate([py + 0.1, cz - 0.08]) scale([1.17, 1.42]) circle(r = 1, $fn = 64);
      translate([-1, cz - 0.08 - 1.42]) square([1, 2.84]);
    }
    translate([py, hl_latch_pivot_z]) circle(d = hl_clip_hole_d, $fn = 64);
  }
}

// The clip in its closed position. flat = true lays it on the bed for printing.
module latch_clip(flat = false) {
  if (flat)
    linear_extrude(hl_clip_w) _hl_clip_2d();
  else
    _hl_extrude_x(-hl_clip_w / 2, hl_clip_w / 2) _hl_clip_2d();
}
