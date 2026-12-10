# Hinged box generator

Context for picking this project up in a new session. See `README.md` for the
short public description.

## What this is

Tumi modelled an MTG deck box by hand in Blender (hinge, swing latch, M3x25
screws) and printed it; it works. This repo turns that design into:

1. A reusable hinge + latch library, so new boxes do not need the hinge
   remodelled (`hinge.scad`).
2. A parametric box generator with a web app, to host on Tumi's own page and
   link from MakerWorld (`deckbox.scad`, `web/`).

The original Blender file must never be modified. A copy lives in
`reference/box-v4end.blend` and is only read. The originals are in
`/Users/tumi/Documents/models/box/`.

## Layout

- `hinge.scad` – library. "add" modules are unioned into a part, "cut" modules
  subtracted afterwards (same idea as the `Negatives` collection in the blend).
  Modules: `hinge_bottom`, `hinge_top`, `hinge_cut`, `latch_bottom`,
  `latch_top`, `latch_cut_bottom`, `latch_cut_top`, `latch_slot`, `latch_clip`.
  All share one local frame: X along the screw (centred), Y outward from the
  wall (wall face at y = 0), Z up (seam at z = 0). Parameters are `hl_*`.
- `deckbox.scad` – the box. Frame: X across the card stack, Y along the box
  (latch at -Y, hinge at +Y), seam at z = 0. `part` selects the output:
  `assembled`, `bottom`/`top`/`clip` (print orientation), or
  `bottom_placed`/`top_placed`/`clip_placed` (in place, used by the web
  preview and verification).
- `demo.scad` – plain box using only the library.
- `web/` – static app, no build step and no dependencies to install.
  - `worker.js` runs OpenSCAD (WebAssembly, Manifold backend) on the two
    `.scad` files and returns binary STL. One fresh instance per part.
  - `app.js` holds the form state, three.js preview and downloads. The lid
    angle slider only rotates meshes; it does not rebuild.
  - `vendor/` has the official OpenSCAD WASM snapshot (2026.12.08, from
    files.openscad.org/snapshots) and three.js 0.170.
  - Sources are fetched from `./scad/` (built site) or `../` (repo).
- `verify/` – exports the reference meshes from Blender and reports the volume
  of the difference in both directions.
- `serve.mjs`, `build.mjs` – dev server and `dist/` assembly. Tooling is Node
  on purpose; the only Python is `verify/export_reference.py`, which runs
  inside Blender.

## Commands

    npm run dev      # http://127.0.0.1:8765/web/
    npm run build    # dist/, upload to any static host (about 11 MB)
    npm run verify   # needs /Applications/Blender.app and OpenSCAD.app

OpenSCAD was installed with `brew install --cask openscad@snapshot` (the
stable cask is disabled in Homebrew). Always pass `--backend=manifold`.

## The design, as measured from the blend

- Hinge and latch each sit in a fixed 25 mm wide block, independent of box
  width: two 6.33 mm outer knuckles/ribs, a 12.13 mm middle, 0.1 mm gaps.
- Hinge: knuckle radius 5, screw axis 8 mm out from the wall on the seam,
  3.2 mm hole, 6 mm round head/nut pockets (1.05 and 2.65 deep), 6 mm rib
  with a 7-over-12 support slope.
- Latch: 8 mm ribs, screws 4.14 mm out from the wall, pivot 10.5 above and
  catch 12.1 below the seam. The clip (11.52 wide) hangs on the pivot screw
  in the lid and hooks the catch screw in the bottom.
- Box: side walls 2, end walls 1.2, floor 3.69, roof 3, divider 2, lid 21
  high, 2 mm chamfers, a 2 mm rim band around the seam, a 1 mm lid skirt on
  the long sides and latch end, decorative ribs on the long sides.
- Original cavity: two 68 x 33 x 92 mm compartments (50 sleeved cards each
  at 0.66 mm per card).

## Verification baseline

At default parameters `npm run verify` should report roughly:

- hinge/latch regions: about 1 mm^3 difference or less
- whole bottom: 14 mm^3 missing out of 88,082 (zero-thickness slivers)
- whole lid: under 1 mm^3
- clip: 2.5 / 4 mm^3 out of 2,886 (facet count differences)

If these jump after a change to the `.scad` files, the default box no longer
matches the printed original. `verify_box.scad` sets `bottom_rib_shift =
-0.14` because the bottom side ribs in the blend sit 0.14 mm off the lid's.

## Rules in the generator

- Outside width must be at least 25 mm (inside 21 mm, 32 single-sleeved cards).
- Outside width of 68 mm or more gets two hinge and two latch blocks, 6 mm in
  from each corner.
- Inside height must be at least 41 mm (latch needs the room).
- Rim must stay at or under `hl_max_rim()` (2 mm) for the hinge to swing.
- Boxes under 120 mm long get one centred side rib instead of two.

## Web app behaviour

- Two tabs: "Box size" (default; inside width/length/height, compartments
  split the length evenly) and "MTG cards" (cards per compartment, sleeve
  preset, dice compartment, compartment size).
- Sleeve presets set thickness and compartment size together: unsleeved
  0.32 mm / 65 x 89, single 0.66 / 68 x 92 (the original), double 0.8 / 68 x
  92. Only the single-sleeved numbers come from the real box; the others are
  estimates.
- Settings are stored in the URL hash for sharing.

## Not verified

- Only the original size has been printed. Other sizes, the two-block wide
  layout, the dice compartment and `demo.scad` are untested in print.
- Lid swing collisions are not checked for boxes other than the original.
- The tab layout and sleeve presets were added after the last successful
  browser test (headless Firefox stopped starting); they have only been
  syntax-checked and exercised through the OpenSCAD CLI.
- Not tried on a phone.

## Ideas not started

- Blender geometry-nodes version of the hinge, for Tumi to play with.
- Running `deckbox.scad` in MakerWorld's parametric customiser (nice to have,
  not a priority).
- Hosting the built site.

## Working preferences

- Keep the look of the original box; a generic plain box is not the goal.
- Prefer Node over Python for tooling.
- Commit only when asked.
