# Hinged box generator

A parametric, 3D-printable box with a screw hinge and a swing latch, plus a
web app to size it. It started as an MTG deck box modelled in Blender
(`reference/box-v4end.blend`); the default settings reproduce that box.

## Layout

- `hinge.scad` – the hinge and latch as a reusable OpenSCAD library
- `deckbox.scad` – the box, built on the library
- `demo.scad` – a plain box showing the library on its own
- `web/` – the web app (OpenSCAD compiled to WebAssembly, three.js preview)
- `verify/` – compares the OpenSCAD output with the reference blend

## Commands

    npm run dev      # serve the app at http://127.0.0.1:8765/web/
    npm run build    # assemble the static site in dist/
    npm run verify   # needs Blender and OpenSCAD installed
    npm run verify:swing   # checks the lid closes over a full box

## Hardware

Each hinge and latch block takes three M3x25 screws and nuts. Boxes under
68 mm wide have one block, wider boxes have two.
