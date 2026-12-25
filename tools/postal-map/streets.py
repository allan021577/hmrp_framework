# Places street name labels along straight stretches of named roads (world coords + angle),
# clear of postal labels and of each other. Sized for the 1.465 m/px map textures.
import json, sys, math, numpy as np
from collections import defaultdict
from PIL import Image, ImageDraw, ImageFont

roads, postalsf, out = sys.argv[1:4]
d = np.load(roads); E = d['edges']; NAMES = d['names']
E = E[(E[:, 6] == 0) & (E[:, 12] > 0)]
E = E[~((E[:, 1] < -3800) & (E[:, 0] > 2500))]
P = json.load(open(postalsf))['postals']
TX0, TY1, M = -4140.0, 8400.0, 9000.0 / 6144
FB = '/usr/share/fonts/opentype/inter/Inter-SemiBold.otf'
SIZES = {'fwy': 15, 'major': 13, 'minor': 12}
fonts = {k: ImageFont.truetype(FB, v) for k, v in SIZES.items()}

# occupancy grid at 2 px resolution (atlas pixels)
OS = 2
occ = np.zeros((9216 // OS + 1, 6144 // OS + 1), bool)
def apx(x, y): return ((x - TX0) / M, (TY1 - y) / M)
def rect_cells(cx, cy, w, h, ang, pad):
    c, s = math.cos(ang), math.sin(ang)
    pts = []
    for dx, dy in ((-w / 2 - pad, -h / 2 - pad), (w / 2 + pad, -h / 2 - pad), (w / 2 + pad, h / 2 + pad), (-w / 2 - pad, h / 2 + pad)):
        pts.append(((cx + dx * c - dy * s) / OS, (cy + dx * s + dy * c) / OS))
    im = Image.new('1', (int(max(p[0] for p in pts)) - int(min(p[0] for p in pts)) + 3, int(max(p[1] for p in pts)) - int(min(p[1] for p in pts)) + 3), 0)
    ox, oy = int(min(p[0] for p in pts)) - 1, int(min(p[1] for p in pts)) - 1
    ImageDraw.Draw(im).polygon([(p[0] - ox, p[1] - oy) for p in pts], fill=1)
    m = np.asarray(im)
    return ox, oy, m
def free(cx, cy, w, h, ang, pad=4):
    ox, oy, m = rect_cells(cx, cy, w, h, ang, pad)
    ys, xs = np.nonzero(m); ys = ys + oy; xs = xs + ox
    if (xs < 0).any() or (ys < 0).any() or (xs >= occ.shape[1]).any() or (ys >= occ.shape[0]).any(): return False
    return not occ[ys, xs].any()
def take(cx, cy, w, h, ang, pad=4):
    ox, oy, m = rect_cells(cx, cy, w, h, ang, pad)
    ys, xs = np.nonzero(m); ys = np.clip(ys + oy, 0, occ.shape[0] - 1); xs = np.clip(xs + ox, 0, occ.shape[1] - 1)
    occ[ys, xs] = True

# postal labels block their space (as drawn on the tiles: ~21 px text in a 27 px pill)
for p in P:
    x, y = apx(p['x'], p['y']); take(x, y, 14 + 12 * len(p['code']), 27, 0.0, 6)

# per street: points every 4 px along its segments; a label goes where those points form a straight line
from scipy.spatial import cKDTree
by = defaultdict(list)
for e in E: by[int(e[12])].append(e)

def kind(segs):
    fw = np.mean([s[7] for s in segs]); lanes = np.mean([s[11] for s in segs])
    return 'fwy' if fw > 0.5 else ('major' if lanes > 2 else 'minor')

order = sorted(by, key=lambda k: -sum(math.hypot(s[3] - s[0], s[4] - s[1]) for s in by[k]))
labels = []
for nid in order:
    name = str(NAMES[nid]); segs = by[nid]; kd = kind(segs); font = fonts[kd]
    if name.lower().startswith(('runway', 'taxiway')): continue        # internal airport names
    bb = font.getbbox(name); tw, th = bb[2] - bb[0] + 8, SIZES[kd] + 6
    spacing = 1400 if kd == 'fwy' else 800          # metres between repeats of the same name
    pts = []
    for e in segs:
        a, b = np.array(apx(e[0], e[1])), np.array(apx(e[3], e[4]))
        n = max(1, int(np.hypot(*(b - a)) // 4))
        for t in np.linspace(0, 1, n + 1): pts.append(a + (b - a) * t)
    pts = np.unique(np.round(np.array(pts), 1), axis=0)
    if len(pts) < 5: continue
    tree = cKDTree(pts)
    placed = []
    cand = pts[::5]
    # try candidates nearest the street's middle stretches first (stable, spread out)
    for c0 in cand:
        idx = tree.query_ball_point(c0, tw * 0.55)
        if len(idx) < tw / 6: continue
        q = pts[idx]; ctr = q.mean(0); u, sv, vt = np.linalg.svd(q - ctr, full_matrices=False)
        axis = vt[0]; nrm = vt[1]
        along = (q - ctr) @ axis; perp = np.abs((q - ctr) @ nrm)
        if along.max() - along.min() < tw * 0.9: continue          # street must run the label's length
        if np.percentile(perp, 90) > 7.5: continue                  # straight (a divided road is ~15 px wide)
        # gaps: the street must be continuous under the label
        srt = np.sort(along)
        if np.diff(srt).max() > 14: continue
        wx, wy = TX0 + ctr[0] * M, TY1 - ctr[1] * M
        if any(math.hypot(wx - px, wy - py) < spacing for px, py in placed): continue
        ang = math.atan2(axis[1], axis[0])
        if ang > math.pi / 2: ang -= math.pi
        if ang < -math.pi / 2: ang += math.pi
        if not free(ctr[0], ctr[1], tw, th, ang): continue
        take(ctr[0], ctr[1], tw, th, ang)
        placed.append((wx, wy))
        labels.append({'name': name, 'x': round(wx, 1), 'y': round(wy, 1), 'a': round(math.degrees(ang), 1), 'k': kd})
print('labels', len(labels), 'streets labelled', len({l['name'] for l in labels}), 'of', len(by))
json.dump(labels, open(out, 'w'), separators=(',', ':'))
