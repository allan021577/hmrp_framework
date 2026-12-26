# Item icons

Renders every icon in `hmrp-inventory/html/images` from a 3D model (three.js), with the same
studio lighting, reflections and soft shadow, so new items match the existing ones.

- `lib.js` - the studio (camera, lights, shadow), materials and shape helpers
- `items1.js` - food, medical, electronics, cards and licenses
- `items2.js` - vehicle items, tools, mechanic parts, crafting materials
- `items3.js` - ammo and weapons

## Render

```
npm install
npx playwright install chromium     # only if Playwright has no browser yet
node run.js                         # all items -> out/<name>.png (512 px)
node run.js water cola              # only these
python3 sheet.py                    # contact sheet of everything in out/ -> sheet.png
```

Then trim and scale them to 256 x 256 into `resources/[hmrp]/hmrp-inventory/html/images/<item name>.png`
(the file name must be the item's name in `shared/items.lua`), for example with Pillow:

```python
from PIL import Image
im = Image.open('out/water.png'); im = im.crop(im.getbbox())
side = int(max(im.size) * 1.08); sq = Image.new('RGBA', (side, side))
sq.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
sq.resize((256, 256), Image.LANCZOS).save('water.png', optimize=True)
```

## Add an item

In one of the `items*.js` files:

```js
add('my_item', () => group(
  rbox(1, 0.5, 0.4, 0.06, mat.plastic(0x2563eb)),             // rounded box
  at(cyl(0.1, 0.1, 0.3, mat.metal()), 0, 0.4, 0),             // cylinder, moved up
), { ry: -0.5 });                                              // view: rotation (rx, ry, rz), camY, zoom
```

Shapes: `rbox`, `box`, `cyl`, `sphere`, `torus`, `lathe`/`slathe` (bottles, cans: a profile turned
around the y axis), `extrude` (a 2D outline made 3D: guns, keys, panels), `tube`. Materials: `mat.plastic`,
`mat.gloss`, `mat.paint`, `mat.metal`, `mat.matte`, `mat.rubber`, `mat.glass`, `mat.emissive`,
`mat.map(tex(...))` for printed labels drawn on a canvas.

If Chromium has no GPU, `run.js` already starts it with SwiftShader (software WebGL).
