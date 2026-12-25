# Shared ocean style for the F5 map and the pause map / minimap textures.
# A bright coastal band about as wide as common postal map overlays (strong to ~500 m, fading by ~1.3 km),
# settling into dark blue (never black). A fixed noise field (world coordinates) keeps it from looking flat.
import numpy as np
from PIL import Image
from scipy import ndimage

NX0, NY1, NC = -4400.0, 8800.0, 20.0           # noise grid: 20 m cells
NW, NH = int(9600 / NC), int(14200 / NC)
_rng = np.random.default_rng(3095)
def _field(sigma):
    f = ndimage.gaussian_filter(_rng.standard_normal((NH, NW)), sigma)
    return f / (np.abs(f).max() + 1e-9)
NOISE_EDGE = _field(18)                         # ~360 m blobs: makes the band edge uneven
NOISE_TEX = 0.6 * _field(3) + 0.4 * _field(7)   # fine texture: gentle light and dark patches
NOISE_TEX /= np.abs(NOISE_TEX).max()

STOPS = [0, 80, 260, 560, 950, 1350, 2200]
COLS = np.array([
    (96, 182, 200),    # turquoise shallows
    (66, 150, 194),
    (44, 116, 178),
    (33, 86, 150),
    (25, 60, 112),
    (19, 42, 80),
    (15, 32, 62),      # open sea: dark blue
], float)
CONTOURS = [120, 320, 620, 1000]

def noise_for(width, height, x0, y1, mpp):
    """Both noise fields resampled onto an image grid whose top-left is world (x0, y1), mpp metres per pixel."""
    k = mpp / NC
    out = []
    for f in (NOISE_EDGE, NOISE_TEX):
        im = Image.fromarray(f.astype(np.float32), mode='F')
        out.append(np.asarray(im.transform((width, height), Image.AFFINE, (k, 0, (x0 - NX0) / NC, 0, k, (NY1 - y1) / NC), Image.BILINEAR)))
    return out

def colorize(dist, edge, tex, mpp):
    """dist: metres from the shore; returns float RGB."""
    d = np.maximum(0, dist + 170 * edge * np.clip(dist / 300, 0, 1))
    img = np.zeros(dist.shape + (3,), np.float32)
    for ch in range(3): img[..., ch] = np.interp(d, STOPS, COLS[:, ch])
    img *= (1 + 0.06 * tex)[..., None]
    lw = max(mpp * 0.7, 1.0)
    for lv in CONTOURS:
        band = np.abs(d - lv) < lw * (1 + lv / 1200)
        img[band] = img[band] * 0.8 + np.array((150, 200, 230)) * 0.2
    # foam line right at the shore
    foam = d < mpp * 2.2
    img[foam] = img[foam] * 0.55 + np.array((190, 228, 236)) * 0.45
    return np.clip(img, 0, 255)
