"""Free placeholder city art: 16px ground tiles in the game palette, plus light textures.

Writes art/tiles/city.png (one row of tiles, index = CityLayout tile id) and
art/lights/{glow,cone}.png. Deterministic (fixed seed) so reruns are diff-free.
"""
from pathlib import Path

import numpy as np
from PIL import Image

T = 16
ROOT = Path(__file__).resolve().parent.parent
rng = np.random.default_rng(7)


def hexc(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


ASPHALT = [hexc("211d3a"), hexc("2e2a52")]
SIDEWALK = [hexc("5a5f8c"), hexc("40406e")]
LOT = [hexc("151326"), hexc("211d3a")]
PAINT_Y = hexc("ffc94a")
PAINT_W = hexc("b8bfd9")


def speckle(base, alt, p):
    a = np.empty((T, T, 4), np.uint8)
    a[:] = base
    a[rng.random((T, T)) < p] = alt
    return a


def asphalt():
    return speckle(ASPHALT[0], ASPHALT[1], 0.08)


def tiles():
    out = []
    out.append(asphalt())                       # 0 road
    t = asphalt(); t[0, 2:7] = PAINT_Y; t[0, 10:15] = PAINT_Y
    out.append(t)                               # 1 road, dashed centre line on top edge
    t = asphalt(); t[2:7, 0] = PAINT_Y; t[10:15, 0] = PAINT_Y
    out.append(t)                               # 2 road, dashed centre line on left edge
    t = speckle(SIDEWALK[0], SIDEWALK[1], 0.06); t[:, 15] = SIDEWALK[1]; t[15, :] = SIDEWALK[1]
    out.append(t)                               # 3 sidewalk slab
    out.append(speckle(LOT[0], LOT[1], 0.1))    # 4 lot ground
    t = asphalt(); t[:, 1:5] = PAINT_W; t[:, 9:13] = PAINT_W
    out.append(t)                               # 5 crosswalk, stripes run vertically
    t = asphalt(); t[1:5, :] = PAINT_W; t[9:13, :] = PAINT_W
    out.append(t)                               # 6 crosswalk, stripes run horizontally
    return out


def glow(size=128):
    y, x = np.mgrid[0:size, 0:size] + 0.5
    d = np.hypot(x - size / 2, y - size / 2) / (size / 2)
    a = np.clip(1 - d, 0, 1) ** 1.6
    img = np.zeros((size, size, 4), np.uint8)
    img[..., :3] = 255
    img[..., 3] = (a * 255).astype(np.uint8)
    return Image.fromarray(img, "RGBA")


def cone(w=192, h=128, spread=0.42):
    """Headlight cone pointing +x from the left-middle edge."""
    y, x = np.mgrid[0:h, 0:w] + 0.5
    dx, dy = x / w, (y - h / 2) / (h / 2)
    ang = np.abs(np.arctan2(dy * (h / 2), x))
    a = np.clip(1 - ang / spread, 0, 1) * np.clip(1 - dx, 0, 1) ** 1.2
    img = np.zeros((h, w, 4), np.uint8)
    img[..., :3] = 255
    img[..., 3] = (np.clip(a, 0, 1) * 255).astype(np.uint8)
    return Image.fromarray(img, "RGBA")


def main():
    ts = tiles()
    atlas = Image.new("RGBA", (T * len(ts), T))
    for i, t in enumerate(ts):
        atlas.paste(Image.fromarray(t, "RGBA"), (i * T, 0))
    atlas.save(ROOT / "art/tiles/city.png")
    glow().save(ROOT / "art/lights/glow.png")
    cone().save(ROOT / "art/lights/cone.png")


if __name__ == "__main__":
    main()
