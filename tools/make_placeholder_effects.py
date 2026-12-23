#!/usr/bin/env python3
"""Maakt tijdelijke effecten: explosie en rookwolk. Vereist: pip install pillow numpy"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

OUTPUT = Path(__file__).parent.parent / "assets/placeholder"


def noise(rng, size, blur) -> np.ndarray:
    raw = Image.fromarray(rng.integers(0, 256, (size, size), dtype=np.uint8))
    values = np.asarray(raw.filter(ImageFilter.GaussianBlur(blur)), dtype=np.float32)
    return (values - values.mean()) / values.std()


def ramp(value, stops) -> np.ndarray:
    positions = [stop[0] for stop in stops]
    return np.dstack([np.interp(value, positions, [stop[1][c] for stop in stops]) for c in range(3)])


FIRE = [(0.0, (40, 36, 34)), (0.3, (74, 62, 54)), (0.5, (190, 78, 28)),
        (0.72, (250, 168, 52)), (1.0, (255, 246, 206))]


def explosion(size=160, frames=16) -> Image.Image:
    rng = np.random.default_rng(6)
    shape = 0.65 * noise(rng, size, 9) + 0.35 * noise(rng, size, 4)
    y, x = np.mgrid[0:size, 0:size] - size / 2 + 0.5
    sheet = Image.new("RGBA", (size * frames, size))
    for i in range(frames):
        t = i / (frames - 1)
        rise = 26 * t
        distance = np.hypot(x, (y + rise) * 1.12)
        radius = size * (0.12 + 0.27 * (1 - (1 - t) ** 3))
        body = 1.0 - distance / radius + shape * (0.1 + 0.16 * t)
        heat = np.clip(body * 1.5 + 0.55 - 1.5 * t, 0, 1)
        alpha = np.clip(body * 5, 0, 1) * np.clip((1 - t) * 2.2, 0, 1)
        # Uitfaden bij de framerand, zodat de wolk nergens wordt afgesneden.
        margin = size / 2 - np.maximum(np.abs(x), np.abs(y))
        alpha *= np.clip(margin / 10, 0, 1)
        frame = np.dstack([ramp(heat, FIRE), alpha * 255]).clip(0, 255).astype(np.uint8)
        sheet.paste(Image.fromarray(frame), (i * size, 0))
    return sheet


def smoke(size=48, frames=8) -> Image.Image:
    shape = noise(np.random.default_rng(2), size, 4)
    y, x = np.mgrid[0:size, 0:size] - size / 2 + 0.5
    sheet = Image.new("RGBA", (size * frames, size))
    for i in range(frames):
        t = i / (frames - 1)
        body = 1.0 - np.hypot(x, y) / (size * (0.2 + 0.24 * t)) + shape * 0.14
        alpha = np.clip(body * 2.2, 0, 1) * (1 - t) * 0.95
        shade = 66 + 50 * t + shape * 8
        frame = np.dstack([shade, shade, shade - 4, alpha * 255]).clip(0, 255).astype(np.uint8)
        sheet.paste(Image.fromarray(frame), (i * size, 0))
    return sheet


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    explosion().save(OUTPUT / "explosion.png")
    smoke().save(OUTPUT / "smoke.png")


if __name__ == "__main__":
    main()
