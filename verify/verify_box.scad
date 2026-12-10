// Compares deckbox.scad (default parameters) with the whole reference parts.
//   part = "bottom" | "top" | "clip"
//   mode = "mine" | "ref" | "mine_minus_ref" | "ref_minus_mine"
ref_part = "bottom";
mode = "mine";
include <../deckbox.scad>
part = "none";
bottom_rib_shift = -0.14;

module mine() {
  // reference origin: box centre at x = -1, y = 11.75, seam at z = 72.6
  translate([-1, 11.75, 72.6]) {
    if (ref_part == "bottom") bottom();
    if (ref_part == "top") top();
    if (ref_part == "clip") clips();
  }
}
module ref() { import(str("../out/ref_", ref_part, ".stl"), convexity = 10); }

if (mode == "mine") mine();
if (mode == "ref") ref();
if (mode == "mine_minus_ref") difference() { mine(); ref(); }
if (mode == "ref_minus_mine") difference() { ref(); mine(); }
