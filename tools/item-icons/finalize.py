"""Trim, square and scale the renders into the inventory: python3 finalize.py [rout] [names...]"""
import sys, os, glob
from PIL import Image
here = os.path.dirname(os.path.abspath(__file__))
src = sys.argv[1] if len(sys.argv) > 1 else 'rout'
only = set(sys.argv[2:])
dst = os.path.join(here, '..', '..', 'resources', '[hmrp]', 'hmrp-inventory', 'html', 'images')
if not os.path.isdir(dst): dst = os.environ['DST']
n = 0
for f in sorted(glob.glob(glob.escape(os.path.join(here, src)) + '/*.png')):
    name = os.path.basename(f)[:-4]
    if only and name not in only: continue
    im = Image.open(f).convert('RGBA')
    a = im.getchannel('A').point(lambda v: 255 if v > 8 else 0)   # ignore the faint shadow fringe when trimming
    im = im.crop(a.getbbox())
    side = int(max(im.size) * 1.06)
    sq = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    sq.resize((256, 256), Image.LANCZOS).save(os.path.join(dst, name + '.png'), optimize=True)
    n += 1
print(n, 'icons ->', os.path.normpath(dst))
