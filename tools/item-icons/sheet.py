import sys, os, glob
from PIL import Image, ImageDraw
files = sorted(glob.glob('out/*.png'))
if len(sys.argv) > 1: files = [f for f in files if os.path.basename(f)[:-4] in sys.argv[1:]]
cols = 8; cell = 200
rows = (len(files) + cols - 1) // cols
sheet = Image.new('RGB', (cols * cell, rows * (cell + 20)), (38, 42, 52))
d = ImageDraw.Draw(sheet)
for i, f in enumerate(files):
    im = Image.open(f).convert('RGBA').resize((cell, cell), Image.LANCZOS)
    x, y = (i % cols) * cell, (i // cols) * (cell + 20)
    sheet.paste(im, (x, y), im)
    d.text((x + 6, y + cell + 3), os.path.basename(f)[:-4], fill=(220, 220, 230))
sheet.save('sheet.png')
print(len(files))
