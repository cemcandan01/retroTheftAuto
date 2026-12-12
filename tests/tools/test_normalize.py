import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
from normalize import add_outline, load_palette, normal_map, normalize  # noqa: E402


def _palette(tmp_path):
    p = tmp_path / "palette.hex"
    p.write_text("000000\nFFFFFF\nFF0000\n00FF00\n0000FF\nFF00FF\n00FFFF\n808080\n")
    return load_palette(p)


def _noise(size, seed=0, alpha=False):
    rng = np.random.default_rng(seed)
    arr = rng.integers(0, 256, (size[1], size[0], 4), dtype=np.uint8)
    if not alpha:
        arr[..., 3] = 255
    return Image.fromarray(arr, "RGBA")


def test_output_colors_subset_of_palette(tmp_path):
    pal = _palette(tmp_path)
    out = normalize(_noise((1024, 1024)), (32, 32), pal)
    a = np.asarray(out)
    opaque = a[a[..., 3] == 255][:, :3]
    assert len(opaque) > 0
    assert {tuple(int(v) for v in c) for c in opaque} <= set(pal)


def test_output_size(tmp_path):
    pal = _palette(tmp_path)
    out = normalize(_noise((100, 150)), (16, 24), pal)
    assert out.size == (16, 24)
    assert out.mode == "RGBA"


def test_alpha_binarized(tmp_path):
    pal = _palette(tmp_path)
    out = normalize(_noise((64, 64), alpha=True), (32, 32), pal)
    assert set(np.unique(np.asarray(out)[..., 3]).tolist()) <= {0, 255}


def test_outline_only_on_transparent_neighbors():
    arr = np.zeros((7, 7, 4), dtype=np.uint8)
    arr[2:5, 2:5] = (255, 0, 0, 255)
    out = np.asarray(add_outline(Image.fromarray(arr, "RGBA"), (0, 0, 0)))
    assert (out[2:5, 2:5] == (255, 0, 0, 255)).all()
    ring = np.zeros((7, 7), dtype=bool)
    ring[1:6, 1:6] = True
    ring[2:5, 2:5] = False
    assert ring.sum() == 16
    assert (out[ring] == (0, 0, 0, 255)).all()
    outside = np.ones((7, 7), dtype=bool)
    outside[1:6, 1:6] = False
    assert (out[outside][:, 3] == 0).all()


def test_empty_image(tmp_path):
    pal = _palette(tmp_path)
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    out = add_outline(normalize(img, (16, 16), pal), pal[0])
    assert (np.asarray(out)[..., 3] == 0).all()
    assert normal_map(out).size == (16, 16)


def test_idempotent(tmp_path):
    pal = _palette(tmp_path)
    once = normalize(_noise((256, 256), alpha=True), (32, 32), pal)
    twice = normalize(once, (32, 32), pal)
    assert np.array_equal(np.asarray(once), np.asarray(twice))


def test_normal_map_flat_is_up():
    img = Image.new("RGBA", (8, 8), (100, 150, 200, 255))
    n = np.asarray(normal_map(img)).astype(int)
    assert (np.abs(n[..., 0] - 128) <= 1).all()
    assert (np.abs(n[..., 1] - 128) <= 1).all()
    assert (n[..., 2] >= 254).all()
    assert (n[..., 3] == 255).all()


def test_character_kind_is_32_square():
    from normalize import SIZES
    assert SIZES["character"] == (32, 32)


def test_cli_idempotent(tmp_path):
    from normalize import main
    pal = tmp_path / "p.hex"
    pal.write_text("000000\nff0000\n00ff00\n0000ff\n")
    img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    img.paste((255, 0, 0, 255), (20, 20, 44, 44))
    src = tmp_path / "s.png"
    img.save(src)
    main([str(src), "--kind", "car", "--out", str(tmp_path / "a"), "--palette", str(pal)])
    main([str(tmp_path / "a" / "s.png"), "--kind", "car", "--out", str(tmp_path / "b"), "--palette", str(pal)])
    first = np.asarray(Image.open(tmp_path / "a" / "s.png"))
    second = np.asarray(Image.open(tmp_path / "b" / "s.png"))
    assert np.array_equal(first, second)
