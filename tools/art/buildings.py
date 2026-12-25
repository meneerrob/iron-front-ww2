"""Militaire gebouwen. Maten in cellen, oorsprong op de achterste hoek."""
import math
import random

from scenery import leaf_mats, tiled_roof, window
from studio import Kit, material


# Duitse gebouwen hebben dezelfde vorm, maar grijze verf en een grijze vlag.
side = "us"
GERMAN = {
    "wall": ((142, 142, 136), (112, 114, 112)), "olive": ((92, 100, 110), (64, 72, 82)),
    "olive2": ((72, 78, 88), (54, 60, 68)), "iron": ((104, 112, 122), (82, 84, 86)),
    "roof": ((72, 76, 82), (54, 58, 64)), "drum": ((74, 82, 92), (56, 62, 70)),
    "canvas": ((108, 112, 106), (80, 86, 84)), "yellow": ((150, 156, 160), (116, 120, 124)),
}


def mats():
    result = us_mats()
    if side == "de":
        for name, (light, dark) in GERMAN.items():
            result[name] = material(f"de_{name}", light, dark, scale=2.6, contrast=0.8, wear=0.3, dirt=0.8, chips=0.6, chip_size=0.008, streaks=0.5, streak_scale=11, dust=0.3)
    return result


def us_mats():
    return {
        "pad": material("concrete", (146, 139, 122), (104, 98, 86), scale=2.4, contrast=0.75, bump=0.5, dirt=0.85, chips=0.6, chip_size=0.012),
        "earth": material("earth", (122, 102, 72), (96, 78, 54), scale=5, bump=0.9, bump_scale=12),
        "wall": material("wall", (168, 156, 132), (142, 130, 108), scale=2.2, contrast=0.7, dirt=0.9, bump=0.5, bump_scale=14, chips=0.5, chip_size=0.01, streaks=0.5, streak_scale=11, mud=(0.1, 0.6)),
        "brick": material("brick", (152, 88, 64), (104, 58, 46), scale=12, contrast=0.85, dirt=0.85, bump=0.8, bump_scale=26, streaks=0.45, streak_scale=11, chips=0.4),
        "roof": material("roof", (98, 94, 84), (64, 61, 56), scale=3, contrast=0.8, bump=0.6, dust=0.35),
        "olive": material("olive", (98, 100, 62), (76, 80, 46), scale=2.2, contrast=0.8, wear=0.3, dirt=0.8, chips=0.6, chip_size=0.008, streaks=0.5, streak_scale=11, dust=0.3),
        "olive2": material("olive2", (82, 86, 50), (58, 62, 36), scale=3, contrast=0.8, wear=0.3, chips=0.7, chip_size=0.007, dirt=0.8, dust=0.25),
        "iron": material("iron", (128, 134, 122), (108, 96, 80), scale=3.5, contrast=0.8, metallic=0.25, roughness=0.55, dirt=0.8, streaks=0.6, streak_scale=11, chips=0.5),
        "steel": material("steel", (62, 62, 62), metallic=0.7, roughness=0.42, dirt=0.3, wear=0.5),
        "yellow": material("yellow", (206, 158, 48), (170, 122, 40), scale=4, wear=0.4, dirt=0.7, chips=0.8, chip_color=(92, 66, 42), chip_size=0.005),
        "wood": material("wood", (146, 108, 66), (108, 76, 46), scale=7, contrast=0.8, bump=0.5, dirt=0.85, chips=0.7, chip_size=0.006),
        "dark": material("dark", (26, 26, 26), dirt=0, bump=0),
        "glass": material("lit", (232, 196, 116), (196, 156, 84), scale=6, dirt=0, bump=0, emission=0.35),
        "pane": material("pane", (120, 144, 150), (90, 112, 120), scale=6, roughness=0.15, dirt=0.3, bump=0),
        "frame": material("frame", (208, 202, 184), scale=7),
        "sand": material("sandbag", (170, 150, 108), (140, 122, 86), scale=8, bump=0.6, bump_scale=30, dirt=0.8),
        "rust": material("rust", (124, 70, 44), (88, 54, 38), scale=7, contrast=0.8),
        "drum": material("drum", (70, 90, 72), (54, 72, 58), scale=6, wear=0.4, chips=0.8, chip_color=(150, 96, 62), chip_size=0.006, streaks=0.4, streak_scale=14, dirt=0.8),
        "canvas": material("canvas", (152, 138, 96), (112, 102, 68), scale=5, contrast=0.8, roughness=0.95, bump=1.0, bump_scale=9, dirt=0.9),
        "white": material("white", (222, 220, 206), (188, 184, 166), scale=6, dirt=0.4),
        "crack": material("crack", (52, 47, 40), dirt=0, bump=0),
        "oil": material("oil", (56, 50, 44), (84, 76, 66), scale=9, contrast=0.8, roughness=0.35, dirt=0),
        "moss": material("moss", (96, 104, 58), (74, 84, 44), scale=8, dirt=0.4),
        "tarp": material("tarp", (88, 98, 62), (62, 72, 42), scale=5, contrast=0.8, roughness=0.95, bump=1.0, bump_scale=8, dirt=0.9),
        "net": material("net", (112, 108, 66), (82, 84, 48), scale=9, dirt=0.4),
        "rope": material("rope", (178, 160, 120), scale=12, dirt=0.5),
    }


# --- Aankleding: slijtage, leidingen en losse spullen ------------------------------


def worn_pad(k, m, w, h, seed=1, slabs=True, stains=()):
    """Voegen, scheuren, olievlekken en onkruid op en langs de betonplaat."""
    rng, top = random.Random(seed), 0.0465
    if slabs:
        for x in range(1, int(w / 0.75) + 1):
            if x * 0.75 < w - 0.1:
                k.box(x * 0.75 - 0.005, x * 0.75 + 0.005, 0.06, h - 0.06, 0.04, top, m["crack"], bevel=0)
        for y in range(1, int(h / 0.75) + 1):
            if y * 0.75 < h - 0.1:
                k.box(0.06, w - 0.06, y * 0.75 - 0.005, y * 0.75 + 0.005, 0.04, top, m["crack"], bevel=0)
        for _ in range(int(w * h * 1.3)):
            x, y, t = rng.uniform(0.15, w - 0.15), rng.uniform(0.15, h - 0.15), rng.uniform(0, 6.3)
            for _ in range(rng.randint(3, 6)):
                t += rng.uniform(-0.8, 0.8)
                nx = min(w - 0.08, max(0.08, x + 0.08 * math.cos(t)))
                ny = min(h - 0.08, max(0.08, y + 0.08 * math.sin(t)))
                k.tube((x, y, 0.045), (nx, ny, 0.045), 0.004, 0.003, m["crack"], 4)
                x, y = nx, ny
    for x, y, r in stains:
        for i in range(4):
            a = rng.uniform(0, 6.3)
            k.tube((x + r * 0.6 * math.cos(a), y + r * 0.6 * math.sin(a), 0.044),
                   (x + r * 0.6 * math.cos(a), y + r * 0.6 * math.sin(a), 0.0462 + i * 0.0002), r * rng.uniform(0.5, 0.9), r * 0.6, m["oil"], 14)
    spots = []
    for _ in range(int((w + h) * 5)):
        t = rng.random()
        spots.append((0.06 + (w - 0.12) * t, h - 0.05, 0.03, 0.045) if rng.random() < w / (w + h) else (w - 0.05, 0.06 + (h - 0.12) * t, 0.03, 0.045))
    k.leaves(spots, len(spots) * 14, 0.017, leaf_mats("hedge")[:3], seed)


def ladder(k, m, x, y, z0, z1, face="y"):
    """Ladder tegen een gevel."""
    count = int((z1 - z0) / 0.055)
    for s in (-0.045, 0.045):
        a, b = ((x + s, y, z0), (x + s, y, z1)) if face == "y" else ((x, y + s, z0), (x, y + s, z1))
        k.tube(a, b, 0.008, 0.008, m["steel"], 6)
    for i in range(count):
        z = z0 + (i + 0.5) * (z1 - z0) / count
        a, b = ((x - 0.045, y, z), (x + 0.045, y, z)) if face == "y" else ((x, y - 0.045, z), (x, y + 0.045, z))
        k.tube(a, b, 0.006, 0.006, m["steel"], 5)


def pipe(k, m, points, radius=0.014, mat="steel"):
    for a, b in zip(points, points[1:]):
        k.tube(a, b, radius, radius, m[mat], 8)
        k.ball(b, radius * 1.25, m[mat], 1, 1)


def lamp_post(k, m, x, y, height=0.62):
    k.tube((x, y, 0.04), (x, y, height), 0.012, 0.009, m["wood"], 8)
    k.tube((x, y, height - 0.02), (x + 0.1, y, height + 0.02), 0.007, 0.007, m["steel"], 6)
    k.tube((x + 0.1, y, height - 0.02), (x + 0.1, y, height + 0.025), 0.04, 0.012, m["olive2"], 12)
    k.ball((x + 0.1, y, height - 0.02), 0.018, m["glass"], 1, 2)


def wall_lamp(k, m, x, y, z, face="y"):
    dx, dy = (0, 0.07) if face == "y" else (0.07, 0)
    k.tube((x, y, z), (x + dx, y + dy, z + 0.02), 0.006, 0.006, m["steel"], 6)
    k.tube((x + dx, y + dy, z - 0.015), (x + dx, y + dy, z + 0.03), 0.035, 0.01, m["olive2"], 10)
    k.ball((x + dx, y + dy, z - 0.015), 0.016, m["glass"], 1, 1)


def vent(k, m, x, y, z, size=0.09):
    """Paddenstoelkap op het dak."""
    k.tube((x, y, z), (x, y, z + size * 0.9), size * 0.4, size * 0.4, m["iron"], 12)
    k.tube((x, y, z + size * 0.85), (x, y, z + size * 1.25), size * 0.75, size * 0.25, m["iron"], 14)


def antenna(k, m, x, y, z, height=0.6):
    k.tube((x, y, z), (x, y, z + height), 0.009, 0.005, m["steel"], 6)
    for i in range(3):
        h, r = z + height * (0.55 + i * 0.18), 0.1 - i * 0.022
        k.tube((x - r, y, h), (x + r, y, h), 0.004, 0.004, m["steel"], 5)
    for dx, dy in ((0.16, 0.0), (-0.1, 0.13), (-0.08, -0.14)):
        k.tube((x, y, z + height * 0.7), (x + dx, y + dy, z), 0.0025, 0.0025, m["dark"], 4)


def tarp_over(k, m, x0, x1, y0, y1, z, height, mat="tarp", seed=1):
    """Dekzeil dat losjes over een stapel hangt, met touw eromheen."""
    rng, nx, ny = random.Random(seed), 10, 10
    points = []
    for j in range(ny + 1):
        for i in range(nx + 1):
            u, v = i / nx, j / ny
            edge = min(u, 1 - u, v, 1 - v)
            points.append((x0 + (x1 - x0) * u + rng.uniform(-0.008, 0.008), y0 + (y1 - y0) * v + rng.uniform(-0.008, 0.008),
                           z + height * min(1, edge * 5.5) ** 0.6 * rng.uniform(0.9, 1.08)))
    row = nx + 1
    k.poly(points, [(j * row + i, j * row + i + 1, (j + 1) * row + i + 1, (j + 1) * row + i) for j in range(ny) for i in range(nx)], m[mat], smooth=True)
    for f in (0.32, 0.68):
        x = x0 + (x1 - x0) * f
        pipe(k, m, [(x, y0, z + 0.01), (x, y0 + (y1 - y0) * 0.16, z + height * 1.03), (x, y1 - (y1 - y0) * 0.16, z + height * 1.03), (x, y1, z + 0.01)], 0.006, "rope")


def camo_net(k, m, corners, height, sag=0.06, seed=1):
    """Camouflagenet op vier palen, met lapjes erin geknoopt."""
    rng, n = random.Random(seed), 9
    (x0, y0), (x1, y1) = corners

    def at(u, v):
        return x0 + (x1 - x0) * u, y0 + (y1 - y0) * v, height - sag * 16 * u * (1 - u) * v * (1 - v)
    for u in (0, 1):
        for v in (0, 1):
            x, y, z = at(u, v)
            k.tube((x, y, 0.04), (x, y, z + 0.03), 0.01, 0.009, m["wood"], 6)
    for i in range(n + 1):
        for j in range(n):
            k.tube(at(i / n, j / n), at(i / n, (j + 1) / n), 0.003, 0.003, m["net"], 4)
            k.tube(at(j / n, i / n), at((j + 1) / n, i / n), 0.003, 0.003, m["net"], 4)
    spots = [(*at(rng.random(), rng.random()), 0.035) for _ in range(int(150 * (x1 - x0) * (y1 - y0) / 0.5))]
    k.leaves(spots, len(spots) * 5, 0.026, [m["net"], m["moss"], m["tarp"]], seed)


def sign(k, m, x, y, z, w=0.26, h=0.12, face="y", mat="olive2"):
    """Bord met lichte rand en twee regels 'tekst'."""
    def box(a0, a1, o0, o1, z0, z1, name):
        if face == "y":
            k.box(x + a0, x + a1, y + o0, y + o1, z0, z1, m[name], bevel=0)
        else:
            k.box(x + o0, x + o1, y + a0, y + a1, z0, z1, m[name], bevel=0)
    box(0, w, 0, 0.012, z, z + h, "white")
    box(0.01, w - 0.01, 0.004, 0.015, z + 0.01, z + h - 0.01, mat)
    box(0.035, w - 0.035, 0.006, 0.018, z + h * 0.58, z + h * 0.74, "white")
    box(0.06, w - 0.08, 0.006, 0.018, z + h * 0.28, z + h * 0.4, "white")


def roof_mark(k, m, x, y, z, radius=0.2):
    """Herkenningsteken op het dak: ster of Balkenkreuz."""
    if side == "us":
        k.tube((x, y, z), (x, y, z + 0.003), radius * 1.15, radius * 1.15, m["white"], 30, smooth=False)
        k.tube((x, y, z + 0.002), (x, y, z + 0.005), radius * 1.04, radius * 1.04, m["olive"], 30, smooth=False)
        points = []
        for i in range(10):
            r, t = radius if i % 2 == 0 else radius * 0.4, math.pi * i / 5 + math.pi * 0.75
            points.append((x + r * math.cos(t), y + r * math.sin(t), z + 0.008))
        k.poly(points + [(x, y, z + 0.008)], [(i, (i + 1) % 10, 10) for i in range(10)], m["white"])
        return
    for size, thick, up, mat in ((1.0, 0.38, 0.003, "white"), (0.9, 0.22, 0.006, "dark")):
        a, b = radius * size, radius * thick
        k.box(x - a, x + a, y - b, y + b, z, z + up, m[mat], bevel=0)
        k.box(x - b, x + b, y - a, y + a, z, z + up, m[mat], bevel=0)


def tyre(k, m, x, y, z, r=0.09):
    k.tube((x, y, z), (x, y, z + r * 0.5), r, r, m["dark"], 18, bevel=0.012)
    k.tube((x, y, z + r * 0.4), (x, y, z + r * 0.52), r * 0.5, r * 0.5, m["steel"], 14)


def crate(k, m, x, y, z, s=0.2, turn=0.0):
    c = [(x + s / 2, y + s / 2)]
    k.box(x, x + s, y, y + s, z, z + s * 0.85, m["wood"], bevel=0.006)
    for a in (0.0, 0.42, 0.85):
        k.box(x - 0.008, x + s + 0.008, y - 0.008, y + s + 0.008, z + s * a * 0.88, z + s * (a * 0.88 + 0.09), m["wood"], bevel=0.003)
    # Hoeklatten, plankkieren en een sjabloonmerk.
    for dx, dy in ((0, 1), (1, 1), (1, 0)):
        k.box(x + s * dx - 0.012, x + s * dx + 0.012, y + s * dy - 0.012, y + s * dy + 0.012, z, z + s * 0.86, m["wood"], bevel=0.003)
    k.box(x + s * 0.3, x + s * 0.7, y + s + 0.001, y + s + 0.004, z + s * 0.52, z + s * 0.62, m["dark"], bevel=0)
    k.box(x + s + 0.001, x + s + 0.004, y + s * 0.3, y + s * 0.7, z + s * 0.52, z + s * 0.62, m["dark"], bevel=0)
    return c


def drum(k, m, x, y, z=0.05, mat="drum"):
    k.tube((x + 0.035, y + 0.03, z + 0.265), (x + 0.035, y + 0.03, z + 0.28), 0.016, 0.016, m["steel"], 8)
    k.tube((x, y, z), (x, y, z + 0.27), 0.085, 0.085, m[mat], 18, bevel=0.008)
    for h in (0.09, 0.18):
        k.tube((x, y, z + h - 0.006), (x, y, z + h + 0.006), 0.09, 0.09, m[mat], 18)


def sandbags(k, m, path, layers=3, seed=2):
    rng = random.Random(seed)
    for layer in range(layers):
        for i, (x, y, angle) in enumerate(path):
            s = 0.5 * (layer % 2)
            dx, dy = math.cos(angle) * 0.12 * s, math.sin(angle) * 0.12 * s
            wide = abs(math.cos(angle)) > 0.7
            size = (0.078, 0.052) if wide else (0.052, 0.078)
            k.ball((x + dx, y + dy, 0.045 + layer * 0.062), size, m["sand"], rng.uniform(0.7, 0.85), 2)


def pad(k, m, w, h, mat="pad"):
    k.box(0.05, w - 0.05, 0.05, h - 0.05, 0, 0.045, m[mat], bevel=0.012)


def nissen(k, m, x0, x1, y0, y1, base, mat, end="wall"):
    mid, radius = (y0 + y1) / 2, (y1 - y0) / 2
    ribs = int((x1 - x0) / 0.045)
    rings = []
    for i in range(ribs + 1):
        r = radius + (0.012 if i % 2 else 0.0)
        x = x0 + (x1 - x0) * i / ribs
        rings.append([(x, mid - r * math.cos(math.pi * j / 18), base + r * 0.95 * math.sin(math.pi * j / 18)) for j in range(19)])
    k.loft(rings, m[mat])
    arch = [(mid - radius * 0.95 * math.cos(math.pi * j / 18), base + radius * 0.9 * math.sin(math.pi * j / 18)) for j in range(19)]
    k.loft([[(x, y, z) for y, z in arch] for x in (x1 - 0.03, x1 + 0.012)], m[end])
    for x in (x0 + 0.02, (x0 + x1) / 2, x1 - 0.02):
        for j in range(18):
            a, b = math.pi * j / 18, math.pi * (j + 1) / 18
            r = radius + 0.02
            k.tube((x, mid - r * math.cos(a), base + r * 0.95 * math.sin(a)), (x, mid - r * math.cos(b), base + r * 0.95 * math.sin(b)), 0.012, 0.012, m["steel"], 6)


def power_plant():
    m, k = mats(), Kit("power")
    pad(k, m, 2, 2)
    k.box(0.2, 1.28, 0.2, 1.74, 0.04, 0.74, m["brick"])
    k.box(0.17, 1.31, 0.17, 1.77, 0.04, 0.14, m["pad"])
    k.box(0.14, 1.34, 0.14, 1.8, 0.72, 0.8, m["pad"])
    k.box(0.22, 1.26, 0.22, 1.72, 0.76, 0.83, m["roof"])
    k.box(0.92, 1.16, 0.5, 1.45, 0.82, 0.95, m["roof"])
    for i in range(6):
        k.box(1.155, 1.165, 0.54 + i * 0.15, 0.65 + i * 0.15, 0.84, 0.93, m["pane"])
    for y in (0.5, 1.08):
        for i in range(7):
            z, r = 0.8 + i * 0.14, 0.15 - i * 0.007
            k.tube((0.55, y, z), (0.55, y, z + 0.14), r, r - 0.007, m["brick"], 24)
            k.tube((0.55, y, z), (0.55, y, z + 0.014), r + 0.006, r + 0.006, m["steel"], 24)
        k.tube((0.55, y, 1.76), (0.55, y, 1.84), 0.125, 0.125, m["white"], 24, bevel=0.008)
        k.tube((0.55, y, 1.835), (0.55, y, 1.845), 0.09, 0.09, m["dark"], 24)
    for x in (0.32, 0.62, 0.92):
        window(k, x, 1.74, 0.26, 0.17, 0.32, "y", m["frame"], m["glass"])
    for y in (0.36, 0.7, 1.04, 1.38):
        window(k, 1.28, y, 0.26, 0.17, 0.32, "x", m["frame"], m["glass"])
    for y in (0.34, 0.92, 1.48):
        k.box(1.5, 1.8, y, y + 0.3, 0.04, 0.34, m["olive2"])
        for i in range(5):
            k.box(1.8, 1.83, y + 0.03 + i * 0.055, y + 0.055 + i * 0.055, 0.08, 0.3, m["steel"], bevel=0.003)
        for dx in (0.07, 0.15, 0.23):
            for i in range(3):
                k.tube((1.5 + dx, y + 0.15, 0.34 + i * 0.045), (1.5 + dx, y + 0.15, 0.37 + i * 0.045), 0.03 - i * 0.005, 0.03 - i * 0.005, m["white"], 10)
            k.tube((1.5 + dx, y + 0.15, 0.47), (1.24, y + 0.15, 0.62), 0.006, 0.006, m["dark"], 5)
    worn_pad(k, m, 2, 2, 3, stains=((1.65, 0.75, 0.12), (1.68, 1.88, 0.07)))
    # Hoekpilasters, regenpijpen, daktrap en kabels tussen de transformatoren.
    for x, y in ((0.2, 1.74), (1.28, 1.74), (1.28, 0.2), (1.28, 0.97)):
        k.box(x - 0.035, x + 0.035, y - 0.035, y + 0.035, 0.12, 0.72, m["brick"], bevel=0.006)
        k.box(x - 0.045, x + 0.045, y - 0.045, y + 0.045, 0.66, 0.73, m["pad"], bevel=0.006)
    pipe(k, m, [(1.325, 1.62, 0.74), (1.335, 1.62, 0.06)], 0.013)
    pipe(k, m, [(0.24, 1.785, 0.74), (0.24, 1.79, 0.06)], 0.013)
    ladder(k, m, 1.33, 0.27, 0.05, 0.86, "x")
    roof_mark(k, m, 0.4, 1.45, 0.83, 0.16)
    for x, y in ((0.36, 0.34), (1.1, 0.34), (1.08, 1.6)):
        vent(k, m, x, y, 0.83)
    for i in range(3):
        k.tube((0.55, 0.5 + 0.151 * math.cos(i), 0.85), (0.55, 0.5 + 0.151 * math.cos(i), 0.86), 0.004, 0.004, m["steel"], 4)
    for i in range(14):  # klimijzers op de voorste schoorsteen
        k.box(0.62, 0.66, 1.17, 1.215, 0.86 + i * 0.066, 0.868 + i * 0.066, m["steel"], bevel=0)
    pipe(k, m, [(1.57, 0.49, 0.47), (1.57, 1.07, 0.43), (1.57, 1.63, 0.47)], 0.006, "dark")
    for y in (0.34, 0.92, 1.48):
        k.box(1.48, 1.82, y - 0.015, y + 0.315, 0.04, 0.07, m["pad"], bevel=0.006)
        k.box(1.832, 1.838, y + 0.1, y + 0.2, 0.2, 0.28, m["yellow"], bevel=0)
    # Hek van palen en draad voor het hoogspanningsdeel.
    for i in range(8):
        k.tube((1.92, 0.15 + i * 0.245, 0.04), (1.92, 0.15 + i * 0.245, 0.3), 0.009, 0.009, m["wood"], 6)
    for z in (0.12, 0.2, 0.28):
        k.tube((1.92, 0.15, z), (1.92, 1.865, z), 0.003, 0.003, m["steel"], 4)
    for i in range(16):
        rng = random.Random(i)
        k.ball((0.3 + rng.uniform(-0.12, 0.2), 1.87 + rng.uniform(-0.05, 0.05), 0.06), rng.uniform(0.02, 0.05), m["dark"], 0.8, 1)
    drum(k, m, 0.8, 1.88, 0.045)
    crate(k, m, 1.02, 1.8, 0.045, 0.13)
    sign(k, m, 0.98, 1.752, 0.12, 0.2, 0.1, "y")
    return k


def barracks():
    m, k = mats(), Kit("barracks")
    pad(k, m, 2, 2, "earth")
    for y in (0.14, 1.04):
        nissen(k, m, 0.2, 1.5, y, y + 0.78, 0.04, "olive")
        k.box(1.5, 1.53, y + 0.27, y + 0.51, 0.04, 0.38, m["wood"])
        for dy in (0.12, 0.56):
            window(k, 1.512, y + dy, 0.17, 0.1, 0.12, "x", m["frame"], m["glass"])
        k.tube((0.5, y + 0.39, 0.38), (0.5, y + 0.39, 0.6), 0.03, 0.03, m["steel"], 10)
        k.box(1.52, 1.72, y + 0.2, y + 0.58, 0.04, 0.06, m["wood"])
    k.tube((1.8, 1.0, 0.04), (1.8, 1.0, 1.3), 0.018, 0.012, m["white"], 10)
    # De vlag zelf wappert: battle.flag().
    sandbags(k, m, [(1.86, 0.2 + i * 0.14, math.pi / 2) for i in range(5)])
    sandbags(k, m, [(1.86, 1.28 + i * 0.14, math.pi / 2) for i in range(4)])
    crate(k, m, 1.58, 0.86, 0.04, 0.16)
    crate(k, m, 1.62, 1.05, 0.04, 0.14)
    worn_pad(k, m, 2, 2, 5, slabs=False)
    # Vlonder langs de deuren, waslijn, kist met helmen en een bord.
    for i in range(16):
        k.box(1.56, 1.7, 0.12 + i * 0.112, 0.12 + i * 0.112 + 0.085, 0.043, 0.056, m["wood"], bevel=0.003)
    for y in (0.14, 1.04):
        for i in range(3):  # zandzakken langs de zijkant tegen scherven
            sandbags(k, m, [(0.32 + j * 0.15 + i * 0.4, y + 0.82, 0.0) for j in range(2)], 2, i)
        k.box(1.5, 1.545, y + 0.25, y + 0.53, 0.36, 0.4, m["olive2"], bevel=0.004)
        wall_lamp(k, m, 1.52, y + 0.39, 0.52, "x")
        k.tube((0.5, y + 0.39, 0.58), (0.5, y + 0.39, 0.62), 0.05, 0.03, m["iron"], 12)
        k.box(0.85, 1.05, y + 0.6, y + 0.75, 0.2, 0.34, m["dark"], bevel=0.004)
        k.box(0.83, 1.07, y + 0.62, y + 0.77, 0.33, 0.36, m["olive2"], bevel=0.004)
    k.tube((1.8, 1.0, 0.04), (1.8, 1.0, 0.09), 0.07, 0.06, m["white"], 14)
    k.ball((1.8, 1.0, 1.305), 0.02, m["yellow"], 1, 2)
    sign(k, m, 1.74, 0.76, 0.2, 0.2, 0.11, "x")
    for y in (0.78, 0.94):
        k.tube((1.745, y, 0.04), (1.745, y, 0.26), 0.007, 0.007, m["wood"], 6)
    camo_net(k, m, ((0.14, 0.9), (1.05, 1.32)), 0.56, 0.05, 4)
    drum(k, m, 1.62, 1.92, 0.04, "rust")
    for x in (1.05, 1.17):
        k.box(x, x + 0.1, 1.88, 1.94, 0.04, 0.12, m["olive"], bevel=0.005)
    k.box(0.2, 0.75, 1.86, 1.96, 0.1, 0.12, m["wood"], bevel=0.004)
    for x in (0.28, 0.67):
        k.box(x - 0.015, x + 0.015, 1.87, 1.95, 0.04, 0.1, m["wood"], bevel=0.003)
    return k


def construction_yard():
    m, k = mats(), Kit("yard")
    pad(k, m, 3, 3)
    k.box(0.25, 1.75, 0.25, 1.6, 0.04, 0.84, m["wall"])
    k.box(0.22, 1.78, 0.22, 1.63, 0.04, 0.16, m["pad"])
    k.box(0.18, 1.82, 0.18, 1.67, 0.82, 0.92, m["pad"])
    k.box(0.28, 1.72, 0.28, 1.57, 0.86, 0.94, m["roof"])
    k.box(0.5, 1.05, 0.48, 1.0, 0.92, 1.2, m["olive"])
    k.box(0.46, 1.09, 0.44, 1.04, 1.19, 1.23, m["olive2"])
    for x in (0.56, 0.8):
        window(k, x, 1.0, 1.0, 0.13, 0.13, "y", m["frame"], m["pane"])
    k.tube((1.4, 0.6, 0.92), (1.4, 0.6, 1.06), 0.12, 0.12, m["iron"], 18, bevel=0.01)
    k.tube((1.4, 0.95, 0.92), (1.4, 0.95, 1.02), 0.09, 0.09, m["iron"], 18, bevel=0.01)
    for x in (0.36, 0.66, 1.38):
        window(k, x, 1.6, 0.36, 0.18, 0.24, "y", m["frame"], m["pane"])
    k.box(1.0, 1.24, 1.59, 1.625, 0.04, 0.54, m["wood"])
    k.box(0.92, 1.32, 1.6, 1.82, 0.58, 0.62, m["olive2"])
    k.box(1.74, 1.77, 0.4, 1.3, 0.04, 0.72, m["steel"])
    for i in range(9):
        k.box(1.765, 1.785, 0.44, 1.26, 0.08 + i * 0.07, 0.13 + i * 0.07, m["olive2"], bevel=0.004)
    # Torenkraan van vakwerk.
    cx, cy, top = 2.35, 0.7, 1.9
    k.box(cx - 0.24, cx + 0.24, cy - 0.24, cy + 0.24, 0.04, 0.18, m["pad"])
    for sx in (-0.07, 0.07):
        for sy in (-0.07, 0.07):
            k.tube((cx + sx, cy + sy, 0.18), (cx + sx, cy + sy, top), 0.013, 0.013, m["yellow"], 6)
    for i in range(12):
        z = 0.2 + i * 0.142
        for a, b in (((-0.07, -0.07), (0.07, -0.07)), ((0.07, -0.07), (0.07, 0.07)), ((0.07, 0.07), (-0.07, 0.07)), ((-0.07, 0.07), (-0.07, -0.07))):
            k.tube((cx + a[0], cy + a[1], z), (cx + b[0], cy + b[1], z + 0.142), 0.008, 0.008, m["yellow"], 5)
    # Het draaiende deel staat in battle.crane().
    for x, y, z in ((0.35, 2.05, 0.04), (0.66, 2.02, 0.04), (0.35, 2.36, 0.04), (0.5, 2.18, 0.27)):
        crate(k, m, x, y, z, 0.27)
    for layer in range(3):
        for i in range(5 - layer):
            y = 2.12 + layer * 0.05 + i * 0.105
            k.tube((1.1, y, 0.09 + layer * 0.085), (1.95, y, 0.09 + layer * 0.085), 0.05, 0.045, m["wood"], 12)
    for x, y in ((2.55, 2.5), (2.55, 2.28), (2.35, 2.55)):
        drum(k, m, x, y)
    worn_pad(k, m, 3, 3, 7, stains=((2.1, 1.9, 0.16), (2.3, 1.55, 0.1)))
    # Dakrand, leidingen, antenne en herkenningsteken.
    roof_mark(k, m, 0.62, 1.3, 0.94, 0.19)
    antenna(k, m, 0.64, 0.6, 1.23, 0.55)
    vent(k, m, 1.12, 1.4, 0.94, 0.1)
    vent(k, m, 1.62, 1.42, 0.94, 0.08)
    pipe(k, m, [(1.4, 0.95, 0.98), (1.4, 1.3, 0.98), (1.4, 1.3, 0.94)], 0.016, "iron")
    pipe(k, m, [(0.27, 1.63, 0.84), (0.27, 1.63, 0.06)], 0.014)
    pipe(k, m, [(1.78, 1.52, 0.84), (1.78, 1.52, 0.06)], 0.014)
    ladder(k, m, 1.77, 0.3, 0.05, 0.98, "x")
    for x in (0.2, 0.94, 1.74):
        k.box(x, x + 0.05, 1.595, 1.625, 0.15, 0.82, m["wall"], bevel=0.005)
    wall_lamp(k, m, 1.34, 1.61, 0.66)
    wall_lamp(k, m, 1.775, 0.85, 0.79, "x")
    sign(k, m, 0.48, 1.6, 0.68, 0.36, 0.12)
    for i in range(10):  # waarschuwingsstrepen boven de roldeur
        k.box(1.772, 1.79, 0.4 + i * 0.09, 0.4 + (i + 0.5) * 0.09, 0.73, 0.79, m["yellow"], bevel=0)
    # Bouwplaats: betonmolen, bakstenen, planken, zand en een steiger.
    k.tube((2.2, 1.35, 0.2), (2.32, 1.44, 0.36), 0.11, 0.07, m["olive"], 16, bevel=0.01)
    for a, b in (((2.12, 1.28), (2.22, 1.4)), ((2.36, 1.34), (2.26, 1.4))):
        k.tube((*a, 0.04), (*b, 0.24), 0.01, 0.01, m["steel"], 6)
    tyre(k, m, 2.16, 1.52, 0.045, 0.06)
    for i in range(4):
        for j in range(3):
            for z in range(3):
                k.box(2.04 + i * 0.07, 2.1 + i * 0.07, 2.52 + j * 0.1, 2.61 + j * 0.1, 0.045 + z * 0.045, 0.085 + z * 0.045, m["brick"], bevel=0.003)
    for i in range(7):
        k.box(1.1 + i * 0.003, 1.95 - i * 0.004, 2.72 + (i % 2) * 0.09, 2.8 + (i % 2) * 0.09, 0.045 + (i // 2) * 0.022, 0.063 + (i // 2) * 0.022, m["wood"], bevel=0.002)
    k.tube((2.62, 1.95, 0.04), (2.62, 1.95, 0.16), 0.2, 0.03, m["sand"], 20)
    k.tube((2.6, 1.88, 0.12), (2.72, 1.72, 0.34), 0.008, 0.008, m["wood"], 6)
    tarp_over(k, m, 0.3, 0.78, 2.6, 2.92, 0.045, 0.16, "tarp", 3)
    for x in (2.05, 2.65):
        for y in (0.4, 1.0):
            k.tube((x, y, 0.04), (x, y, 0.3), 0.009, 0.009, m["yellow"], 6)
        k.tube((x, 0.4, 0.27), (x, 1.0, 0.27), 0.005, 0.005, m["yellow"], 5)
    k.tube((2.05, 1.0, 0.27), (2.65, 1.0, 0.27), 0.005, 0.005, m["yellow"], 5)
    lamp_post(k, m, 1.98, 1.75)
    return k


def supply_depot():
    m, k = mats(), Kit("depot")
    pad(k, m, 3, 2)
    nissen(k, m, 0.2, 1.95, 0.22, 1.42, 0.04, "iron")
    k.box(1.955, 1.985, 0.5, 1.14, 0.04, 0.46, m["dark"])
    k.box(1.95, 2.0, 0.44, 0.5, 0.04, 0.5, m["olive2"])
    k.box(1.95, 2.0, 1.14, 1.2, 0.04, 0.5, m["olive2"])
    k.box(1.95, 2.0, 0.44, 1.2, 0.46, 0.52, m["olive2"])
    k.box(2.0, 2.78, 0.3, 1.32, 0.04, 0.14, m["wood"])
    for x, y, z in ((2.12, 0.4, 0.14), (2.42, 0.4, 0.14), (2.12, 0.7, 0.14), (2.25, 0.5, 0.36), (2.5, 0.78, 0.14)):
        crate(k, m, x, y, z, 0.25)
    for x in (0.3, 0.5, 0.7):
        for y in (1.6, 1.79):
            drum(k, m, x, y, mat="rust" if x < 0.6 else "drum")
    for x, y, z in ((1.1, 1.55, 0.04), (1.4, 1.55, 0.04), (1.7, 1.55, 0.04), (1.25, 1.57, 0.26), (1.55, 1.57, 0.26)):
        crate(k, m, x, y, z, 0.25)
    k.box(2.1, 2.75, 1.48, 1.85, 0.04, 0.26, m["canvas"], bevel=0.07)
    worn_pad(k, m, 3, 2, 9, stains=((2.35, 1.4, 0.1), (0.5, 1.88, 0.08)))
    camo_net(k, m, ((2.02, 0.16), (2.86, 0.98)), 0.86, 0.08, 6)
    sign(k, m, 2.0, 0.66, 0.56, 0.32, 0.12, "x")
    wall_lamp(k, m, 1.99, 0.5, 0.56, "x")
    for x in (0.6, 1.4):
        vent(k, m, x, 0.82, 0.6, 0.11)
    for x in (0.55, 1.0, 1.45):  # raampjes in de golfplaten
        k.box(x, x + 0.2, 1.3, 1.41, 0.2, 0.34, m["dark"], bevel=0.004)
        k.box(x - 0.015, x + 0.215, 1.3, 1.425, 0.335, 0.36, m["olive2"], bevel=0.004)
    tarp_over(k, m, 0.92, 1.12, 1.58, 1.88, 0.045, 0.2, "tarp", 2)
    for i in range(3):
        tyre(k, m, 2.84, 1.1 + 0.02 * i, 0.045 + i * 0.048)
    tyre(k, m, 2.84, 1.3, 0.045)
    # Steekkarretje en zakken meel.
    pipe(k, m, [(2.7, 1.42, 0.05), (2.62, 1.38, 0.34)], 0.008)
    pipe(k, m, [(2.7, 1.32, 0.05), (2.62, 1.28, 0.34)], 0.008)
    for i in range(5):
        k.ball((0.95 + (i % 3) * 0.12 + 1.0, 1.7 + (i // 3) * 0.06, 0.08 + (i // 3) * 0.07), (0.075, 0.055), m["sand"], 0.7, 2)
    for z in (0.12, 0.2):
        k.tube((2.12, 1.86, z), (2.74, 1.86, z), 0.006, 0.006, m["rope"], 5)
    lamp_post(k, m, 2.05, 1.42, 0.6)
    return k


def war_factory():
    m, k = mats(), Kit("factory")
    pad(k, m, 3, 3)
    k.box(0.2, 2.2, 0.2, 2.8, 0.04, 0.92, m["wall"])
    k.box(0.17, 2.23, 0.17, 2.83, 0.04, 0.2, m["brick"])
    k.box(0.16, 2.24, 0.16, 2.84, 0.88, 0.96, m["pad"])
    for i in range(3):
        x = 0.2 + i * 0.667
        k.profile([(x, 0.94), (x + 0.667, 0.94), (x + 0.667, 1.32)], 0.22, 2.78, m["roof"])
        for j in range(26):
            y = 0.24 + j * 0.098
            k.profile([(x - 0.005, 0.95), (x + 0.667, 1.335), (x + 0.667, 1.35), (x - 0.005, 0.965)], y, y + 0.05, m["olive"])
        for j in range(11):
            y = 0.3 + j * 0.225
            k.box(x + 0.665, x + 0.675, y, y + 0.19, 1.0, 1.26, m["pane"], bevel=0.002)
    k.box(2.19, 2.23, 0.7, 2.3, 0.04, 0.8, m["steel"])
    k.box(2.2, 2.236, 0.78, 2.22, 0.04, 0.74, m["dark"])
    for i in range(3):
        k.box(2.21, 2.245, 0.78, 2.22, 0.66 - i * 0.05, 0.7 - i * 0.05, m["olive2"], bevel=0.004)
    for i in range(12):
        k.box(2.225, 2.25, 0.7 + i * 0.134, 0.7 + (i + 0.5) * 0.134, 0.76, 0.84, m["yellow"], bevel=0.002)
    for x in (0.36, 0.82, 1.28, 1.74):
        window(k, x, 2.8, 0.36, 0.3, 0.34, "y", m["frame"], m["pane"])
    k.tube((0.5, 0.5, 0.95), (0.5, 0.5, 1.75), 0.08, 0.065, m["rust"], 16)
    k.tube((0.5, 0.5, 1.72), (0.5, 0.5, 1.78), 0.085, 0.085, m["steel"], 16)
    for y in (0.24, 0.4):
        k.tube((2.4, y, 0.115), (2.9, y, 0.115), 0.07, 0.07, m["steel"], 16)
    k.tube((2.4, 0.32, 0.24), (2.9, 0.32, 0.24), 0.07, 0.07, m["steel"], 16)
    k.box(2.4, 2.68, 2.5, 2.8, 0.04, 0.24, m["olive2"])
    for x, y in ((2.8, 2.55), (2.82, 2.74)):
        drum(k, m, x, y, mat="rust")
    for y in (0.95, 2.05):
        k.box(2.3, 2.92, y - 0.02, y + 0.02, 0.044, 0.05, m["yellow"], bevel=0)
    worn_pad(k, m, 3, 3, 11, stains=((2.55, 1.35, 0.17), (2.42, 1.75, 0.12), (2.7, 1.9, 0.1)))
    # Steunberen, regenpijpen, lampen en leidingen langs de gevels.
    for x in (0.22, 0.72, 1.18, 1.64, 2.16):
        k.box(x, x + 0.06, 2.79, 2.835, 0.2, 0.9, m["wall"], bevel=0.006)
    for y in (0.24, 2.7):
        pipe(k, m, [(2.23, y, 0.9), (2.24, y, 0.06)], 0.015)
    for y in (0.95, 1.5, 2.05):
        wall_lamp(k, m, 2.21, y, 0.88, "x")
    pipe(k, m, [(0.24, 2.835, 0.26), (2.14, 2.835, 0.26)], 0.013, "rust")
    for i in range(3):  # luchtkokers op de sheddaken
        x = 0.2 + i * 0.667
        for y in (0.7, 1.5, 2.3):
            vent(k, m, x + 0.36, y, 1.16, 0.11)
    for i in range(5):
        k.tube((0.5, 0.5, 1.05 + i * 0.14), (0.5, 0.5, 1.062 + i * 0.14), 0.088 - i * 0.002, 0.088 - i * 0.002, m["steel"], 16)
    ladder(k, m, 2.235, 0.42, 0.05, 0.96, "x")
    sign(k, m, 2.2, 2.36, 0.44, 0.3, 0.14, "x")
    # Voor de poort: rupsband, tankloopwielen, motor op een bok en bandensporen.
    for y in (1.18, 1.32, 1.68, 1.82):
        for i in range(11):
            k.box(2.28 + i * 0.058, 2.31 + i * 0.058, y - 0.05, y + 0.05, 0.0455, 0.0475, m["oil"], bevel=0)
    for i in range(4):
        tyre(k, m, 2.86, 0.62 + 0.004 * i, 0.045 + i * 0.045, 0.085)
    tyre(k, m, 2.68, 0.62, 0.045, 0.085)
    k.box(2.44, 2.64, 2.3, 2.42, 0.13, 0.26, m["steel"], bevel=0.015)
    for i in range(3):
        k.tube((2.48 + i * 0.06, 2.36, 0.26), (2.48 + i * 0.06, 2.36, 0.3), 0.02, 0.02, m["rust"], 8)
    for x in (2.45, 2.63):
        k.tube((x, 2.28, 0.04), (x, 2.36, 0.14), 0.009, 0.009, m["wood"], 6)
        k.tube((x, 2.44, 0.04), (x, 2.36, 0.14), 0.009, 0.009, m["wood"], 6)
    for i in range(12):
        k.box(1.3 + i * 0.045, 1.335 + i * 0.045, 2.87, 2.95, 0.045, 0.062, m["steel"], bevel=0.003)
    crate(k, m, 0.5, 2.86, 0.045, 0.1)
    tarp_over(k, m, 0.7, 1.15, 2.86, 2.96, 0.045, 0.12, "tarp", 5)
    return k


def gun_nest():
    m, k = mats(), Kit("nest")
    k.tube((0.5, 0.5, 0), (0.5, 0.5, 0.035), 0.44, 0.42, m["earth"], 28)
    path = []
    for i in range(15):
        t = 2 * math.pi * i / 15
        path.append((0.5 + 0.38 * math.cos(t), 0.5 + 0.38 * math.sin(t), t + math.pi / 2))
    rng = random.Random(4)
    for layer in range(3):
        for i, (x, y, a) in enumerate(path):
            t = a - math.pi / 2 + (math.pi / 15) * (layer % 2)
            obj = k.ball((0, 0, 0), (0.088, 0.05), m["sand"], rng.uniform(0.75, 0.9), 3)
            obj.location = (0.5 + 0.38 * math.cos(t), -(0.5 + 0.38 * math.sin(t)), 0.05 + layer * 0.066)
            obj.rotation_euler.z = -(t + math.pi / 2) + rng.uniform(-0.1, 0.1)
    k.tube((0.5, 0.5, 0.03), (0.5, 0.5, 0.2), 0.13, 0.08, m["steel"], 18)
    crate(k, m, 0.26, 0.62, 0.03, 0.11)
    k.leaves([(0.5 + 0.45 * math.cos(i), 0.5 + 0.45 * math.sin(i), 0.03, 0.05) for i in range(12)], 170, 0.02, leaf_mats("hedge")[:3], 2)
    for i in range(3):
        k.tube((0.62 + i * 0.035, 0.68, 0.035), (0.62 + i * 0.035, 0.76, 0.035), 0.013, 0.013, m["yellow"], 8)
    k.box(0.64, 0.75, 0.24, 0.32, 0.03, 0.1, m["olive2"], bevel=0.005)
    return k


def field_gun(side):
    m, k = mats(), Kit("gun")
    color = m["olive"] if side == "us" else material("de_body", (96, 102, 108), (66, 72, 80), scale=0.8, contrast=0.85, wear=0.5, dirt=0.65)
    k.box(-0.2, 0.1, -0.05, 0.05, 0.25, 0.35, color, bevel=0.012)
    k.tube((-0.1, 0, 0.2), (0.0, 0, 0.3), 0.05, 0.05, m["steel"], 14)
    k.profile([(0.06, 0.17), (0.08, 0.17), (0.02, 0.5), (0.0, 0.5)], -0.25, 0.25, color, bevel=0.004)
    k.tube((0.02, 0, 0.32), (0.3, 0, 0.335), 0.042, 0.036, color, 16)
    k.tube((0.28, 0, 0.334), (0.74, 0, 0.36), 0.024, 0.019, m["steel"], 14)
    k.tube((0.72, 0, 0.359), (0.79, 0, 0.363), 0.034, 0.034, m["steel"], 14, bevel=0.005)
    k.tube((-0.02, 0.09, 0.42), (0.1, 0.09, 0.42), 0.014, 0.014, m["dark"], 8)
    return k


def gun_post():
    """Mitrailleurpost: hoge borstwering van zandzakken met een houten dekplank (1x1)."""
    m, k = mats(), Kit("post")
    k.tube((0.5, 0.5, 0), (0.5, 0.5, 0.04), 0.47, 0.44, m["earth"], 30)
    rng = random.Random(12)
    for layer in range(4):
        count = 17
        for i in range(count):
            t = 2 * math.pi * (i + 0.5 * (layer % 2)) / count
            # Een opening aan de achterkant.
            if abs(math.remainder(t - math.radians(225), 2 * math.pi)) < 0.32 and layer > 0:
                continue
            r = 0.4 - 0.012 * layer
            bag = k.ball((0, 0, 0), (0.084, 0.052), m["sand"], rng.uniform(0.75, 0.92), 3)
            bag.location = (0.5 + r * math.cos(t), -(0.5 + r * math.sin(t)), 0.05 + layer * 0.064)
            bag.rotation_euler.z = -(t + math.pi / 2) + rng.uniform(-0.1, 0.1)
    for i in range(5):
        k.box(0.24 + i * 0.105, 0.33 + i * 0.105, 0.26, 0.74, 0.04, 0.055, m["wood"], bevel=0.003)
    for x, y in ((0.3, 0.24), (0.2, 0.42)):
        k.box(x, x + 0.11, y, y + 0.07, 0.05, 0.12, m["olive"], bevel=0.005)
    k.leaves([(0.5 + 0.47 * math.cos(i * 0.9), 0.5 + 0.47 * math.sin(i * 0.9), 0.04, 0.06) for i in range(9)], 200, 0.022, leaf_mats("hedge")[:3], 4)
    k.tube((0.72, 0.3, 0.05), (0.72, 0.3, 0.13), 0.035, 0.035, m["olive2"], 10)
    return k


def gun_crew(owner):
    """Geknielde schutter achter een mitrailleur op driepoot; draait als geheel."""
    import soldiers
    k = soldiers.soldier(owner, "mg", 0.0, True)
    k.root.scale = (0.31, 0.31, 0.31)
    return k


def foxhole(front_only=False):
    """Schuttersput; met front_only alleen de wal die voor de soldaat langs gaat."""
    m, k, rng = mats(), Kit("hole"), random.Random(5)
    if not front_only:
        k.tube((0, 0, 0.004), (0, 0, 0.006), 0.2, 0.2, m["dark"], 24)
    for i in range(46):
        t = 2 * math.pi * i / 46
        if front_only and math.sin(t + math.pi / 4) < 0.12:
            continue
        r = 0.245 + rng.uniform(-0.012, 0.02)
        s = rng.uniform(0.045, 0.065)
        k.ball((r * math.cos(t), r * math.sin(t), 0.012), (s, s), m["earth"], rng.uniform(0.8, 1.15), 2)
    for i in range(26):
        t = rng.uniform(0, 2 * math.pi)
        if front_only and math.sin(t + math.pi / 4) < 0.12:
            continue
        r, s = rng.uniform(0.25, 0.33), rng.uniform(0.012, 0.026)
        k.ball((r * math.cos(t), r * math.sin(t), 0.008), s, m["earth"], 0.9, 1)
    return k


def supply_point():
    m, k = mats(), Kit("supply")
    k.box(0.1, 1.9, 0.1, 1.9, 0, 0.02, m["earth"])
    for x, y in ((0.22, 0.22), (0.98, 0.22), (0.22, 1.0)):
        for i in range(5):
            k.box(x, x + 0.7, y + i * 0.15, y + i * 0.15 + 0.1, 0.05, 0.07, m["wood"], bevel=0.003)
        for dy in (0.02, 0.32, 0.6):
            k.box(x, x + 0.7, y + dy, y + dy + 0.06, 0.02, 0.05, m["wood"], bevel=0.003)
    for x, y, z, s in ((0.26, 0.26, 0.07, 0.3), (0.58, 0.26, 0.07, 0.3), (0.26, 0.58, 0.07, 0.3), (0.58, 0.58, 0.07, 0.3),
                       (0.4, 0.38, 0.33, 0.3), (1.02, 0.28, 0.07, 0.32), (1.36, 0.28, 0.07, 0.28), (1.1, 0.62, 0.07, 0.26),
                       (0.28, 1.04, 0.07, 0.34), (0.64, 1.08, 0.07, 0.26), (0.32, 1.38, 0.07, 0.26), (0.34, 1.12, 0.36, 0.26)):
        crate(k, m, x, y, z, s)
    for x, y in ((1.2, 1.2), (1.4, 1.2), (1.2, 1.4), (1.4, 1.4), (1.6, 1.28), (1.6, 1.5)):
        drum(k, m, x, y, 0.02)
    k.box(1.42, 1.8, 0.64, 1.02, 0.02, 0.3, m["canvas"], bevel=0.09)
    return k
