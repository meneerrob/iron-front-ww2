#!/usr/bin/env python3
"""Maakt de tijdelijke terreinatlas. Vereist: pip install pillow numpy

Rijen volgen TerrainCatalog.Id, kolommen zijn varianten. Een tegel is 128x64,
maar wordt 2 pixels ruimer getekend, zodat er bij zoomen geen naden ontstaan.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

TILE_W, TILE_H, BLEED, VARIANTS = 128, 64, 2, 4
W, H = TILE_W + 2 * BLEED, TILE_H + 2 * BLEED
OUTPUT = Path(__file__).parent.parent / "assets/placeholder/terrain_atlas.png"

# Basiskleur, sterkte van grove vlekken, sterkte van fijne korrel.
TERRAINS = [
    ((92, 112, 58), 9, 8),  # gras
    ((132, 108, 74), 9, 8),  # aarde
    ((138, 132, 118), 5, 7),  # weg
    ((52, 88, 104), 6, 3),  # water
    ((96, 92, 88), 26, 12),  # klif
]


def noise(rng: np.random.Generator, blur: float) -> np.ndarray:
    raw = Image.fromarray(rng.integers(0, 256, (H, W), dtype=np.uint8))
    # Horizontaal twee keer zo breed vervagen: dat past bij het perspectief.
    small = raw.resize((W // 2, H)).filter(ImageFilter.GaussianBlur(blur))
    values = np.asarray(small.resize((W, H)), dtype=np.float32)
    return (values - values.mean()) / (values.std() + 1e-6)


def tile(rng: np.random.Generator, color: tuple, patches: int, grain: int) -> np.ndarray:
    shade = noise(rng, 5) * patches * 0.5 + noise(rng, 0.7) * grain * 0.5
    rgb = np.array(color, dtype=np.float32) + shade[..., None]
    y, x = np.mgrid[0:H, 0:W].astype(np.float32) + 0.5
    # 1.0 op de echte celrand.
    edge = np.abs(x - W / 2) / (TILE_W / 2) + np.abs(y - H / 2) / (TILE_H / 2)
    rgb[(edge > 0.95) & (edge <= 1.0)] *= 0.9  # subtiele rasterlijn
    alpha = np.where(edge <= 1.0 + 2 * BLEED / TILE_H, 255, 0)
    return np.dstack([rgb.clip(0, 255), alpha]).astype(np.uint8)


def main() -> None:
    rng = np.random.default_rng(1944)
    rows = [np.hstack([tile(rng, *terrain) for _ in range(VARIANTS)]) for terrain in TERRAINS]
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.vstack(rows)).save(OUTPUT)


if __name__ == "__main__":
    main()
