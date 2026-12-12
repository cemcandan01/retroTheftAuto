"""Turn raw AI images into game-ready, palette-locked sprites plus normal maps.

Usage: python tools/normalize.py <src> --kind {tile,car,character} [--out art/]
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image

SIZES = {"tile": (16, 16), "car": (32, 32), "character": (32, 32)}
ALPHA_THRESHOLD = 128
DEFAULT_PALETTE = Path(__file__).resolve().parents[1] / "art" / "palette.hex"


def load_palette(path: Path) -> list[tuple[int, int, int]]:
    colors = []
    for line in Path(path).read_text().splitlines():
        line = line.strip().lstrip("#")
        if not line or line.startswith(";"):
            continue
        colors.append(tuple(int(line[i:i + 2], 16) for i in (0, 2, 4)))
    if not colors:
        raise ValueError(f"empty palette: {path}")
    return colors


def normalize(img: Image.Image, size: tuple[int, int], palette: list) -> Image.Image:
    """Box-filter downscale, binarize alpha, map opaque pixels to nearest palette color."""
    img = img.convert("RGBA")
    if img.size != tuple(size):
        img = img.resize(size, Image.Resampling.BOX)
    a = np.asarray(img).astype(np.int32)
    pal = np.asarray(palette, dtype=np.int32)
    opaque = a[..., 3] >= ALPHA_THRESHOLD
    out = np.zeros(a.shape, dtype=np.uint8)
    if opaque.any():
        rgb = a[..., :3][opaque]
        dist = ((rgb[:, None, :] - pal[None, :, :]) ** 2).sum(axis=2)
        out[opaque, :3] = pal[dist.argmin(axis=1)]
        out[opaque, 3] = 255
    return Image.fromarray(out, "RGBA")


def add_outline(img: Image.Image, color: tuple[int, int, int]) -> Image.Image:
    """1px outline (8-neighborhood) on transparent pixels touching opaque ones."""
    a = np.asarray(img.convert("RGBA")).copy()
    opaque = a[..., 3] >= ALPHA_THRESHOLD
    padded = np.pad(opaque, 1)
    h, w = opaque.shape
    near = np.zeros_like(opaque)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            if dy or dx:
                near |= padded[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
    ring = near & ~opaque
    a[ring, :3] = color
    a[ring, 3] = 255
    return Image.fromarray(a, "RGBA")


def normal_map(img: Image.Image, strength: float = 2.0) -> Image.Image:
    """Sobel on luminance -> tangent-space normal map; alpha copied from source."""
    a = np.asarray(img.convert("RGBA")).astype(np.float64)
    lum = (0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2]) / 255.0
    p = np.pad(lum, 1, mode="edge")
    h, w = lum.shape

    def s(dy, dx):
        return p[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]

    gx = (s(-1, 1) + 2 * s(0, 1) + s(1, 1)) - (s(-1, -1) + 2 * s(0, -1) + s(1, -1))
    gy = (s(1, -1) + 2 * s(1, 0) + s(1, 1)) - (s(-1, -1) + 2 * s(-1, 0) + s(-1, 1))
    nx, ny, nz = -gx * strength, -gy * strength, np.ones_like(lum)
    length = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx, ny, nz], axis=-1) / length[..., None]
    out = np.empty(a.shape, dtype=np.uint8)
    out[..., :3] = np.clip(np.round((n + 1.0) * 127.5), 0, 255).astype(np.uint8)
    out[..., 3] = a[..., 3].astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("src", type=Path)
    ap.add_argument("--kind", required=True, choices=sorted(SIZES))
    ap.add_argument("--out", type=Path, default=Path("art"))
    ap.add_argument("--palette", type=Path, default=DEFAULT_PALETTE)
    args = ap.parse_args(argv)

    palette = load_palette(args.palette)
    darkest = min(palette, key=lambda c: 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2])
    src = Image.open(args.src).convert("RGBA")
    sprite = normalize(src, SIZES[args.kind], palette)
    # Already-normalized input carries its outline; outlining again would add a ring per run.
    if not np.array_equal(np.asarray(sprite), np.asarray(src)):
        sprite = add_outline(sprite, darkest)
    args.out.mkdir(parents=True, exist_ok=True)
    name = args.src.stem
    sprite.save(args.out / f"{name}.png")
    normal_map(sprite).save(args.out / f"{name}_n.png")
    print(args.out / f"{name}.png")


if __name__ == "__main__":
    main()
