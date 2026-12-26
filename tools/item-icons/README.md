# Item icons

Every icon in `resources/[hmrp]/hmrp-inventory/html/images` is a 3D model, built in three.js
and rendered photo-realistically in Blender Cycles (path tracing). The render uses studio
softbox lighting, real glass and metal, bevelled edge highlights and a contact shadow, on a
transparent background. New items rendered the same way match the existing set.

| File | What |
| --- | --- |
| `lib.js` | shape helpers, materials, `fillet` (rounded outlines), `named` (surface tags) |
| `items1.js` | food, drink, medical, phone, radio, cards and licenses |
| `items2.js` | vehicle items, tools, mechanic parts, crafting materials |
| `items3.js` | ammo and weapons |
| `items4.js` | jerrycan, car door, brake pads, tyre, plastic, glass, sandwich |
| `export.js` | builds each model in headless Chromium and saves `glb/<name>.glb` with its camera |
| `blrender.py` | Blender Cycles studio render of `glb/` to `rout/<name>.png` (512 px) |
| `finalize.py` | trims, squares and scales to 256 px into the inventory's `html/images` |
| `run.js` | quick three.js preview render to `out/` (no Blender needed) |

## Render

```
npm install
pip install bpy                       # Blender as a Python module (Python 3.13 for Blender 5.3)
node export.js                        # all items, or: node export.js water cola
python blrender.py                    # all of glb/, or: python blrender.py water cola
python3 finalize.py rout              # into the inventory, or: python3 finalize.py rout water cola
python3 sheet.py                      # contact sheet of out/ -> sheet.png
```

`blrender.py` settings, as environment variables: `SAMPLES` (default 160; 24 is enough for a draft),
`SIZE` (512), `OUT` (`rout`), `EXPO` (light strength, 0.35) and `VT` (view transform,
`Khronos PBR Neutral`). On a 4-core CPU one item takes about a minute at 128 samples.

## Add an item

The file name must be the item's name in `hmrp-inventory/shared/items.lua`. In one of the `items*.js` files:

```js
add('my_item', () => group(
  rbox(1, 0.5, 0.4, 0.06, mat.plastic(0x2563eb)),                       // rounded box
  at(cyl(0.1, 0.1, 0.3, named(mat.metal(), 'brushed')), 0, 0.4, 0),     // cylinder, moved up
  extrude(fillet([[0, 0], [1, 0], [1, 0.4], [0, 0.4]], 0.05), 0.1, mat.matte(0x222222)),
), { ry: -0.5 });                                                        // view: rx, ry, rz, camY, zoom
```

- Shapes: `rbox`, `box`, `cyl`, `sphere`, `torus`, `lathe`/`slathe` (bottles, cans, anything turned),
  `extrude` (a 2D outline made 3D, with optional holes), `tube`. Wrap outlines in `fillet()` so the
  corners are rounded: sharp corners are what makes a model look fake.
- Materials: `mat.plastic`, `gloss`, `paint`, `metal`, `matte`, `rubber`, `glass`, `emissive`, and
  `mat.map(tex(...))` for printed labels drawn on a canvas.
- Surface tags with `named(material, tag)`, applied in Cycles: `stipple` (grip texture), `brushed`
  (brushed metal), `cast` (bead-blasted metal), `polymer`, `knurl`, `fabric`, `worn`.

Or skip all this and drop your own 256 x 256 transparent PNG named after the item into `html/images`.
