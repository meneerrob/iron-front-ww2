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
            result[name] = material(f"de_{name}", light, dark, scale=2.6, contrast=0.7, wear=0.35, dirt=0.6)
    return result


def us_mats():
    return {
        "pad": material("concrete", (134, 128, 114), (108, 103, 92), scale=2.4, contrast=0.5, bump=0.3, dirt=0.7),
        "earth": material("earth", (122, 102, 72), (96, 78, 54), scale=5, bump=0.9, bump_scale=12),
        "wall": material("wall", (168, 156, 132), (142, 130, 108), scale=2.2, dirt=0.85, bump=0.3, bump_scale=14),
        "brick": material("brick", (136, 82, 62), (108, 62, 48), scale=9, contrast=0.7, dirt=0.7, bump=0.7, bump_scale=26),
        "roof": material("roof", (92, 88, 80), (70, 67, 62), scale=3, bump=0.4),
        "olive": material("olive", (98, 100, 62), (76, 80, 46), scale=2.2, contrast=0.7, wear=0.35),
        "olive2": material("olive2", (78, 82, 50), (62, 66, 40), scale=3, wear=0.3),
        "iron": material("iron", (128, 134, 122), (108, 96, 80), scale=3.5, contrast=0.8, metallic=0.25, roughness=0.55, dirt=0.6),
        "steel": material("steel", (62, 62, 62), metallic=0.7, roughness=0.42, dirt=0.3, wear=0.5),
        "yellow": material("yellow", (206, 158, 48), (170, 122, 40), scale=4, wear=0.4, dirt=0.6),
        "wood": material("wood", (146, 108, 66), (108, 76, 46), scale=7, bump=0.4),
        "dark": material("dark", (26, 26, 26), dirt=0, bump=0),
        "glass": material("lit", (232, 196, 116), (196, 156, 84), scale=6, dirt=0, bump=0, emission=0.35),
        "pane": material("pane", (120, 144, 150), (90, 112, 120), scale=6, roughness=0.15, dirt=0.3, bump=0),
        "frame": material("frame", (208, 202, 184), scale=7),
        "sand": material("sandbag", (170, 150, 108), (140, 122, 86), scale=8, bump=0.6, bump_scale=30, dirt=0.8),
        "rust": material("rust", (124, 70, 44), (88, 54, 38), scale=7, contrast=0.8),
        "drum": material("drum", (70, 90, 72), (54, 72, 58), scale=6, wear=0.4),
        "canvas": material("canvas", (140, 128, 92), (112, 104, 72), scale=3, roughness=0.95, bump=0.5, bump_scale=9),
        "white": material("white", (222, 220, 206), (188, 184, 166), scale=6, dirt=0.4),
    }


def crate(k, m, x, y, z, s=0.2, turn=0.0):
    c = [(x + s / 2, y + s / 2)]
    k.box(x, x + s, y, y + s, z, z + s * 0.85, m["wood"], bevel=0.006)
    for a in (0.0, 0.42, 0.85):
        k.box(x - 0.008, x + s + 0.008, y - 0.008, y + s + 0.008, z + s * a * 0.88, z + s * (a * 0.88 + 0.09), m["wood"], bevel=0.003)
    return c


def drum(k, m, x, y, z=0.05, mat="drum"):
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
    flag = []
    for i in range(9):
        y = 1.01 + i * 0.052
        flag.append([(1.8 + 0.025 * math.sin(i * 1.1), y, 1.27 - i * 0.006), (1.8 + 0.025 * math.sin(i * 1.1), y, 1.03 - i * 0.008)])
    k.poly([p for pair in flag for p in pair], [(i * 2, i * 2 + 1, i * 2 + 3, i * 2 + 2) for i in range(8)],
           material("flag", *(((66, 104, 58), (52, 86, 48)) if side == "us" else ((70, 76, 86), (44, 48, 56))), scale=4, dirt=0.1))
    sandbags(k, m, [(1.86, 0.2 + i * 0.14, math.pi / 2) for i in range(5)])
    sandbags(k, m, [(1.86, 1.28 + i * 0.14, math.pi / 2) for i in range(4)])
    crate(k, m, 1.58, 0.86, 0.04, 0.16)
    crate(k, m, 1.62, 1.05, 0.04, 0.14)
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
    k.box(cx - 0.11, cx + 0.11, cy + 0.08, cy + 0.28, top - 0.22, top, m["yellow"])
    for sx in (-0.045, 0.045):
        k.tube((cx + sx, cy - 0.5, top + 0.02), (cx + sx, cy + 1.75, top + 0.02), 0.012, 0.012, m["yellow"], 6)
    k.tube((cx, cy - 0.3, top + 0.12), (cx, cy + 1.7, top + 0.1), 0.012, 0.012, m["yellow"], 6)
    for i in range(16):
        y = cy - 0.4 + i * 0.133
        k.tube((cx - 0.045, y, top + 0.02), (cx, y + 0.066, top + 0.11), 0.007, 0.007, m["yellow"], 5)
        k.tube((cx + 0.045, y + 0.133, top + 0.02), (cx, y + 0.066, top + 0.11), 0.007, 0.007, m["yellow"], 5)
    k.tube((cx, cy, top), (cx, cy, top + 0.4), 0.02, 0.01, m["yellow"], 8)
    k.tube((cx, cy, top + 0.38), (cx, cy + 1.4, top + 0.11), 0.006, 0.006, m["dark"], 5)
    k.tube((cx, cy, top + 0.38), (cx, cy - 0.45, top + 0.04), 0.006, 0.006, m["dark"], 5)
    k.box(cx - 0.12, cx + 0.12, cy - 0.55, cy - 0.32, top - 0.18, top + 0.02, m["pad"])
    k.tube((cx, cy + 1.3, top), (cx, cy + 1.3, 0.8), 0.006, 0.006, m["dark"], 5)
    crate(k, m, cx - 0.13, cy + 1.17, 0.55, 0.26)
    for x, y, z in ((0.35, 2.05, 0.04), (0.66, 2.02, 0.04), (0.35, 2.36, 0.04), (0.5, 2.18, 0.27)):
        crate(k, m, x, y, z, 0.27)
    for layer in range(3):
        for i in range(5 - layer):
            y = 2.12 + layer * 0.05 + i * 0.105
            k.tube((1.1, y, 0.09 + layer * 0.085), (1.95, y, 0.09 + layer * 0.085), 0.05, 0.045, m["wood"], 12)
    for x, y in ((2.55, 2.5), (2.55, 2.28), (2.35, 2.55)):
        drum(k, m, x, y)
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
