# Shared "satellite style" land for the F5 map and the pause map / minimap textures.
# Built from game data only: an elevation surface interpolated from road node heights (plus gentle
# relief away from roads) for hill shading, ground cover chosen by district and road density, and a
# fixed fine texture. Toned down so roads and labels stay readable.
import json, os, numpy as np
from PIL import Image
from scipy import ndimage
from scipy.interpolate import griddata

GX0, GY1, GC = -4400.0, 8800.0, 20.0          # coarse grid: 20 m cells
GW, GH = int(9600 / GC), int(14000 / GC)
FC = 5.0                                       # fine texture grid: 5 m cells
FW, FH = int(9600 / FC), int(14000 / FC)

CLASSES = ['scrub', 'forest', 'drygrass', 'desert', 'farm', 'swamp', 'urban', 'rock', 'sand']
COLORS = {
    'scrub': (86, 88, 58), 'forest': (42, 66, 42), 'drygrass': (106, 98, 64), 'desert': (140, 120, 84),
    'farm': (78, 96, 50), 'swamp': (50, 68, 50), 'urban': (84, 86, 92), 'rock': (102, 98, 90), 'sand': (172, 156, 114),
}
ZONE_CLASS = {
    'forest': ['Paleto Forest', 'Chiliad Mountain State Wilderness', 'Raton Canyon', 'Cassidy Creek', 'Tongva Hills',
               'Tongva Valley', 'Banham Canyon', 'Baytree Canyon', 'Vinewood Hills', 'Richman Glen', 'Braddock Pass',
               'Mount Josiah', 'Paleto Bay', 'Paleto Cove', 'North Chumash', 'Land Act Reservoir', 'Galileo Park'],
    'drygrass': ['Great Chaparral', 'Palomino Highlands', 'Tataviam Mountains', 'San Chianski Mountain Range',
                 'Mount Gordo', 'Mount Chiliad', 'Fort Zancudo', 'El Burro Heights'],
    'desert': ['Grand Senora Desert', 'Sandy Shores', 'Harmony', 'Redwood Lights Track', 'Stab City',
               'Ron Alternates Wind Farm', 'Davis Quartz', 'Bolingbroke Penitentiary', 'Humane Labs and Research'],
    'farm': ['Grapeseed', 'Galilee'],
    'swamp': ['Lago Zancudo', 'Zancudo River'],
    'urban': ['Alta', 'Banning', 'Burton', 'Chamberlain Hills', 'Cypress Flats', 'Davis', 'Del Perro', 'Downtown',
              'Downtown Vinewood', 'East Vinewood', 'Elysian Island', 'Hawick', 'La Mesa', 'La Puerta', 'Legion Square',
              'Little Seoul', 'Mirror Park', 'Mission Row', 'Morningwood', 'Murrieta Heights', 'Pillbox Hill',
              'Port of South Los Santos', 'Rancho', 'Strawberry', 'Terminal', 'Textile City', 'Vespucci',
              'Vespucci Canals', 'Vinewood', 'West Vinewood', 'Los Santos International Airport', 'Maze Bank Arena',
              'Palmer-Taylor Power Station'],
}
TOWNS = ['Sandy Shores', 'Paleto Bay', 'Harmony', 'Grapeseed', 'Chumash', 'Richman', 'Rockford Hills', 'Pacific Bluffs']
BEACH_ZONES = ['Vespucci Beach', 'Del Perro Beach', 'Procopio Beach', 'Paleto Cove', 'Chumash', 'Pacific Bluffs', 'Banham Canyon', 'North Chumash']

def _world_to_grid(x, y, x0, y1, c): return ((x - x0) / c, (y1 - y) / c)

def build(roads, zones, landf, cache):
    if os.path.exists(cache): return dict(np.load(cache))
    rng = np.random.default_rng(3095)
    d = np.load(roads); N = d['nodes']; E = d['edges']
    N = N[(N[:, 3] == 0) & ~((N[:, 1] < -3800) & (N[:, 0] > 2500))]
    # land mask on this grid
    L = np.load(landf); lm = Image.fromarray((L['land'] * 255).astype(np.uint8)); CM = float(L['cm'])
    k = GC / CM
    land = np.asarray(lm.transform((GW, GH), Image.AFFINE, (k, 0, (GX0 - float(L['x0'])) / CM, 0, k, (float(L['y1']) - GY1) / CM), Image.BILINEAR)) > 127
    # elevation from road nodes
    gx, gy = np.meshgrid(np.arange(GW) + 0.5, np.arange(GH) + 0.5)
    px, py = _world_to_grid(N[:, 0], N[:, 1], GX0, GY1, GC)
    pts = np.unique(np.round(np.c_[px, py, N[:, 2]], 1), axis=0)
    z = griddata(pts[:, :2], pts[:, 2], (gx, gy), method='linear')
    zn = griddata(pts[:, :2], pts[:, 2], (gx, gy), method='nearest')
    z = np.where(np.isnan(z), zn, z)
    z = ndimage.gaussian_filter(z, 2)
    # distance from roads, and relief away from them (hills between roads)
    road = np.zeros((GH, GW), bool)
    ex, ey = _world_to_grid((E[:, 0] + E[:, 3]) / 2, (E[:, 1] + E[:, 4]) / 2, GX0, GY1, GC)
    ok = (ex >= 0) & (ey >= 0) & (ex < GW) & (ey < GH) & (E[:, 6] == 0)
    road[ey[ok].astype(int), ex[ok].astype(int)] = True
    dr = ndimage.distance_transform_edt(~road) * GC
    fr = sum(w * ndimage.gaussian_filter(rng.standard_normal((GH, GW)), s) for w, s in ((0.5, 3), (0.35, 8), (0.15, 20)))
    fr /= np.abs(fr).max()
    z = z + fr * 160 * np.clip((dr - 60) / 500, 0, 1) * np.clip(z / 60, 0.2, 1)
    z = ndimage.gaussian_filter(z, 1.0)
    # hill shading (sun from the north-west)
    zz = z * 1.6
    dzdx = np.gradient(zz, axis=1) / GC; dzdy = -np.gradient(zz, axis=0) / GC
    az, alt = np.radians(315), np.radians(40)
    lx, ly, lz = np.cos(alt) * np.sin(az), np.cos(alt) * np.cos(az), np.sin(alt)
    nrm = np.sqrt(dzdx ** 2 + dzdy ** 2 + 1)
    shade = (-dzdx * lx - dzdy * ly + lz) / nrm
    shade = 0.55 + 0.6 * (shade - lz) / (1 - lz + 1e-6) * 0.5 + 0.45 * 0.0
    shade = np.clip(0.62 + (shade - 0.55) * 1.1, 0.45, 1.25)
    # ground cover
    cls = np.zeros((GH, GW), np.int8)              # 0 = scrub
    zs = json.load(open(zones))
    boxes = []
    for zn_ in zs:
        name = zn_['DisplayName']
        c = next((CLASSES.index(k) for k, v in ZONE_CLASS.items() if name in v), None)
        if c is None: continue
        for b in zn_['Bounds']:
            area = (b['Maximum']['X'] - b['Minimum']['X']) * (b['Maximum']['Y'] - b['Minimum']['Y'])
            boxes.append((area, c, b))
    for area, c, b in sorted(boxes, key=lambda t: -t[0]):
        x0, y0 = _world_to_grid(b['Minimum']['X'], b['Maximum']['Y'], GX0, GY1, GC)
        x1, y1 = _world_to_grid(b['Maximum']['X'], b['Minimum']['Y'], GX0, GY1, GC)
        cls[max(0, int(y0)):max(0, int(y1)), max(0, int(x0)):max(0, int(x1))] = c
    weights = np.stack([ndimage.gaussian_filter((cls == i).astype(np.float32), 7) for i in range(len(CLASSES))])
    # towns outside the city: only their dense street areas (paved, non-freeway roads within ~200 m)
    pav = E[(E[:, 6] == 0) & (E[:, 9] == 0) & (E[:, 7] == 0)]
    proad = np.zeros((GH, GW), bool)
    qx, qy = _world_to_grid((pav[:, 0] + pav[:, 3]) / 2, (pav[:, 1] + pav[:, 4]) / 2, GX0, GY1, GC)
    ok = (qx >= 0) & (qy >= 0) & (qx < GW) & (qy < GH)
    proad[qy[ok].astype(int), qx[ok].astype(int)] = True
    dens = ndimage.gaussian_filter(proad.astype(np.float32), 10)
    town = np.zeros((GH, GW), bool)
    for zn_ in zs:
        if zn_['DisplayName'] in TOWNS:
            for b in zn_['Bounds']:
                x0, y0 = _world_to_grid(b['Minimum']['X'], b['Maximum']['Y'], GX0, GY1, GC)
                x1, y1 = _world_to_grid(b['Maximum']['X'], b['Minimum']['Y'], GX0, GY1, GC)
                town[max(0, int(y0)):max(0, int(y1)), max(0, int(x0)):max(0, int(x1))] = True
    urb = ndimage.gaussian_filter(np.clip((dens - 0.22) / 0.1, 0, 1) * town, 3)
    weights *= (1 - urb); weights[CLASSES.index('urban')] += urb
    # high ground: rock
    rock = np.clip((z - 430) / 200, 0, 0.8) * (1 - weights[CLASSES.index('urban')])
    weights *= (1 - rock); weights[CLASSES.index('rock')] += rock
    # beaches: low ground right at the water in beach districts and along open coast
    dw = ndimage.distance_transform_edt(land) * GC
    beach_zone = np.zeros((GH, GW), bool)
    for zn_ in zs:
        if zn_['DisplayName'] in BEACH_ZONES:
            for b in zn_['Bounds']:
                x0, y0 = _world_to_grid(b['Minimum']['X'], b['Maximum']['Y'], GX0, GY1, GC)
                x1, y1 = _world_to_grid(b['Maximum']['X'], b['Minimum']['Y'], GX0, GY1, GC)
                beach_zone[max(0, int(y0)):max(0, int(y1)), max(0, int(x0)):max(0, int(x1))] = True
    sand = np.clip(1 - dw / (90 * np.where(beach_zone, 1.6, 0.6)), 0, 1) * np.clip((25 - z) / 20, 0, 1)
    sand = ndimage.gaussian_filter(sand, 1)
    weights *= (1 - sand); weights[CLASSES.index('sand')] += sand
    weights /= weights.sum(0, keepdims=True) + 1e-6
    col = np.tensordot(weights.transpose(1, 2, 0), np.array([COLORS[c] for c in CLASSES], np.float32), axes=1)
    # fine texture (5 m): speckle, stronger in forest
    fine = ndimage.gaussian_filter(rng.standard_normal((FH, FW)), 0.8)
    fine /= np.abs(fine).max()
    forest = weights[CLASSES.index('forest')] + 0.5 * weights[CLASSES.index('swamp')] + 0.3 * weights[CLASSES.index('scrub')]
    out = {'col': col.astype(np.float32), 'shade': shade.astype(np.float32), 'forest': forest.astype(np.float32),
           'urban': weights[CLASSES.index('urban')].astype(np.float32), 'fine': fine.astype(np.float32), 'z': z.astype(np.float32)}
    np.savez_compressed(cache, **out)
    return out

def _resample(a, width, height, x0, y1, mpp, cell, gx0=GX0, gy1=GY1):
    k = mpp / cell
    im = Image.fromarray(a.astype(np.float32), mode='F')
    return np.asarray(im.transform((width, height), Image.AFFINE, (k, 0, (x0 - gx0) / cell, 0, k, (gy1 - y1) / cell), Image.BILINEAR))

def colorize(T, width, height, x0, y1, mpp, darken=0.86):
    """Land colours (float RGB) for an image whose top-left is world (x0, y1) at mpp metres per pixel."""
    col = np.stack([_resample(T['col'][..., i], width, height, x0, y1, mpp, GC) for i in range(3)], -1)
    shade = _resample(T['shade'], width, height, x0, y1, mpp, GC)
    forest = _resample(T['forest'], width, height, x0, y1, mpp, GC)
    urban = _resample(T['urban'], width, height, x0, y1, mpp, GC)
    fine = _resample(T['fine'], width, height, x0, y1, mpp, FC)
    tex = 1 + fine * (0.10 + 0.22 * forest + 0.06 * urban)
    return np.clip(col * shade[..., None] * tex[..., None] * darken, 0, 255)
