"""
Turn AI-generated (or any) item pictures into inventory icons.

  pip install "rembg[cpu]" pillow
  python3 process.py                 # every picture in input/
  python3 process.py water cola      # only these items
  python3 process.py --check         # list items that have no picture in input/ yet

Each picture in input/ must be named after the item (water.png, cola.jpg, weapon_pistol.webp ...).
The background is removed (skipped when the picture is already transparent), the object is
trimmed and centred on a transparent square, and a 256 x 256 PNG is written to
resources/[hmrp]/hmrp-inventory/html/images/<item>.png. A copy of each cut-out is kept in cutout/
so you can see what the background removal did.
"""
import sys, os, json, glob
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
INPUT = os.path.join(HERE, 'input')
CUTOUT = os.path.join(HERE, 'cutout')
DEST = os.environ.get('DEST') or os.path.normpath(os.path.join(HERE, '..', '..', '..', 'resources', '[hmrp]', 'hmrp-inventory', 'html', 'images'))
SIZE, MARGIN = 256, 0.06
EXTS = ('.png', '.jpg', '.jpeg', '.webp')

items = list(json.load(open(os.path.join(HERE, 'subjects.json'))))
args = [a for a in sys.argv[1:] if not a.startswith('--')]
os.makedirs(INPUT, exist_ok=True); os.makedirs(CUTOUT, exist_ok=True)

def find(name):
    for e in EXTS:
        for p in (os.path.join(INPUT, name + e), os.path.join(INPUT, name + e.upper())):
            if os.path.exists(p): return p
    return None

if '--check' in sys.argv:
    missing = [n for n in items if not find(n)]
    print(f'{len(items) - len(missing)}/{len(items)} pictures in input/')
    if missing: print('missing:', ', '.join(missing))
    sys.exit(0)

unknown = [os.path.basename(f) for f in glob.glob(os.path.join(INPUT, '*'))
           if os.path.splitext(os.path.basename(f))[0] not in items]
if unknown: print('not an item name, skipped:', ', '.join(unknown))

session = None
def cut(im):
    """Remove the background unless the picture already has real transparency."""
    global session
    if im.mode in ('RGBA', 'LA') and im.getchannel('A').getextrema()[0] < 200:
        return im.convert('RGBA')
    from rembg import remove, new_session
    if session is None: session = new_session(os.environ.get('MODEL', 'birefnet-general-lite'))
    out = remove(im.convert('RGB'), session=session, post_process_mask=True)
    # tidy the edge: drop faint haze, keep soft anti-aliasing
    a = out.getchannel('A').point(lambda v: 0 if v < 12 else v)
    out.putalpha(a.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.6)))
    return out

done = 0
for name in (args or items):
    src = find(name)
    if not src:
        if args: print('no picture for', name)
        continue
    im = cut(Image.open(src))
    box = im.getchannel('A').point(lambda v: 255 if v > 20 else 0).getbbox()
    if not box: print('nothing left after background removal:', name); continue
    im = im.crop(box)
    im.save(os.path.join(CUTOUT, name + '.png'))
    side = int(max(im.size) * (1 + MARGIN * 2))
    sq = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - im.width) // 2, (side - im.height) // 2))
    sq.resize((SIZE, SIZE), Image.LANCZOS).save(os.path.join(DEST, name + '.png'), optimize=True)
    done += 1
    print('ok', name)
print(done, 'icons written to', DEST)
