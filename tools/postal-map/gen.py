# Builds the HMRP postal map: base image (land + roads), postal codes, zone labels.
import json, sys, math, numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

roads, zones_src, outdir = sys.argv[1], sys.argv[2], sys.argv[3]
d = np.load(roads); E = d['edges']; N = d['nodes']

# world bounds and image scale
X0, X1, Y0, Y1 = -4200.0, 4800.0, -4300.0, 8600.0
MPP = 3.0                                    # metres per pixel in the final image
W, H = int((X1 - X0) / MPP), int((Y1 - Y0) / MPP)
def px(x, y, s=1.0): return ((x - X0) / MPP * s, (Y1 - y) / MPP * s)

land_e = E[E[:, 6] == 0]
seg_len = np.hypot(land_e[:, 3] - land_e[:, 0], land_e[:, 4] - land_e[:, 1])
land_e = land_e[seg_len < 400]                # drop odd long links

# ---------------------------------------------------------------- land mask (coarse)
CM = 20.0
cw, ch = int((X1 - X0) / CM), int((Y1 - Y0) / CM)
m = Image.new('L', (cw, ch), 0); dr = ImageDraw.Draw(m)
for e in land_e:
    dr.line([((e[0]-X0)/CM, (Y1-e[1])/CM), ((e[3]-X0)/CM, (Y1-e[4])/CM)], fill=255, width=1)
road = np.array(m) > 0
yy, xx = np.mgrid[-18:19, -18:19]; disk = (xx**2 + yy**2) <= 13**2     # 260 m
land = ndimage.binary_dilation(road, structure=disk)
# fill enclosed holes smaller than ~3 km2 (inland gaps), keep big lakes (Alamo Sea)
holes = ndimage.binary_fill_holes(land) & ~land
lab, n = ndimage.label(holes)
sizes = ndimage.sum(holes, lab, range(1, n + 1))
for i, s in enumerate(sizes, 1):
    if s * CM * CM < 3.0e6: land[lab == i] = True
# carve water from boat lanes
wat = np.zeros_like(road)
for nd in N[N[:, 3] == 1]:
    cx, cy = int((nd[0]-X0)/CM), int((Y1-nd[1])/CM)
    if 0 <= cx < cw and 0 <= cy < ch: wat[cy, cx] = True
wat = ndimage.binary_dilation(wat, structure=((xx**2 + yy**2) <= 5**2)[13:24, 13:24]) & ~ndimage.binary_dilation(road, iterations=3)
land &= ~wat
land = ndimage.binary_erosion(ndimage.binary_dilation(land, iterations=2), iterations=6)
land = ndimage.binary_dilation(land, iterations=4)
# drop specks (offshore lanes): keep pieces over 2 km2
lab, n = ndimage.label(land)
sizes = ndimage.sum(land, lab, range(1, n + 1))
for i, s_ in enumerate(sizes, 1):
    if s_ * CM * CM < 2.0e6: land[lab == i] = False
np.savez_compressed(f'{outdir}/land.npz', land=land, cm=CM, x0=X0, y1=Y1)
landimg = Image.fromarray((land * 255).astype(np.uint8)).resize((W, H), Image.BILINEAR).filter(ImageFilter.GaussianBlur(6))
landmask = (np.array(landimg) > 127)

# ---------------------------------------------------------------- base image
WATER = (14, 20, 30); LAND = (27, 34, 46); SHORE = (40, 52, 68)
# ocean: lighter near the shore, deeper further out, with depth contour lines (as on the pause map tiles)
dist = ndimage.gaussian_filter(ndimage.distance_transform_edt(~landmask) * MPP, 1.5)
img = np.zeros((H, W, 3), np.float32)
stops = [0, 120, 450, 1100, 2400]
cols = np.array([(40, 74, 108), (31, 60, 90), (22, 44, 70), (15, 31, 52), (11, 22, 38)], float)
for ch in range(3): img[..., ch] = np.interp(dist, stops, cols[:, ch])
for lv in [60, 160, 320, 560, 900, 1400]:
    band = np.abs(dist - lv) < MPP * 0.7 * (1 + lv / 900)
    img[band] = img[band] * 0.72 + np.array((70, 110, 150)) * 0.28
img = img.astype(np.uint8)
shore = ndimage.binary_dilation(landmask, iterations=5) & ~landmask
img[shore] = SHORE; img[landmask] = LAND
base = Image.fromarray(img)
# subtle grid every 500 m
g = ImageDraw.Draw(base)
for gx in range(int(X0 // 500 * 500), int(X1), 500):
    x, _ = px(gx, 0); g.line([(x, 0), (x, H)], fill=(20, 28, 40) if True else 0, width=1)
for gy in range(int(Y0 // 500 * 500), int(Y1), 500):
    _, y = px(0, gy); g.line([(0, y), (W, y)], fill=(20, 28, 40), width=1)
base.paste(Image.fromarray(img), mask=Image.fromarray((~landmask * 255).astype(np.uint8)))

S = 2                                         # supersample roads
rl = Image.new('RGBA', (W * S, H * S), (0, 0, 0, 0)); rd = ImageDraw.Draw(rl)
def draw(sel, color, width):
    for e in sel:
        rd.line([px(e[0], e[1], S), px(e[3], e[4], S)], fill=color, width=width)
trail = land_e[(land_e[:, 9] == 1)]
minor = land_e[(land_e[:, 9] == 0) & (land_e[:, 7] == 0) & (land_e[:, 11] <= 2)]
major = land_e[(land_e[:, 9] == 0) & (land_e[:, 7] == 0) & (land_e[:, 11] > 2)]
fwy = land_e[land_e[:, 7] == 1]
draw(trail, (78, 88, 74, 255), 2)
draw(minor, (84, 100, 124, 255), 3)
draw(major, (122, 140, 166, 255), 5)
draw(fwy, (40, 30, 10, 255), 8); draw(fwy, (201, 160, 74, 255), 5)
rl = rl.resize((W, H), Image.LANCZOS)
base.paste(rl, (0, 0), rl)
base.save(f'{outdir}/map.png', optimize=True)
base.convert('RGB').save(f'{outdir}/map.jpg', quality=88, optimize=True)
print('image', W, H)

# ---------------------------------------------------------------- postals
rng = np.random.default_rng(3095)
cand = []                                     # points every 25 m along land roads
for e in land_e:
    if e[9] == 1: continue                    # no postals on dirt trails
    L = math.hypot(e[3]-e[0], e[4]-e[1]); k = max(1, int(L // 25))
    for t in np.linspace(0, 1, k + 1)[:-1]:
        cand.append((e[0] + (e[3]-e[0])*t, e[1] + (e[4]-e[1])*t, e[7]))
C = np.array(cand)
C = C[(C[:, 0] > X0 + 50) & (C[:, 0] < X1 - 50) & (C[:, 1] > Y0 + 50) & (C[:, 1] < Y1 - 50)]
# local road density -> spacing
gs = 100.0
gx = ((C[:, 0] - X0) // gs).astype(int); gy = ((C[:, 1] - Y0) // gs).astype(int)
dens = np.zeros((int((X1-X0)//gs)+1, int((Y1-Y0)//gs)+1)); np.add.at(dens, (gx, gy), 1)
dens = ndimage.uniform_filter(dens, size=7)
local = dens[gx, gy]
r = np.clip(520 - 38 * np.sqrt(local) * 3.2, 170, 520)
order = np.lexsort((rng.random(len(C)), C[:, 2]))      # streets before freeways
acc = []; grid = {}
cell = 170.0
for i in order:
    x, y, ri = C[i, 0], C[i, 1], r[i]
    cx, cy = int(x // cell), int(y // cell); rr = int(math.ceil(520 / cell))
    ok = True
    for ax in range(cx - rr, cx + rr + 1):
        for ay in range(cy - rr, cy + rr + 1):
            for (px2, py2, pr) in grid.get((ax, ay), ()):
                if (px2-x)**2 + (py2-y)**2 < min(ri, pr)**2:
                    ok = False; break
            if not ok: break
        if not ok: break
    if ok:
        acc.append((x, y)); grid.setdefault((cx, cy), []).append((x, y, ri))
A = np.array(acc)
# number: 300 m bands south -> north, west -> east inside a band
band = ((A[:, 1] - Y0) // 300).astype(int)
idx = np.lexsort((A[:, 0], band))
A = A[idx]
start = 100
postals = [{'code': f'{start + i:03d}' if start + len(A) <= 1000 else f'{start + i:04d}', 'x': round(float(p[0]), 1), 'y': round(float(p[1]), 1)} for i, p in enumerate(A)]
print('postals', len(postals), postals[0], postals[-1])

# ---------------------------------------------------------------- zone labels
zs = json.load(open(zones_src)); zl = []
for z in zs:
    best = max(z['Bounds'], key=lambda b: (b['Maximum']['X']-b['Minimum']['X'])*(b['Maximum']['Y']-b['Minimum']['Y']))
    w = best['Maximum']['X']-best['Minimum']['X']; h = best['Maximum']['Y']-best['Minimum']['Y']
    cx = (best['Maximum']['X']+best['Minimum']['X'])/2; cy = (best['Maximum']['Y']+best['Minimum']['Y'])/2
    if not (X0 < cx < X1 and Y0 < cy < Y1) or not z['DisplayName'] or z['DisplayName'] == 'NULL': continue
    zl.append({'name': z['DisplayName'], 'x': round(cx), 'y': round(cy), 'size': round(math.sqrt(w*h))})
print('zones', len(zl))
json.dump({'bounds': [X0, X1, Y0, Y1], 'mpp': MPP, 'width': W, 'height': H, 'postals': postals, 'zones': zl},
          open(f'{outdir}/postals.json', 'w'), separators=(',', ':'))
