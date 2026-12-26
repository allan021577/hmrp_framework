# AI item icons

Photo-real inventory icons from an image generator (ChatGPT / DALL-E, Midjourney, Leonardo, Firefly ...).

1. **Generate.** `PROMPTS.md` has one ready prompt per item (`prompts.txt` has the same, tab separated: item, prompt).
   They share one style, so the icons match: studio product photo, three-quarter view from slightly above,
   on a plain light grey background. Generate square (1:1) and keep the background plain; it is removed for you.
2. **Name and drop.** Save each picture as `<item>.png` / `.jpg` / `.webp` in `input/`
   (`water.jpg`, `weapon_pistol.png` ...). `python3 process.py --check` lists what is still missing.
3. **Process.**
   ```
   pip install "rembg[cpu]" pillow
   python3 process.py              # all pictures in input/
   python3 process.py water cola   # only some
   ```
   It removes the background (BiRefNet model, downloaded once, about 220 MB), trims and centres the object and writes
   a 256 x 256 transparent PNG to `resources/[hmrp]/hmrp-inventory/html/images/<item>.png`. The cut-outs are kept
   in `cutout/` so you can check the edges. Pictures that are already transparent are used as they are.

Tips
- Cards with printed words (ID, licenses, bank card, keycard): if the text comes out wrong, regenerate,
  or keep the current icon for that item.
- Some generators refuse weapon images; keep the current icons for those, or try another generator.
- To change what an item shows, edit `subjects.json` and run `python3 make_prompts.py`.
- `MODEL=isnet-general-use python3 process.py <item>` tries another background-removal model if an edge looks wrong.
