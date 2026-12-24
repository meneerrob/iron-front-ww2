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


def blast(size=320, frames=32):
    """Grote ontploffing: vuurbal, zuil van rook en rondvliegend puin."""
    rng, puffs, result, parts = np.random.default_rng(21), Puffs(size, 9), [], []
    for i in range(66):
        angle, speed = rng.uniform(0, 2 * math.pi), rng.uniform(0.1, 1) ** 0.7
        up = rng.random() < 0.45
        parts.append({
            "vx": math.cos(angle) * speed * (44 if up else 104), "vy": -rng.uniform(40, 150) if up else math.sin(angle) * speed * 52 - rng.uniform(0, 26),
            "r": rng.uniform(17, 36), "grow": rng.uniform(1.1, 2.0), "cool": rng.uniform(0.9, 2.3) * (0.8 if up else 1.15),
            "start": rng.uniform(0, 0.09), "depth": rng.random(), "roll": rng.uniform(0, 256)})
    parts.sort(key=lambda p: p["depth"])
    bits = [(rng.uniform(-1, 1), rng.uniform(0.5, 1.5), rng.uniform(1.6, 4.2), rng.random() < 0.4) for _ in range(44)]
    for f in range(frames):
        t = (f + 0.5) / frames
        canvas = np.zeros((size, size, 4), np.float32)
        for p in parts:
            age = t - p["start"]
            if age <= 0:
                continue
            travel = 1 - math.exp(-4.6 * age)
            heat = math.exp(-p["cool"] * age * 2.5)
            fade = min(1, (1 - t) * 1.6) * (0.42 + 0.58 * min(1, heat * 2.2))
            puffs.draw(canvas, p["vx"] * travel, 78 + p["vy"] * travel - 42 * age, p["r"] * (0.4 + p["grow"] * travel),
                       None, fade * 0.94, 0, p["roll"] + age * 22, heat)
        for vx, vy, r, hot in bits:
            x, y = vx * 170 * t, 78 - vy * 330 * t + 420 * t * t
            if t < 0.75 and y < 96:
                color = ramp(0.9 - t, HEAT) if hot else np.array([46, 40, 34], np.float32)
                puffs.draw(canvas, x, y, r * (1 - 0.4 * t), color, min(1, (0.75 - t) * 5), 1 if hot else 0, 0)
        if f < 3:
            puffs.draw(canvas, 0, 64, 70 + 34 * f, np.array([255, 246, 214], np.float32), 0.92 - 0.34 * f, 1, 3)
        result.append(canvas)
    save_sheet("blast", result)


def earth_burst(size=176, frames=20):
    """Inslag in de grond: een fontein van aarde met weinig vuur."""
    rng, puffs, result = np.random.default_rng(5), Puffs(size, 12), []
    jets = [(rng.normal(0, 0.42), rng.uniform(0.5, 1.25), rng.uniform(3.5, 8.5), rng.uniform(0, 256), rng.uniform(0.7, 1.2)) for _ in range(74)]
    clods = [(rng.uniform(-1, 1), rng.uniform(0.6, 1.5), rng.uniform(1.2, 3.2)) for _ in range(34)]
    for f in range(frames):
        t = (f + 0.5) / frames
        canvas = np.zeros((size, size, 4), np.float32)
        for vx, vy, r, roll, tone in jets:
            x, y = vx * vy * 62 * (1 - math.exp(-5 * t)), 58 - vy * 98 * (1 - math.exp(-8 * t)) + 74 * t * t
            y = min(y, 62)
            puffs.draw(canvas, x, y, r * (0.7 + 2.1 * t), np.array([104, 84, 60], np.float32) * tone, min(1, (1 - t) * 1.5) * 0.85, 0, roll + t * 16)
        for vx, vy, r in clods:
            x, y = vx * 82 * t, 58 - vy * 235 * t + 260 * t * t
            if y < 62 and t < 0.85:
                puffs.draw(canvas, x, y, r, np.array([58, 46, 34], np.float32), 1, 0, 0)
        if f < 4:
            puffs.draw(canvas, 0, 50, 15 + 8 * f, None, 0.95 - 0.2 * f, 0, 3, 1 - 0.2 * f)
        result.append(canvas)
    save_sheet("earth_burst", result)


def fire(size=112, frames=24):
    """Vlammen die naadloos herhalen."""
    rng, puffs, result = np.random.default_rng(31), Puffs(size, 14), []
    tongues = [(rng.normal(0, 13), rng.uniform(0, 1), rng.uniform(9, 17), rng.uniform(0, 256), rng.uniform(46, 74), rng.integers(1, 3)) for _ in range(34)]
    for f in range(frames):
        canvas = np.zeros((size, size, 4), np.float32)
        for x, phase, r, roll, height, loops in sorted(tongues, key=lambda a: -((a[1] + f / frames * a[5]) % 1)):
            age = (phase + f / frames * loops) % 1
            sway = 5 * math.sin(2 * math.pi * (age + phase))
            puffs.draw(canvas, x * (1 - 0.6 * age) + sway * age, 38 - height * age, r * (1 - 0.62 * age),
                       None, min(1, age * 7) * (1 - age) ** 0.7 * 0.9, 0, roll + age * 20, 0.84 - 0.5 * age)
        result.append(canvas)
    save_sheet("fire", result)


def debris(size=20, variants=8):
    """Losse brokken die bij een instorting wegvliegen."""
    rng = np.random.default_rng(17)
    y, x = (np.mgrid[0:size, 0:size] + 0.5 - size / 2) / (size / 2)
    sheet = np.zeros((size, size * COLUMNS, 4), np.uint8)
    for i in range(variants):
        level = np.full((size, size), 9.0)
        for _ in range(6):
            a, d = rng.uniform(0, 2 * math.pi), rng.uniform(0.45, 0.85)
            level = np.minimum(level, d - (x * math.cos(a) + y * math.sin(a)))
        tone = np.array([[176, 160, 130], [120, 74, 58], [78, 72, 66], [92, 66, 44]][i % 4], float)
        light = np.clip(0.85 - 0.35 * x - 0.35 * y, 0.4, 1.25)
        sheet[:, i * size:(i + 1) * size] = np.dstack([tone[None, None] * light[..., None], np.clip(level * size * 0.5, 0, 1) * 255]).clip(0, 255)
    Image.fromarray(sheet).save(OUTPUT / "debris.png")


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


def apron(size=512):
    """Kale, vertrapte grond onder gebouwen die de speler neerzet; in celruimte."""
    y, x = (np.mgrid[0:size // 2, 0:size] + 0.5).astype(float)
    x, y = (x - size / 2) / (size / 2), (y - size / 4) / (size / 4)
    u, v = (x + y) / 2, (y - x) / 2
    noise, fine = fbm(512, 3, 1.4, 41)[: size // 2, :size], fbm(512, 30, 0.8, 42)[: size // 2, :size]
    edge = np.maximum(np.abs(u), np.abs(v)) * 2
    alpha = np.clip((0.86 + noise * 0.05 + fine * 0.03 - edge) / 0.16, 0, 1)
    rgb = np.array([112, 90, 62]) * (1 + 0.07 * noise + 0.06 * fine)[..., None]
    Image.fromarray(np.dstack([rgb, alpha * 225]).clip(0, 255).astype(np.uint8)).save(OUTPUT / "apron.png")


def tile_mask():
    """Eén ruit van 128x64 met 2 pixels extra rand tegen naden."""
    y, x = np.mgrid[0:68, 0:132] + 0.5
    inside = abs(x - 66) / 64 + abs(y - 34) / 32 <= 1 + 4 / 64
    Image.fromarray(np.dstack([np.full((68, 132, 3), 255), inside * 255]).astype(np.uint8)).save(OUTPUT / "tile_mask.png")


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    terrain_noise()
    explosion()
    blast()
    earth_burst()
    fire()
    debris()
    apron()
    cloud("smoke_dark", 128, 20, (52, 48, 46), 15, 13, 40, 0.8, 6)
    cloud("smoke", 96, 16, (92, 87, 83), 12, 11, 24, 0.75, 3)
    cloud("dust", 64, 12, (176, 154, 116), 11, 9, 9, 0.5, 8)
    flash()
    craters()
    tile_mask()
