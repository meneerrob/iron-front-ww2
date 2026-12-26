#!/usr/bin/env python3
"""Maakt explosie, rook, stof, mondingsvuur en de ruis voor het terrein.

Vereist: pip install pillow numpy scipy. Met namen erachter worden alleen die gemaakt."""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from fluid import Gas, picture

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


def compose(size, ground, picture, fade=1.0, low=0):
    """Zet een beeld van de gassimulatie midden in een vierkant; ground is de rij van de
    grond en low het aantal rijen onder de grond in de simulatie."""
    canvas = np.zeros((size, size, 4), np.float32)
    h, w = picture.shape[:2]
    top, left = int(ground + low - h), (size - w) // 2
    y0, x0, y1, x1 = max(top, 0), max(left, 0), min(top + h, size), min(left + w, size)
    canvas[y0:y1, x0:x1] = picture[y0 - top:y1 - top, x0 - left:x1 - left]
    # Zachte rand, zodat niets op de kaderrand wordt afgesneden.
    ramp_in = np.clip((np.arange(size) + 0.5) / (size * 0.06), 0, 1)
    edge = np.minimum(ramp_in, ramp_in[::-1])
    canvas[..., 3] *= fade * edge[None, :] * np.minimum(ramp_in, 1)[:, None]
    return canvas


def over(canvas, layer):
    a, old = layer[..., 3:4], canvas[..., 3:4]
    out = a + old * (1 - a)
    canvas[..., :3] = (layer[..., :3] * a + canvas[..., :3] * old * (1 - a)) / np.maximum(out, 1e-5)
    canvas[..., 3:4] = out


def glow(canvas, x, y, radius, strength):
    """Witgele lichtbol van de eerste klap."""
    size = canvas.shape[0]
    gy, gx = np.mgrid[0:size, 0:size] + 0.5
    d = np.hypot(gx - x, gy - y) / radius
    value = np.clip(1 - d, 0, 1) ** 1.6 * strength
    over(canvas, np.dstack([ramp(0.62 + 0.4 * value, HEAT), value]).astype(np.float32))


def scraps(canvas, pieces):
    """Brokken en vonken: (x, y, vx, vy, grootte, kleur, dekking, is_vonk)."""
    size, big = canvas.shape[0], 4
    image = Image.new("RGBA", (size * big, size * big))
    pen = ImageDraw.Draw(image)
    for i, (x, y, vx, vy, r, color, alpha, is_spark) in enumerate(pieces):
        fill = (*(int(c) for c in color), int(255 * np.clip(alpha, 0, 1)))
        if is_spark:
            pen.line([(x * big, y * big), ((x - vx) * big, (y - vy) * big)], fill=fill, width=max(1, int(r * big)))
            continue
        rng = np.random.default_rng(i)
        turn = rng.uniform(0, 6.3) + x * 0.05
        corners = [(x + math.cos(turn + k * 1.05) * r * q, y + math.sin(turn + k * 1.05) * r * q) for k, q in enumerate(rng.uniform(0.6, 1.15, 6))]
        pen.polygon([(cx * big, cy * big) for cx, cy in corners], fill=fill)
    over(canvas, np.asarray(image.resize((size, size), Image.BOX)).astype(np.float32) * np.array([1, 1, 1, 1 / 255], np.float32))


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


def roughen(gas, strength):
    """Uitzetten strijkt alles glad; deze ruis houdt kolken en donkere aders in het gas."""
    gas.heat *= np.clip(1 + strength * 1.3 * gas.noise(1.15, 0.05), 0.2, 2)
    gas.smoke *= np.clip(1 + strength * gas.noise(1.0, 0.06), 0.3, 1.6)
    inside = np.clip(gas.smoke, 0, 1)
    gas.speed += np.stack([gas.noise(1.2, 0.04) for _ in range(3)]) * inside * strength * 9


def spikes(canvas, x, y, reach, strength, rng):
    """Witheet hart met scherpe, ongelijke stralen: de flits van de inslag zelf."""
    size = canvas.shape[0]
    gy, gx = np.mgrid[0:size, 0:size] + 0.5
    r, angle = np.hypot(gx - x, (gy - y) * 1.15) / reach, np.arctan2(gy - y, gx - x)
    edge = np.full_like(r, 0.24)
    for i in range(15):
        middle, width, length = rng.uniform(-math.pi, math.pi), rng.uniform(0.035, 0.11), rng.uniform(0.3, 0.76)
        length *= 1.0 if math.sin(middle) < 0.25 else 0.45
        edge = np.maximum(edge, 0.24 + length * np.exp(-np.abs(np.angle(np.exp(1j * (angle - middle))) / width)))
    value = np.clip(1 - r / edge, 0, 1) ** 0.7
    halo = np.clip(1 - r, 0, 1) ** 2.4 * 0.5
    cover = np.clip(value * 1.5 + halo, 0, 1) * strength
    over(canvas, np.dstack([ramp(0.62 + 0.45 * value + 0.1 * halo, HEAT), cover]).astype(np.float32))


def burst(name, size, frames, grid, scale, ground, power, jets, foot, lift, cooling, fading, sparks, clods, seed, steps=1, tone=(74, 66, 58), linger=1.7, rise=1.0):
    """Ontploffing: stralen gloeiend gas schieten naar buiten, het vuur dooft snel en
    er blijft een donkere rookzuil over die opstijgt."""
    gas, rng, result = Gas(grid, seed), np.random.default_rng(seed), []
    cx, cy = grid[0] / 2, grid[1] / 2
    rays = []
    for _ in range(jets):
        angle, lean = rng.uniform(0, 2 * math.pi), rng.uniform(0.05, 1.0) ** 0.6
        speed = power * rng.uniform(0.45, 1.0) * (1.12 - 0.3 * lean)
        rays.append((math.cos(angle) * lean * speed, math.sin(angle) * lean * speed * 0.6, speed * math.sqrt(max(0.06, 1 - lean * lean)), rng.uniform(1.7, 3.6) * foot / 9))
    start = ndimage.gaussian_filter(gas.ball((cx, cy, foot * 0.8), (foot, foot * 0.9, foot * 0.85), 0.5), 0.8)
    hot = [(rng.uniform(-math.pi, 0.4), rng.uniform(0.45, 1.0), rng.uniform(0.7, 1.5)) for _ in range(sparks)]
    loose = [(rng.uniform(-1, 1), rng.uniform(0.5, 1.4), rng.uniform(1.0, 3.0), rng.uniform(0.7, 1.2)) for _ in range(clods)]
    n = 0
    for f in range(frames):
        for part in range(steps):
            at = (f + part / steps) / 6
            if at < 1:
                mottle = np.clip(1 + 0.45 * gas.noise(1.1, 0.05), 0.2, 1.7)
                for vx, vy, vz, r in rays:
                    for back in (0.0, 0.06, 0.12):
                        q = max(0.0, 1 - (1 - max(0.0, at - back)) ** 2.2)
                        center = (cx + vx * q, cy + vy * q, foot * 0.6 + vz * q - power * 0.16 * q * q)
                        d2 = sum((gas.grid[i] - center[i]) ** 2 for i in range(3))
                        blob = np.exp(-d2 / (r * (1 + 1.1 * at)) ** 2)
                        gas.smoke = np.maximum(gas.smoke, blob * (0.55 + 0.45 * at))
                        gas.heat = np.maximum(gas.heat, blob * max(0.0, 1.5 - 1.15 * at) * mottle)
                gas.smoke = np.maximum(gas.smoke, start * (0.7 + 0.2 * at))
                gas.heat = np.maximum(gas.heat, start * max(0.0, 1.5 - 1.0 * at) * mottle)
                gas.speed[2] += start * power * 0.10 * rise
            if n < 22 * steps:
                roughen(gas, 0.30 / steps)
            gas.step(0.16 / steps, lift, cooling, fading, 5.0, 0.16)
            # Rook die blijft stijgen, ook als het vuur gedoofd is.
            gas.speed[2] += np.clip(gas.smoke, 0, 1) * 0.16 * lift / 12 / steps
            n += 1
        t = (f + 0.5) / frames
        view = picture(gas, tone, 0.30, glow=1.4, scale=scale, heat_gain=0.95)
        canvas = compose(size, ground, view, min(1, (1 - t) * linger) ** 1.1, 3 * scale)
        pieces = []
        for angle, reach, r in hot:
            d = size * 0.50 * reach * (1 - math.exp(-6 * t))
            x, y = size / 2 + math.cos(angle) * d, ground - 8 + math.sin(angle) * d * 0.85 + size * 0.9 * t * t
            back = size * 0.10 * reach * math.exp(-6 * t)
            if y < ground + 8:
                pieces.append((x, y, math.cos(angle) * back, math.sin(angle) * back * 0.85 + size * 0.03 * t, r, ramp(np.array(1.0 - t * 0.9), HEAT), (0.6 - t) * 4, True))
        for side, up, r, shade in loose:
            x, y = size / 2 + side * size * 0.50 * t * 1.3, ground - up * size * 1.25 * t + size * 1.7 * t * t
            if y < ground + 10:
                pieces.append((x, y, 0, 0, r, np.array([58, 48, 36]) * shade, (0.8 - t) * 6, False))
        scraps(canvas, pieces)
        if f < 3:
            spikes(canvas, size / 2, ground - size * 0.05, size * (0.40, 0.50, 0.42)[f], (1.0, 0.85, 0.35)[f], np.random.default_rng(seed + 50))
        result.append(canvas)
    save_sheet(name, result)


def explosion():
    """Treffer van een granaat: korte, felle uitschieters en daarna donkere rook."""
    burst("explosion", 224, 24, (112, 64, 108), 1.9, 176, 46, 24, 8, 24, 0.85, 0.20, 34, 16, 3)


def blast():
    """Grote ontploffing met een hoge rookzuil en rondvliegend puin."""
    burst("blast", 320, 40, (136, 72, 146), 2.15, 278, 58, 30, 12, 42, 0.55, 0.08, 40, 40, 8, tone=(70, 63, 57), linger=2.6, rise=2.2)


def dust_ring(size=256):
    """Ring van opgejaagd stof over de grond; het spel laat haar uitdijen."""
    y, x = (np.mgrid[0:size // 2, 0:size] + 0.5).astype(float)
    x, y = (x - size / 2) / (size / 2), (y - size / 4) / (size / 4)
    noise, fine = fbm(256, 3, 1.3, 61), fbm(256, 12, 0.9, 62)
    r, angle = np.hypot(x, y), (np.arctan2(y, x) / (2 * math.pi) * 256).astype(int) % 256
    lane = (r * 50).astype(int) % 256
    wave = noise[lane, angle]
    value = np.exp(-((r - 0.74 - 0.045 * wave) / (0.10 + 0.03 * fine[0, angle])) ** 2) * np.clip(0.62 + 0.3 * fine[lane, angle], 0, 1)
    value *= np.clip((1 - r) / 0.1, 0, 1)
    Image.fromarray(np.dstack([np.broadcast_to([206, 184, 146], (*r.shape, 3)), value * 215]).clip(0, 255).astype(np.uint8)).save(OUTPUT / "dust_ring.png")


def scorch(width=256, height=128, variants=4):
    """Verschroeide grond na een ontploffing: roet met uitwaaierende vegen."""
    y, x = np.mgrid[0:height, 0:width] + 0.5
    x, y = (x - width / 2) / (width / 2), (y - height / 2) / (height / 2)
    r, angle = np.hypot(x, y), np.arctan2(y, x)
    sheet = np.zeros((height, width * COLUMNS, 4), np.uint8)
    for i in range(variants):
        rng = np.random.default_rng(70 + i)
        noise, fine = fbm(256, 3, 1.3, 71 + i)[:height, :width], fbm(256, 18, 0.8, 81 + i)[:height, :width]
        reach = np.full_like(r, 0.42)
        for _ in range(26):
            middle, spread, length = rng.uniform(-math.pi, math.pi), rng.uniform(0.03, 0.13), rng.uniform(0.1, 0.5)
            reach = np.maximum(reach, 0.42 + length * np.exp(-(np.angle(np.exp(1j * (angle - middle))) / spread) ** 2))
        value = np.clip(1 - r / reach + 0.10 * noise, 0, 1) ** 0.75 * np.clip(0.85 + 0.22 * fine, 0, 1)
        ash = np.clip(fine - 0.9, 0, 1)[..., None] * 40
        color = np.array([30, 25, 20]) + ash
        sheet[:, i * width:(i + 1) * width] = np.dstack([np.broadcast_to(color, (height, width, 3)), np.clip(value * 1.25, 0, 0.86) * 255]).clip(0, 255)
    Image.fromarray(sheet).save(OUTPUT / "scorch.png")


def earth_burst(size=176, frames=20, ground=148):
    """Inslag in de grond: stralen aarde die een spoor van stof achterlaten."""
    gas, rng, result = Gas((100, 56, 92), 5), np.random.default_rng(5), []
    grid_scale, dt = 1.76, 0.05
    jets = []
    for i in range(30):
        angle, lean = rng.uniform(0, 2 * math.pi), rng.uniform(0.02, 0.62) ** 0.8
        power = rng.uniform(80, 160) * (1 - 0.35 * lean)
        jets.append((math.cos(angle) * lean * power, math.sin(angle) * lean * power * 0.5, power * (1 - 0.45 * lean), rng.uniform(1.8, 3.6)))
    clods = [(rng.uniform(-1, 1), rng.uniform(0.5, 1.4), rng.uniform(0.9, 2.4), rng.uniform(0.7, 1.3)) for _ in range(46)]
    foot = ndimage.gaussian_filter(gas.ball((50, 28, 5), (15, 13, 6), 0.4), 0.8)
    for f in range(frames):
        if f < 7:
            for part in range(4):
                at = (f + part / 4) * dt * 1.9
                for vx, vy, vz, r in jets:
                    center = (50 + vx * at, 28 + vy * at, 5 + vz * at - 70 * at * at)
                    d2 = sum((gas.grid[i] - center[i]) ** 2 for i in range(3))
                    gas.smoke = np.maximum(gas.smoke, np.exp(-d2 / (r * (1 + 2.2 * at)) ** 2) * (1.25 - 1.2 * at))
            gas.smoke = np.maximum(gas.smoke, foot * (1 - f / 9))
        if f == 0:
            gas.heat = foot * 0.9
        roughen(gas, 0.16)
        gas.step(0.16, 2, 1.8, 0.35, 3.0, 0.3, weight=1.6)
        t = (f + 0.5) / frames
        view = picture(gas, (142, 114, 80), 0.36, glow=1.0, scale=grid_scale)
        canvas = compose(size, ground, view, min(1, (1 - t) * 1.7), 5)
        pieces = []
        for side, up, r, tone in clods:
            cx, cy = size / 2 + side * 78 * t, ground - up * 225 * t + 250 * t * t
            if cy < ground + 6:
                pieces.append((cx, cy, 0, 0, r, np.array([70, 55, 39]) * tone, (0.9 - t) * 6, False))
        scraps(canvas, pieces)
        if f < 2:
            glow(canvas, size / 2, ground - 12, 34, 0.8 - 0.4 * f)
        result.append(canvas)
    save_sheet("earth_burst", result)


def fire(size=112, frames=24, blend=10):
    """Vlammen die naadloos herhalen: het eind vloeit over in het begin."""
    gas, views = Gas((64, 44, 74), 31), []
    spots = [(23, 20, 5), (32, 24, 8), (41, 21, 5), (28, 15, 5), (36, 28, 6)]
    for f in range(30 + frames + blend):
        source = np.zeros(gas.shape, np.float32)
        noise = gas.noise(1.0, 0.06)
        for i, (x, y, r) in enumerate(spots):
            pulse = 1 + 0.22 * math.sin(f * 0.8 + i * 2.1)
            source = np.maximum(source, gas.ball((x, y, 6), (r * pulse, r * pulse, 5), 0.35, noise))
        gas.heat = np.maximum(gas.heat, source * 1.15)
        gas.smoke = np.maximum(gas.smoke, source * 0.5)
        gas.step(0.16, 36, 0.80, 0.5, 4.0, 0.25, swell=source * 0.8)
        if f >= 30:
            views.append(compose(size, 98, picture(gas, (70, 60, 54), 0.05, glow=0.7, scale=1.7), 1, 7))
    result = []
    for f in range(frames):
        frame = views[f].copy()
        if f < blend:
            w = (f + 0.5) / blend
            late = views[f + frames]
            a = frame[..., 3:] * w + late[..., 3:] * (1 - w)
            frame[..., :3] = (frame[..., :3] * frame[..., 3:] * w + late[..., :3] * late[..., 3:] * (1 - w)) / np.maximum(a, 1e-4)
            frame[..., 3:] = a
        result.append(frame)
    save_sheet("fire", result)


def cloud(name, size, frames, color, strength, seed):
    """Eén opbollende rookwolk die oplost."""
    gas, result = Gas((72, 48, 72), seed), []
    ball = ndimage.gaussian_filter(gas.ball((36, 24, 26), (12, 12, 11), 0.4), 0.8)
    gas.smoke, gas.heat = ball, ball * 0.5
    gas.speed += np.stack([gas.noise(1.4) for _ in range(3)]) * ball * 5
    for f in range(frames):
        t = (f + 0.5) / frames
        push = np.clip(gas.smoke, 0, 1) * np.clip(1 + 0.9 * gas.noise(1.2, 0.03), 0, 3) * 5.0 * math.exp(-f * 4.4 / frames)
        roughen(gas, 0.22 * (1 - t))
        gas.step(2.6 / frames, 7, 0.3, 0.2, 2.6, 0.2, swell=push)
        gas_view = picture(gas, color, 0.24, glow=0, scale=size / 72)
        result.append(compose(size, size, gas_view, strength * min(1, t * 7) * (1 - t) ** 1.2))
    save_sheet(name, result)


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
    """Mondingsvuur: een heet hart met grillige, ongelijke tongen."""
    y, x = (np.mgrid[0:size, 0:size] + 0.5 - size / 2) / (size / 2)
    r, angle, rng = np.hypot(x, y), np.arctan2(y, x), np.random.default_rng(12)
    reach = np.full_like(r, 0.30)
    for i in range(9):
        middle, width, length = i * 0.70 + rng.uniform(-0.2, 0.2), rng.uniform(0.13, 0.26), rng.uniform(0.35, 0.68)
        away = np.angle(np.exp(1j * (angle - middle)))
        reach = np.maximum(reach, 0.30 + length * np.exp(-(away / width) ** 2))
    value = np.clip(np.clip(1 - r / reach, 0, 1) ** 0.8 * 1.25 + np.clip(1 - r, 0, 1) ** 2.6 * 0.55, 0, 1)
    rgb = ramp(0.50 + 0.5 * value, HEAT)
    Image.fromarray(np.dstack([rgb, value * 255]).clip(0, 255).astype(np.uint8)).save(OUTPUT / "flash.png")


def craters(name="crater", earth=(112, 90, 62), burnt_earth=(44, 38, 30), pit=0.68, reach=1.72, width=220, height=128, variants=4):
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
        r = np.hypot(cx, cy) / (0.25 * (1 + 0.055 * n))
        angle = np.arctan2(cy, cx)
        clumps = np.clip(f - 0.9, 0, 1.5) * np.exp(-((r - 1.2) / 0.35) ** 2)
        level = -np.clip(1 - r ** 2, 0, 1) ** 0.8 * 0.12 + 0.045 * np.exp(-((r - 1.1) / 0.17) ** 2) + 0.004 * f + 0.010 * clumps
        dy, dx = np.gradient(level)
        light = np.clip(0.74 - dx * 30 - dy * 16, 0.25, 1.3)
        soil = np.array(earth) * (1 - np.clip(1.1 - r, 0, 1) * pit)[..., None]
        burnt = np.clip((r - 1.1) / 0.5, 0, 1)[..., None]
        color = (soil * (1 - burnt) + np.array(burnt_earth) * burnt) * light[..., None] * (1 + 0.07 * f[..., None])
        rays = 0.13 * np.cos(angle * 7 + i * 2) + 0.11 * np.cos(angle * 13 + i) + 0.08 * np.cos(angle * 23 + i * 5)
        alpha = np.clip((reach + rays + 0.05 * n + 0.04 * f - r) / 0.72, 0, 1) ** 1.3
        sheet[:, i * width:(i + 1) * width] = np.dstack([color, alpha * 245]).clip(0, 255)
    Image.fromarray(sheet).save(OUTPUT / f"{name}.png")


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


JOBS = {
    "noise": terrain_noise, "explosion": explosion, "blast": blast, "earth_burst": earth_burst, "fire": fire,
    "dust_ring": dust_ring, "scorch": scorch, "debris": debris, "apron": apron, "flash": flash, "craters": craters,
    "sand_crater": lambda: craters("sand_crater", (196, 172, 126), (150, 128, 92), 0.62, 1.9), "tile_mask": tile_mask,
    "smoke_dark": lambda: cloud("smoke_dark", 128, 20, (66, 61, 58), 0.9, 6),
    "smoke": lambda: cloud("smoke", 96, 16, (124, 118, 112), 0.8, 3),
    "dust": lambda: cloud("dust", 64, 12, (196, 172, 132), 0.6, 8),
}


if __name__ == "__main__":
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for job in sys.argv[1:] or JOBS:
        JOBS[job]()
