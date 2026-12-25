# Writes the rendered tiles into minimap texture dictionaries.
# template_dir holds YTDs with the right layout (one DXT5 texture each); only their structure is kept:
# every byte of pixel data is replaced and unused space is zeroed.
import sys, os, numpy as np, etcpak
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rsc import Ytd
tiles, template_dir, out = sys.argv[1:4]
os.makedirs(out, exist_ok=True)

def patch(name, images):
    y = Ytd(os.path.join(template_dir, name + '.ytd')); t = y.textures[0]
    assert y.fmt_name(t) == 'DXT5' and t['levels'] == len(images), (name, t)
    y.p[:] = bytes(len(y.p))                              # nothing of the template's pixels remains
    for lvl, im in enumerate(images):
        w, h = max(1, t['w'] >> lvl), max(1, t['h'] >> lvl)
        im = im.convert('RGBA').resize((w, h), Image.LANCZOS) if im.size != (w, h) else im.convert('RGBA')
        bw, bh = max(4, w), max(4, h)                     # BC blocks are 4x4
        if (bw, bh) != (w, h): im = im.resize((bw, bh), Image.LANCZOS)
        blob = etcpak.compress_bc3(im.tobytes(), bw, bh)
        y.set_level(t, lvl, blob[:y.level_size(t, lvl)])
    y.save(os.path.join(out, name + '.ytd'))

for r in range(3):
    for c in range(2):
        im = Image.open(f'{tiles}/tile_{r}_{c}.png')
        patch(f'minimap_{r}_{c}', [im]); patch(f'minimap_sea_{r}_{c}', [im])
        print('tile', r, c, flush=True)
lod = Image.open(f'{tiles}/lod_128.png')
patch('minimap_lod_128', [lod.resize((128 >> i, 128 >> i), Image.LANCZOS) for i in range(6)])
print('done')
