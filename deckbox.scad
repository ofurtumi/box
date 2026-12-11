// Parametric hinged box. The defaults reproduce the deck box in box-v4end.blend.
//
// Frame: X across the card stack (along the hinge screw), Y along the box
// (latch end at -Y, hinge end at +Y), Z up with the seam at z = 0.
include <hinge.scad>

/* [Size] */
// Number of compartments side by side
compartments = 2;
// Inside width; 0 works it out from the cards below
inside_width = 0;
// Inside length of one compartment (sleeved card width plus slack)
card_w = 68;
// Inside height (sleeved card height plus slack; sleeves measure 92.5)
card_h = 93.5;

/* [Cards] */
// Sleeved cards per compartment
cards = 50;
// Thickness of one sleeved card
card_t = 0.66;
// Length of an extra compartment for dice at the hinge end, 0 for none
pouch = 0;

/* [Output] */
// "assembled" | "bottom" | "top" | "clip"
part = "assembled";
// Lid angle in the assembled view
open_angle = 0;

/* [Shell] */
side_wall = 2;
end_wall = 1.2;
floor_t = 3.69;
roof_t = 3;
divider = 2;
// Outer height of the lid
lid_h = 21;
chamfer = 2;
// Band around the seam
rim = 2;
rim_h = 3;
// Skirt on the lid that overlaps the bottom
lip = 1;
// Extra lid length at the latch end, so that full-height contents clear the
// closing lid; -1 works it out
swing_gap = -1;
// Decorative ribs on the long sides
side_ribs = true;
side_rib_w = 2.5;
// Rib centre distance from each end of the box
side_rib_inset = 28.93;

/* [Hidden] */
// Only for matching the reference file, where the bottom ribs sit 0.14 off.
bottom_rib_shift = 0;
// How far the cavity mouth widens at the seam
flare_x = side_wall;
flare_y = end_wall - 0.2;
// Hinge blocks keep at least this far from the box corner
block_margin = 6;
// Spare room on top of the worked-out swing gap, for contents leaning over
swing_margin = 0.5;

inner_x = inside_width > 0 ? inside_width : cards * card_t;
// Length of the bottom's cavity, where the contents stand
slot_y = compartments * card_w + (compartments - 1) * divider
       + (pouch > 0 ? pouch + divider : 0);
// The lid swings down in an arc, so its latch-end wall would hit the top
// corner of anything standing against the bottom's latch-end wall. The lid's
// cavity is longer by this much and the bottom's wall thicker to match.
latch_gap = swing_gap >= 0 ? swing_gap
  : ceil((hl_swing_gap(slot_y + end_wall, lid_h - roof_t) + swing_margin) * 10) / 10;
// Length of the lid's cavity
inner_y = slot_y + latch_gap;
outer_x = inner_x + 2 * side_wall;
outer_y = inner_y + 2 * end_wall;
drop = card_h - (lid_h - roof_t) + floor_t;

// One block up to 70 mm wide, then two.
block_x = outer_x < 2 * hl_width + 3 * block_margin
  ? [0]
  : [-(outer_x / 2 - hl_width / 2 - block_margin), outer_x / 2 - hl_width / 2 - block_margin];

assert(compartments >= 1 && compartments == floor(compartments), "compartments must be a whole number, 1 or more");
assert(outer_x >= hl_width,
       str("box is ", outer_x, " mm across, the hinge needs ", hl_width, " mm: ",
           inside_width > 0
             ? str("inside width of at least ", hl_width - 2 * side_wall, " mm")
             : str("at least ", ceil((hl_width - 2 * side_wall) / card_t), " cards per compartment")));
assert(card_w >= 10, "compartments are shorter than 10 mm, use fewer compartments or a longer box");
assert(rim <= hl_max_rim(), "rim is too thick for the hinge to swing past");
assert(drop >= -hl_latch_catch_z + 14,
       str("too low for the latch: inside height of at least ",
           ceil(-hl_latch_catch_z + 14 + lid_h - roof_t - floor_t), " mm"));
assert(lid_h >= hl_latch_pivot_z + 4, "lid is too low for the latch pivot");
assert(pouch == 0 || pouch >= 15, "dice pouch needs to be at least 15 mm long");

// Box with the edges of its -z face chamfered, top face at z = 0.
// ch_y lets the chamfer along the y edges differ (0 for the thin side ribs).
module chamfered_block(x, y, h, ch, ch_y) {
  cy = is_undef(ch_y) ? ch : ch_y;
  hull() {
    translate([0, 0, -h + ch]) linear_extrude(h - ch)
      square([x, y], center = true);
    translate([0, 0, -h]) linear_extrude(0.001)
      square([x - 2 * ch, y - 2 * cy], center = true);
  }
}

// Rim band hanging below the seam, tapering back into the wall.
module rim_band() {
  hull() {
    translate([0, 0, -rim_h]) linear_extrude(rim_h)
      square([outer_x + 2 * rim, outer_y + 2 * rim], center = true);
    translate([0, 0, -rim_h - rim]) linear_extrude(0.001)
      square([outer_x, outer_y], center = true);
  }
}

module side_rib_set(h, shift) {
  // Short boxes get one rib in the middle instead of two crowded together.
  rib_y = outer_y >= 120
    ? [-(outer_y / 2 - side_rib_inset), outer_y / 2 - side_rib_inset]
    : [0];
  if (side_ribs)
    for (y = rib_y)
      translate([0, y + shift, 0])
        chamfered_block(outer_x + 2 * rim, side_rib_w, h, chamfer, 0);
}

// Outer shape shared by both halves, drawn as the bottom (hanging below z = 0).
module shell(h, rib_shift = 0) {
  chamfered_block(outer_x, outer_y, h, chamfer);
  rim_band();
  side_rib_set(h, rib_shift);
}

// Cavity mouth, widest at the seam. gap is how far the cavity below it stops
// short of the lid's at the latch end.
module mouth(gap = 0) {
  hull() {
    translate([0, 0, -0.001]) linear_extrude(0.002)
      square([inner_x + 2 * flare_x, inner_y + 2 * flare_y], center = true);
    translate([0, gap / 2, -rim_h]) linear_extrude(0.001)
      square([inner_x, inner_y - gap], center = true);
  }
}

// Start of each compartment along Y, measured from the latch end of the lid's cavity.
function compartment_y(i) = latch_gap + i * (card_w + divider);

module bottom_cavity() {
  depth = drop - floor_t;
  mouth(latch_gap);
  translate([-inner_x / 2, -inner_y / 2, -depth]) {
    for (i = [0 : compartments - 1])
      translate([0, compartment_y(i), 0]) cube([inner_x, card_w, depth]);
    if (pouch > 0)
      translate([0, compartment_y(compartments), 0]) cube([inner_x, pouch, depth]);
  }
}

module top_cavity() {
  mirror([0, 0, 1]) mouth();
  translate([-inner_x / 2, -inner_y / 2, 0]) cube([inner_x, inner_y, lid_h - roof_t]);
}

// Outer ring of the rim where the lid skirt overlaps the bottom: both long
// sides and the latch end, leaving the latch blocks alone.
module lip_ring(round_hinge_end) {
  x1 = outer_x / 2 + rim;
  y1 = outer_y / 2 + rim;
  for (s = [0, 1]) mirror([s, 0, 0]) {
    // long side
    translate([x1 - lip, 0, 0]) rotate([90, 0, 90]) linear_extrude(lip) {
      if (round_hinge_end) {
        translate([-y1, -lip]) square([2 * y1 - lip, lip]);
        translate([y1 - lip, 0]) intersection() {
          circle(r = lip, $fn = 64);
          translate([0, -lip]) square(lip);
        }
      } else
        translate([-y1, -lip]) square([2 * y1, lip]);
    }
    // latch end, between the corner and the outermost latch block
    block_edge = max(block_x) + hl_width / 2;
    if (x1 > block_edge)
      translate([block_edge, -y1, -lip]) cube([x1 - block_edge, lip, lip]);
    // latch end, between two latch blocks
    if (len(block_x) > 1)
      translate([0, -y1, -lip]) cube([max(block_x) - hl_width / 2, lip, lip]);
  }
}

module at_hinge(x) { translate([x, outer_y / 2, 0]) children(); }
module at_latch(x) { translate([x, -outer_y / 2, 0]) rotate([0, 0, 180]) children(); }

module bottom() {
  difference() {
    union() {
      shell(drop, bottom_rib_shift);
      for (x = block_x) {
        at_hinge(x) hinge_bottom(drop, chamfer);
        at_latch(x) latch_bottom(drop, chamfer);
      }
    }
    bottom_cavity();
    lip_ring(false);
    for (x = block_x) {
      at_latch(x) latch_slot(rim_h + rim, 0);
      at_hinge(x) hinge_cut();
      at_latch(x) latch_cut_bottom(flip = true);
    }
  }
}

module top() {
  difference() {
    union() {
      mirror([0, 0, 1]) shell(lid_h);
      lip_ring(true);
      for (x = block_x) {
        at_hinge(x) hinge_top(lid_h, chamfer);
        at_latch(x) latch_top(lid_h, chamfer);
      }
    }
    top_cavity();
    for (x = block_x) {
      at_latch(x) latch_slot(lip, rim_h + rim);
      at_hinge(x) hinge_cut();
      at_latch(x) latch_cut_top(flip = true);
    }
  }
}

module clips() {
  for (x = block_x) at_latch(x) latch_clip();
}

module lid_swing() {
  translate([0, outer_y / 2 + hl_pin_offset, 0]) rotate([-open_angle, 0, 0])
    translate([0, -outer_y / 2 - hl_pin_offset, 0]) children();
}

// Single parts come out in print orientation.
if (part == "bottom") translate([0, 0, drop]) bottom();
if (part == "top") translate([0, 0, lid_h]) rotate([0, 180, 0]) top();
if (part == "clip") latch_clip(flat = true);
if (part == "assembled") {
  color("SteelBlue") bottom();
  lid_swing() {
    color("Peru") top();
    color("YellowGreen") clips();
  }
}
// Parts in place, for comparing with the reference and for the web preview.
if (part == "bottom_placed") bottom();
if (part == "top_placed") top();
if (part == "clip_placed") clips();
