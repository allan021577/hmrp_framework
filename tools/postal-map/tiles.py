# Renders the HMRP pause-map / radar tiles (2 x 3 grid of 3072 px, 1.465 m/px) with postal labels
import json, sys, math, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage

roads, landf, postalsf, streetsf, outdir = sys.argv[1:6]
TX0, TY1, M, T = -4140.0, 8400.0, 9000.0 / 6144, 3072      # the game's map texture grid
S = 2                                                       # supersampling
E = np.load(roads)['edges']; E = E[E[:, 6] == 0]
E = E[np.hypot(E[:, 3] - E[:, 0], E[:, 4] - E[:, 1]) < 400]
E = E[~((E[:, 1] < -3800) & (E[:, 0] > 2500))]                # North Yankton (prologue level at the edge of the world)
L = np.load(landf); land, CM, LX0, LY1 = L['land'], float(L['cm']), float(L['x0']), float(L['y1'])
P = json.load(open(postalsf))
FB = '/usr/share/fonts/opentype/inter/Inter-Bold.otf'
FX = '/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf'
fpost = ImageFont.truetype(FX, 21 * S)
fzone = ImageFont.truetype(FB, 30 * S)
STREETS = json.load(open(streetsf))
FS = '/usr/share/fonts/opentype/inter/Inter-SemiBold.otf'
fstreet = {'fwy': ImageFont.truetype(FS, 15 * S), 'major': ImageFont.truetype(FS, 13 * S), 'minor': ImageFont.truetype(FS, 12 * S)}

WATER = (14, 20, 30); LAND = (29, 37, 50); SHORE = (44, 57, 75); GRID = (22, 30, 43)

# land at atlas resolution: map the coarse mask (20 m cells) onto the texture grid, smooth, threshold
AW, AH = 2 * T, 3 * T
li = Image.fromarray((land * 255).astype(np.uint8))
# atlas px -> coarse px: cx = (TX0 + ax*M - LX0)/CM ; cy = (LY1 - (TY1 - ay*M))/CM
lg = li.transform((AW, AH), Image.AFFINE, (M / CM, 0, (TX0 - LX0) / CM, 0, M / CM, (LY1 - TY1) / CM), Image.BILINEAR)
lg = lg.filter(ImageFilter.GaussianBlur(12))

# ocean depth: distance from the shore (metres), on a quarter-resolution grid
Q = 4
wq = np.asarray(lg.resize((AW // Q, AH // Q), Image.BILINEAR)) <= 127
dq = ndimage.distance_transform_edt(wq) * Q * M
dq = ndimage.gaussian_filter(dq, 2)
DIMG = Image.fromarray(dq.astype(np.float32), mode='F')
DEPTH_STOPS = [0, 120, 450, 1100, 2400]
DEPTH_COLS = np.array([(40, 74, 108), (31, 60, 90), (22, 44, 70), (15, 31, 52), (11, 22, 38)], float)
CONTOURS = [60, 160, 320, 560, 900, 1400]

def render_tile(r, c):
    wx0, wy1 = TX0 + c * T * M, TY1 - r * T * M
    sz = T * S
    def px(x, y): return ((x - wx0) / M * S, (wy1 - y) / M * S)
    g = lg.crop((c * T, r * T, (c + 1) * T, (r + 1) * T)).resize((sz, sz), Image.BILINEAR)
    ga = np.asarray(g) > 127
    shore = ndimage.binary_dilation(ga, iterations=9 * S) & ~ga
    dist = np.asarray(DIMG.crop((c * T / Q, r * T / Q, (c + 1) * T / Q, (r + 1) * T / Q)).resize((sz, sz), Image.BILINEAR))
    img = np.zeros((sz, sz, 3), np.float32)
    for ch in range(3): img[..., ch] = np.interp(dist, DEPTH_STOPS, DEPTH_COLS[:, ch])
    # contour lines (lighter, thin)
    lw = M / S * 1.3
    for lv in CONTOURS:
        band = np.abs(dist - lv) < lw * (1 + lv / 900)
        img[band] = img[band] * 0.72 + np.array((70, 110, 150)) * 0.28
    img = img.astype(np.uint8)
    img[shore] = SHORE; img[ga] = LAND
    im = Image.fromarray(img); d = ImageDraw.Draw(im)
    # 500 m grid on land
    grid = Image.new('L', (sz, sz), 0); gd = ImageDraw.Draw(grid)
    for gx in range(-4500, 5000, 500):
        x, _ = px(gx, 0); gd.line([(x, 0), (x, sz)], fill=255, width=S)
    for gy in range(-5500, 9000, 500):
        _, y = px(0, gy); gd.line([(0, y), (sz, y)], fill=255, width=S)
    gm = np.asarray(grid) > 0; a = np.asarray(im).copy(); a[gm & ga] = (34, 43, 57); im = Image.fromarray(a); d = ImageDraw.Draw(im)
    # roads
    def inside(e):
        return (wx0 - 50 <= max(e[0], e[3])) and (min(e[0], e[3]) <= wx0 + T * M + 50) and \
               (wy1 - T * M - 50 <= max(e[1], e[4])) and (min(e[1], e[4]) <= wy1 + 50)
    sel = [e for e in E if inside(e)]
    layers = [
        (lambda e: e[9] == 1, (82, 92, 76), 3 * S),
        (lambda e: e[9] == 0 and e[7] == 0 and e[11] <= 2, (88, 105, 130), 5 * S),
        (lambda e: e[9] == 0 and e[7] == 0 and e[11] > 2, (128, 146, 172), 7 * S),
        (lambda e: e[7] == 1, (40, 30, 10), 11 * S),
        (lambda e: e[7] == 1, (205, 164, 78), 7 * S),
    ]
    for cond, color, wdt in layers:
        for e in sel:
            if cond(e):
                a, b = px(e[0], e[1]), px(e[3], e[4])
                d.line([a, b], fill=color, width=wdt)
                if wdt >= 5 * S:   # round joints
                    rr = wdt / 2 - 1
                    d.ellipse([b[0] - rr, b[1] - rr, b[0] + rr, b[1] + rr], fill=color)
    # street names
    for st in STREETS:
        x, y = px(st['x'], st['y'])
        if not (-400 < x < sz + 400 and -400 < y < sz + 400): continue
        f = fstreet[st['k']]
        bb = d.textbbox((0, 0), st['name'], font=f)
        w, h = bb[2] - bb[0] + 12 * S, bb[3] - bb[1] + 12 * S
        lab = Image.new('RGBA', (int(w), int(h)), (0, 0, 0, 0)); ld = ImageDraw.Draw(lab)
        col = (250, 226, 170) if st['k'] == 'fwy' else (222, 229, 240)
        ld.text((w / 2, h / 2), st['name'], font=f, anchor='mm', fill=col, stroke_width=3 * S, stroke_fill=(15, 21, 32))
        lab = lab.rotate(-st['a'], resample=Image.BICUBIC, expand=True)
        im.paste(lab, (int(x - lab.width / 2), int(y - lab.height / 2)), lab)
    d = ImageDraw.Draw(im)
    # district names
    taken = []
    for z in sorted(P['zones'], key=lambda z: -z['size']):
        if 'ocean' in z['name'].lower() or z['size'] < 700: continue
        x, y = px(z['x'], z['y']); t = z['name'].upper()
        if not (-800 < x < sz + 800 and -100 < y < sz + 100): continue
        bb = d.textbbox((0, 0), t, font=fzone); tw = bb[2] - bb[0]
        if any(abs(tx - x) < (tw + w2) / 2 + 20 and abs(ty - y) < 60 * S for tx, ty, w2 in taken): continue
        taken.append((x, y, tw))
        d.text((x, y), t, font=fzone, fill=(200, 208, 222), anchor='mm', stroke_width=3 * S, stroke_fill=(14, 20, 30))
    # postals
    for p in P['postals']:
        x, y = px(p['x'], p['y'])
        if not (-120 < x < sz + 120 and -60 < y < sz + 60): continue
        bb = d.textbbox((0, 0), p['code'], font=fpost); tw, th = bb[2] - bb[0], 27 * S
        w = tw + 14 * S
        d.rounded_rectangle([x - w / 2, y - th / 2 + 3 * S, x + w / 2, y + th / 2 + 3 * S], 7 * S, fill=(0, 0, 0))
        d.rounded_rectangle([x - w / 2, y - th / 2, x + w / 2, y + th / 2], 7 * S, fill=(245, 192, 74), outline=(20, 17, 10), width=S)
        d.text((x, y + S), p['code'], font=fpost, fill=(20, 17, 10), anchor='mm')
    return im.resize((T, T), Image.LANCZOS)

full = Image.new('RGB', (AW, AH))
for r in range(3):
    for c in range(2):
        t = render_tile(r, c); t.save(f'{outdir}/tile_{r}_{c}.png'); full.paste(t, (c * T, r * T))
        print('tile', r, c, flush=True)
full.resize((AW // 6, AH // 6), Image.LANCZOS).save(f'{outdir}/atlas_small.png')
full.resize((128, 128), Image.LANCZOS).save(f'{outdir}/lod_128.png')
