#!/usr/bin/env python3
"""Maakt explosie, rook, stof, mondingsvuur en de ruis voor het terrein.
Vereist: pip install pillow numpy"""
import math
from pathlib import Path

import numpy as np
from PIL import Image

OUTPUT = Path(__file__).resolve().parents[2] / "assets/sprites"
COLUMNS = 8


def fbm(size, low, falloff, seed):
    """Naadloos herhaalbare ruis met gemiddelde 0 en spreiding 1."""
    rng = np.random.default_rng(seed)
    f = np.fft.fftfreq(size) * size
    k = np.hypot(*np.meshgrid(f, f))
    gain = np.where(k < low, 0, 1 / np.maximum(k, 1) ** falloff)
    x = np.fft.ifft2(np.fft.fft2(rng.normal(size=(size, size))) * gain).real
    return ((x - x.mean()) / x.std()).astype(np.float32)


def encode(x):
    return (np.clip(x / 6 + 0.5, 0, 1) * 255).round().astype(np.uint8)


def terrain_noise():
    soft = [fbm(1024, 2, 1.6, 1), fbm(1024, 8, 1.2, 2), fbm(1024, 20, 0.9, 4)]
    Image.fromarray(np.dstack([encode(x) for x in soft])).save(OUTPUT / "noise_soft.png")
    Image.fromarray(np.dstack([encode(fbm(1024, 60, 0.6, 3))] * 3)).save(OUTPUT / "noise_fine.png")


HEAT = [(0.0, (104, 96, 90)), (0.16, (78, 66, 58)), (0.32, (128, 52, 24)), (0.6, (236, 124, 34)),
        (0.8, (255, 200, 92)), (1.0, (255, 248, 220))]


def ramp(value, stops):
    x = [s[0] for s in stops]
    return np.stack([np.interp(value, x, [s[1][c] for s in stops]) for c in range(3)], -1).astype(np.float32)


class Puffs:
    """Tekent belichte wolkjes van achter naar voren."""

    def __init__(self, size, seed):
        self.size = size
        self.y, self.x = (np.mgrid[0:size, 0:size] + 0.5 - size / 2).astype(np.float32)
        self.noise = fbm(256, 4, 1.7, seed)

    def draw(self, canvas, x, y, radius, color, alpha, glow, roll, heat=None):
        if alpha <= 0.01 or radius < 1:
            return
        dx, dy = (self.x - x) / radius, (self.y - y) / radius
        u, v = (dx * 34 + roll) % 256, (dy * 34 + roll * 1.7) % 256
        i, j = u.astype(int) % 256, v.astype(int) % 256
        fu, fv, i1, j1 = u - np.floor(u), v - np.floor(v), (i + 1) % 256, (j + 1) % 256
        n = (self.noise[j, i] * (1 - fu) + self.noise[j, i1] * fu) * (1 - fv)
        n += (self.noise[j1, i] * (1 - fu) + self.noise[j1, i1] * fu) * fv
        d = np.sqrt(dx * dx + dy * dy) + n * 0.15
        cover = np.clip((1 - d) * 2.0, 0, 1) ** 1.2 * alpha
        height = np.sqrt(np.clip(1 - d * d, 0, 1))
        light = np.clip(-0.62 * dx - 0.62 * dy + 0.5 * height + n * 0.1, -0.3, 1)
        shade = (0.62 + 0.55 * light) * (1 - glow) + glow
        if heat is not None:
            # Het hart van elke wolk is heter dan de rand.
            local = np.clip(heat * (0.55 + 0.6 * height + 0.22 * n), 0, 1)
            color = ramp(local, HEAT)
            glow = np.clip(local * 2.2 - 0.35, 0, 1)
            shade = (0.62 + 0.55 * light) * (1 - glow) + glow
        else:
            color = color[None, None, :]
        rgb = np.clip(color * shade[..., None], 0, 255)
        a = cover[..., None]
        old = canvas[..., 3:4]
        out = a + old * (1 - a)
        canvas[..., :3] = np.where(out > 0, (rgb * a + canvas[..., :3] * old * (1 - a)) / np.maximum(out, 1e-5), rgb)
        canvas[..., 3:4] = out


def save_sheet(name, frames):
    size = frames[0].shape[0]
    rows = math.ceil(len(frames) / COLUMNS)
    sheet = np.zeros((size * rows, size * COLUMNS, 4), np.uint8)
    for i, frame in enumerate(frames):
        out = frame.copy()
        out[..., 3] *= 255
        r, c = divmod(i, COLUMNS)
        sheet[r * size:(r + 1) * size, c * size:(c + 1) * size] = out.clip(0, 255)
    Image.fromarray(sheet).save(OUTPUT / f"{name}.png")


def explosion(size=224, frames=24):
    rng, puffs, result = np.random.default_rng(11), Puffs(size, 5), []
    parts = []
    for i in range(46):
        angle, speed = rng.uniform(0, 2 * math.pi), rng.uniform(0.15, 1) ** 0.7
        parts.append({
            "vx": math.cos(angle) * speed * 78, "vy": math.sin(angle) * speed * 44 - rng.uniform(6, 48),
            "r": rng.uniform(15, 30), "grow": rng.uniform(1.2, 2.1), "cool": rng.uniform(0.7, 1.9),
            "start": rng.uniform(0, 0.06), "depth": rng.random(), "roll": rng.uniform(0, 256)})
    parts.sort(key=lambda p: p["depth"])
    sparks = [(rng.uniform(0, 2 * math.pi), rng.uniform(70, 118)) for _ in range(26)]
    for f in range(frames):
        t = (f + 0.6) / frames
        canvas = np.zeros((size, size, 4), np.float32)
        for p in parts:
            age = t - p["start"]
            if age <= 0:
                continue
            travel = 1 - math.exp(-5.5 * age)
            heat = math.exp(-p["cool"] * age * 2.3)
            fade = min(1, (1 - t) * 1.5) * (0.35 + 0.65 * min(1, heat * 2.2))
            puffs.draw(canvas, p["vx"] * travel, 26 + p["vy"] * travel - 34 * age, p["r"] * (0.45 + p["grow"] * travel),
                       None, fade * 0.92, 0, p["roll"] + age * 26, heat)
        if t < 0.42:
            for angle, reach in sparks:
                d = reach * (1 - math.exp(-7 * t))
                x, y = math.cos(angle) * d, 20 + math.sin(angle) * d * 0.62 - 40 * t + 130 * t * t
                puffs.draw(canvas, x, y, 2.6 * (1 - t), ramp(0.95 - t, HEAT), 1 - t * 2.2, 1, 0)
        if f < 3:
            puffs.draw(canvas, 0, 18, 46 + 26 * f, np.array([255, 246, 214], np.float32), 0.9 - 0.36 * f, 1, 3)
        result.append(canvas)
    save_sheet("explosion", result)


def cloud(name, size, frames, color, count, spread, rise, strength, seed):
    rng, puffs, result = np.random.default_rng(seed), Puffs(size, seed), []
    parts = [(rng.normal(0, spread), rng.normal(0, spread * 0.6), rng.uniform(0.6, 1.1), rng.uniform(0, 256)) for _ in range(count)]
    for f in range(frames):
        t = (f + 0.5) / frames
        canvas = np.zeros((size, size, 4), np.float32)
        for x, y, scale, roll in parts:
            puffs.draw(canvas, x * (0.5 + 1.2 * t), size * 0.12 + y * (0.5 + t) - rise * t, size * (0.1 + 0.2 * t) * scale,
                       np.array(color, np.float32), strength * min(1, t * 7) * (1 - t) ** 1.3, 0, roll + t * 20)
        result.append(canvas)
    save_sheet(name, result)


def flash(size=64):
    y, x = (np.mgrid[0:size, 0:size] + 0.5 - size / 2) / (size / 2)
    r, angle = np.hypot(x, y), np.arctan2(y, x)
    r = r * 1.25
    star = np.clip(1 - r * (1.5 + 0.9 * np.cos(angle * 5 + 0.6)), 0, 1)
    glow = np.clip(1 - r, 0, 1) ** 2.4
    value = np.clip(star * 1.3 + glow, 0, 1)
    rgb = ramp(0.55 + 0.45 * value, HEAT)
    Image.fromarray(np.dstack([rgb, value * 255]).clip(0, 255).astype(np.uint8)).save(OUTPUT / "flash.png")


def craters(width=220, height=128, variants=4):
    """Kraters als belicht hoogteveld in celruimte, met een verschroeide rand."""
    y, x = np.mgrid[0:height, 0:width] + 0.5
    x, y = (x - 110) / 2, (y - 80) / 2
    cx, cy = (x / 64 + y / 32) / 2, (y / 32 - x / 64) / 2
    sheet = np.zeros((height, width * COLUMNS, 4), np.uint8)
    for i in range(variants):
        noise, fine = fbm(256, 3, 1.5, 20 + i), fbm(256, 14, 0.9, 30 + i)
        def at(field, scale):
            return field[(cy * scale).astype(int) % 256, (cx * scale).astype(int) % 256]
        n, f = at(noise, 150), at(fine, 150)
        r = np.hypot(cx, cy) / (0.27 * (1 + 0.09 * n))
        level = -np.clip(1 - r ** 2, 0, 1) * 0.1 + 0.04 * np.exp(-((r - 1.12) / 0.2) ** 2) + 0.004 * f
        dy, dx = np.gradient(level)
        light = np.clip(0.74 - dx * 30 - dy * 16, 0.25, 1.3)
        soil = np.array([112, 90, 62]) * (1 - np.clip(1.15 - r, 0, 1) * 0.5)[..., None]
        burnt = np.clip((r - 1.1) / 0.5, 0, 1)[..., None]
        color = (soil * (1 - burnt) + np.array([44, 38, 30]) * burnt) * light[..., None] * (1 + 0.07 * f[..., None])
        rays = np.cos(np.arctan2(cy, cx) * 9 + n * 2) * 0.12
        alpha = np.clip((1.75 + rays + 0.12 * n - r) / 0.75, 0, 1) ** 1.5
        sheet[:, i * width:(i + 1) * width] = np.dstack([color, alpha * 245]).clip(0, 255)
    Image.fromarray(sheet).save(OUTPUT / "crater.png")


def tile_mask():
    """Eén ruit van 128x64 met 2 pixels extra rand tegen naden."""
    y, x = np.mgrid[0:68, 0:132] + 0.5
    inside = abs(x - 66) / 64 + abs(y - 34) / 32 <= 1 + 4 / 64
    Image.fromarray(np.dstack([np.full((68, 132, 3), 255), inside * 255]).astype(np.uint8)).save(OUTPUT / "tile_mask.png")


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    terrain_noise()
    explosion()
    cloud("smoke", 96, 16, (92, 87, 83), 12, 11, 24, 0.75, 3)
    cloud("dust", 64, 12, (176, 154, 116), 11, 9, 9, 0.5, 8)
    flash()
    craters()
    tile_mask()
