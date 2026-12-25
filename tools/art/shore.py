"""Wat er op het strand ligt: vloedlijn, duingras en wat de landing achterliet.

Alles is laag en puur versiering: troepen lopen eroverheen. De frames komen achter die
van ground.py in dezelfde sheet; zie src/terrain/ground_props.gd.
"""
import math
import random

from ground import blade
from studio import Kit, P, material


def mats():
    return {
        "marram": material("marram", (150, 154, 92), (124, 134, 76), scale=6, dirt=0, bump=0),
        "marram2": material("marram_dry", (196, 178, 118), (170, 150, 94), scale=6, dirt=0, bump=0),
        "sand": material("shore_sand", (212, 190, 144), (192, 168, 122), scale=5, contrast=0.6, dirt=0.3, bump=0.5, bump_scale=30),
        "weed": material("seaweed", (64, 58, 32), (44, 42, 26), scale=9, dirt=0, roughness=0.5, bump=0.3),
        "weed2": material("seaweed_green", (86, 92, 44), (62, 70, 34), scale=9, dirt=0, roughness=0.5, bump=0.3),
        "wood": material("driftwood", (168, 156, 136), (126, 112, 94), scale=11, contrast=0.8, dirt=0.4, bump=0.7, bump_scale=24),
        "crate": material("shore_crate", (150, 118, 74), (112, 84, 52), scale=9, contrast=0.8, dirt=0.6, bump=0.4, bump_scale=22),
        "shell": material("shell", (232, 222, 206), (204, 184, 164), scale=20, dirt=0.2, bump=0.2),
        "stone": material("shore_stone", (132, 126, 114), (96, 92, 84), scale=6, contrast=0.8, dirt=0.4, bump=0.7, bump_scale=16),
        "steel": material("shore_steel", (92, 88, 84), (122, 70, 40), scale=6, contrast=0.9, metallic=0.5, roughness=0.6, dirt=0.5),
        "olive": material("shore_olive", (92, 96, 54), (70, 74, 42), scale=5, dirt=0.6, chips=0.6),
        "rope": material("shore_rope", (190, 170, 126), scale=14, dirt=0.5),
        "burnt": material("shore_burnt", (62, 54, 46), (40, 36, 32), scale=8, dirt=0.4),
    }


def drift(k, mat, x, y, rx, ry, height):
    """Laag bergje opgewaaid zand."""
    k.ball((x, y, -height * 0.25), (rx, ry), mat, height * 1.25 / min(rx, ry), 4)


def marram(seed, count):
    k, m, rng = Kit("marram"), mats(), random.Random(seed)
    drift(k, m["sand"], 0, 0, 0.27, 0.22, 0.05)
    for _ in range(count):
        t, r = rng.uniform(0, 6.3), abs(rng.gauss(0, 0.13))
        blade(k, r * math.cos(t), r * math.sin(t) * 0.8, rng.uniform(0.12, 0.27), rng.uniform(0.04, 0.16), t + rng.gauss(0, 0.7), m["marram" if rng.random() < 0.6 else "marram2"], 0.0055)
    return k


def tide_line(seed):
    """Sliert zeewier met schelpen en kiezels, in een boog zoals de golf hem achterliet."""
    k, m, rng = Kit("tide"), mats(), random.Random(seed)
    for _ in range(170):
        s = rng.uniform(-0.42, 0.42)
        x, y = s + rng.gauss(0, 0.015), 0.10 * math.cos(s * 5) - 0.05 + rng.gauss(0, 0.028)
        turn, n = rng.uniform(0, 6.3), rng.uniform(0.02, 0.06)
        z = rng.uniform(0.004, 0.018)
        c, s_ = math.cos(turn), math.sin(turn)
        w = rng.uniform(0.004, 0.009)
        k.poly([(x - s_ * w, y + c * w, z), (x + s_ * w, y - c * w, z), (x + c * n, y + s_ * n, z * rng.uniform(0.3, 1.6))], [(0, 1, 2)], m["weed" if rng.random() < 0.7 else "weed2"])
    for _ in range(16):
        x, y = rng.uniform(-0.42, 0.42), rng.uniform(-0.12, 0.16)
        r = rng.uniform(0.008, 0.016)
        k.ball((x, y, 0.002), (r, r * 0.8), m["shell" if rng.random() < 0.6 else "stone"], 0.5, 2)
    return k


def driftwood(seed):
    k, m, rng = Kit("driftwood"), mats(), random.Random(seed)
    t = rng.uniform(-0.4, 0.4)
    a = (-0.32 * math.cos(t), -0.32 * math.sin(t), 0.015)
    b = (0.30 * math.cos(t), 0.30 * math.sin(t), 0.05)
    k.tube(a, b, 0.038, 0.020, m["wood"], 10, bevel=0.004)
    for f, side in ((0.55, 1), (0.75, -1), (0.4, -1)):
        s = tuple(p + (q - p) * f for p, q in zip(a, b))
        k.tube(s, (s[0] + 0.10 * math.cos(t + side * 0.9), s[1] + 0.10 * math.sin(t + side * 0.9), 0.07), 0.013, 0.005, m["wood"], 7)
    drift(k, m["sand"], a[0] * 0.8, a[1] * 0.8 - 0.05, 0.12, 0.07, 0.03)
    return k


def lost_gear(seed):
    """Kist, helm en jerrycan, half onder het zand."""
    k, m, rng = Kit("gear"), mats(), random.Random(seed)
    box = lambda x, y, z, s: k.box(x - s, x + s, y - s * 0.7, y + s * 0.7, z - s * 0.5, z + s * 0.45, m["crate"], bevel=0.006)
    if seed % 2:
        box(-0.10, 0.04, 0.03, 0.10)
        for d in (-0.06, 0.0, 0.06):
            k.box(-0.20, 0.0, 0.04 + d - 0.004, 0.04 + d + 0.004, 0.073, 0.080, m["wood"], bevel=0.002)
        k.box(0.10, 0.15, -0.10, 0.02, -0.02, 0.08, m["olive"], bevel=0.012)
    else:
        k.tube((-0.16, 0.02, 0.03), (0.02, 0.10, 0.04), 0.055, 0.055, m["steel"], 22, bevel=0.006)
        for i in range(4):
            r = 0.075 - i * 0.012
            ring = [(0.16 + r * math.cos(a), -0.05 + r * math.sin(a), 0.012 + i * 0.006) for a in (j * math.pi / 9 for j in range(19))]
            for p, q in zip(ring, ring[1:]):
                k.tube(p, q, 0.009, 0.009, m["rope"], 6)
    k.ball((0.02, -0.14, 0.004), (0.045, 0.040), m["olive"], 0.85, 3)
    drift(k, m["sand"], -0.12, -0.05, 0.15, 0.07, 0.035)
    drift(k, m["sand"], 0.12, 0.02, 0.10, 0.06, 0.03)
    return k


def wreckage(seed):
    """Verbogen platen en planken van een getroffen landingsboot."""
    k, m, rng = Kit("wreckage"), mats(), random.Random(seed)
    for _ in range(7):
        x, y, t, n, w = rng.gauss(0, 0.14), rng.gauss(0, 0.10), rng.uniform(0, 6.3), rng.uniform(0.08, 0.19), rng.uniform(0.018, 0.05)
        c, s = math.cos(t), math.sin(t)
        lift = rng.uniform(0.0, 0.07)
        mat = m[rng.choice(("steel", "olive", "wood", "burnt"))]
        low = [(x - c * n - s * w, y - s * n + c * w, 0.0), (x - c * n + s * w, y - s * n - c * w, 0.0), (x + c * n + s * w, y + s * n - c * w, lift), (x + c * n - s * w * 0.4, y + s * n + c * w * 0.4, lift)]
        k.loft([low, [(a, b, z + 0.010) for a, b, z in low]], mat, bevel=0.002)
    for _ in range(24):
        r = rng.uniform(0.005, 0.013)
        k.ball((rng.gauss(0, 0.2), rng.gauss(0, 0.15), 0.003), r, m[rng.choice(("burnt", "steel", "wood"))], 0.6, 1)
    drift(k, m["sand"], 0.05, -0.08, 0.17, 0.07, 0.03)
    return k


def pebbles(seed):
    k, m, rng = Kit("shore_pebbles"), mats(), random.Random(seed)
    for _ in range(38):
        r = rng.uniform(0.008, 0.026)
        k.ball((rng.gauss(0, 0.19), rng.gauss(0, 0.13), r * 0.1), (r, r * rng.uniform(0.7, 1)), m[rng.choice(("stone", "stone", "shell", "sand"))], 0.55, 2)
    return k


FRAMES = [
    lambda: marram(1, 80), lambda: marram(2, 110), lambda: marram(3, 60), lambda: marram(4, 95),
    lambda: tide_line(5), lambda: tide_line(6), lambda: tide_line(7), lambda: driftwood(8),
    lambda: driftwood(9), lambda: pebbles(10), lambda: pebbles(11), lambda: lost_gear(15),
    lambda: lost_gear(16), lambda: wreckage(17), lambda: wreckage(18), lambda: wreckage(19),
]
