#!/usr/bin/env python3
"""Maakt assets/sprites/bridge_broken.png: de gewone brug met een gat in het midden,
gerafelde en geblakerde planken en pijlers die blijven staan.

Vereist: pip install numpy pillow
"""
import random
from pathlib import Path

import numpy as np
from PIL import Image

SPRITES = Path(__file__).resolve().parents[2] / "assets/sprites"
# Achterste hoek van de brug in de afbeelding (dubbele grootte) en de stap per cel langs x en y.
CORNER, ALONG, ACROSS = np.array((304.0, 40.0)), np.array((128.0, 64.0)), np.array((-128.0, 64.0))
PLANK = 0.13
START, END = 1.55, 4.45


def main():
    image = np.asarray(Image.open(SPRITES / "bridge.png").convert("RGBA")).astype(float)
    y, x = np.mgrid[0:image.shape[0], 0:image.shape[1]].astype(float)
    dx, dy = x - CORNER[0], y - CORNER[1]
    det = ALONG[0] * ACROSS[1] - ALONG[1] * ACROSS[0]
    u = (dx * ACROSS[1] - dy * ACROSS[0]) / det
    v = (ALONG[0] * dy - ALONG[1] * dx) / det
    rng = random.Random(3)
    # Rafels: elke strook in de breedte breekt op een andere plek.
    rows = np.clip(((v + 1.5) / PLANK).astype(int), 0, 59)
    left = np.array([START + rng.uniform(-0.38, 0.38) for _ in range(60)])[rows]
    right = np.array([END + rng.uniform(-0.38, 0.38) for _ in range(60)])[rows]
    # Een paar planken steken door.
    keep = (u < left) | (u > right)
    distance = np.minimum(np.abs(u - left), np.abs(u - right))
    # De pijlers staan los in het water.
    pillar = np.zeros(keep.shape, bool)
    for cx, top in ((320, 312), (575, 440)):
        pillar |= (np.abs(x - cx) < 46) & (y > top + np.abs(x - cx) * 0.25)
    burn = np.clip(1 - distance / 0.7, 0, 1) * 0.72
    burn[pillar & ~keep] = 0.35
    image[..., :3] *= (1 - burn)[..., None]
    image[..., 3] *= keep | pillar
    Image.fromarray(image.round().astype(np.uint8)).save(SPRITES / "bridge_broken.png")


if __name__ == "__main__":
    main()
