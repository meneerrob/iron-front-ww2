"""Aankleding rond de gebouwen van een basis: tenten, kisten, hekken en sporen.

Alles is versiering binnen één cel, met het midden van de cel op de oorsprong. De volgorde
van FRAMES hoort bij src/buildings/base_dressing.gd: eerst wat rechtop staat, dan wat plat
op de grond ligt en waar iedereen overheen loopt."""
import math
import random

from buildings import crate, drum, sandbags, tarp_over, tyre, us_mats
from countryside import swapped
from studio import Kit, material
from support import stretcher

SIZE, ANCHOR = (192, 128), (80, 84)


def mats():
    return us_mats() | {
        "mud": material("camp_mud", (100, 70, 40), (76, 52, 29), scale=7, contrast=0.9, dirt=0.3, bump=1.0, bump_scale=16),
        "wet": material("camp_wet", (70, 49, 29), (56, 40, 25), scale=8, roughness=0.5, dirt=0, bump=0.3, bump_scale=12),
        "tent": material("camp_tent", (134, 128, 88), (106, 102, 68), scale=5, dirt=0.7, bump=0.5, bump_scale=12),
        "inside": material("camp_inside", (36, 34, 28), dirt=0),
        "plank": material("camp_plank", (158, 128, 88), (112, 86, 58), scale=9, contrast=0.9, dirt=0.7, bump=0.7, bump_scale=20),
        "cloth": material("camp_cloth", (206, 200, 180), (176, 170, 150), scale=8, dirt=0.3),
        "map": material("camp_map", (212, 202, 162), (150, 164, 118), scale=9, contrast=0.8, dirt=0.2),
        "brass": material("camp_brass", (190, 150, 74), (152, 114, 54), scale=9, metallic=0.5, roughness=0.4, dirt=0.4),
        "sandheap": material("camp_sand", (176, 152, 104), (146, 122, 80), scale=9, dirt=0.4, bump=0.9, bump_scale=26),
        "ash": material("camp_ash", (62, 56, 50), (40, 36, 33), scale=9, dirt=0, bump=0.8, bump_scale=20),
    }


def jerrycan(k, m, x, y, z=0.0, turn=0.0):
    c, s = math.cos(turn), math.sin(turn)
    part = k.box(-0.05, 0.05, -0.022, 0.022, 0, 0.13, m["olive2"], bevel=0.01)
    grip = k.box(-0.03, 0.03, -0.006, 0.006, 0.13, 0.148, m["olive2"], bevel=0.003)
    for obj in (part, grip):
        obj.location, obj.rotation_euler = (x, -y, z), (0, 0, turn)
    k.tube((x + 0.035 * c, y - 0.035 * s, z + 0.125), (x + 0.045 * c, y - 0.045 * s, z + 0.15), 0.011, 0.011, m["steel"], 6)


def rope(k, m, a, b):
    k.tube(a, b, 0.004, 0.004, m["rope"], 4)


def tent():
    """Tweepersoonstent met open flap, scheerlijnen en een ransel ervoor."""
    k, m = Kit("tent"), mats()
    x0, x1, half, ridge = -0.36, 0.3, 0.27, 0.42
    rings = []
    for i in range(6):  # het doek zakt iets door tussen de stokken
        f = i / 5
        x, sag = x0 + (x1 - x0) * f, 0.035 * math.sin(math.pi * f)
        rings.append([(x, -half, 0), (x, -half * 0.48, ridge * 0.5 - sag), (x, 0, ridge - sag), (x, half * 0.48, ridge * 0.5 - sag), (x, half, 0)])
    k.loft(rings, m["tent"], bevel=0.004)
    k.poly([(x1 + 0.004, -0.12, 0), (x1 + 0.004, 0, ridge - 0.06), (x1 + 0.004, 0.12, 0)], [(0, 1, 2)], m["inside"])
    for s in (-1, 1):
        k.poly([(x1 + 0.007, s * 0.12, 0.004), (x1 + 0.007, 0, ridge - 0.05), (x1 + 0.1, s * 0.25, 0.01)], [(0, 1, 2)], m["tent"])
        for x in (x0, -0.03, x1):
            rope(k, m, (x, s * half * 0.6, ridge * 0.4), (x, s * 0.42, 0))
            k.tube((x, s * 0.42, 0), (x, s * 0.425, 0.045), 0.008, 0.006, m["wood"], 5)
    k.tube((x1 + 0.012, 0, 0), (x1 + 0.012, 0, ridge + 0.04), 0.012, 0.01, m["wood"], 7)
    rope(k, m, (x1 + 0.012, 0, ridge + 0.02), (0.46, 0, 0))
    k.box(0.34, 0.42, -0.24, -0.13, 0, 0.12, m["canvas"], bevel=0.025)
    k.tube((0.34, -0.25, 0.135), (0.34, -0.12, 0.135), 0.024, 0.024, m["olive2"], 10)
    k.ball((0.38, 0.22, 0.0), 0.055, m["olive"], 0.8, 2)
    return k


def crates():
    """Stapel kisten, half onder zeil."""
    k, m = Kit("crates"), mats()
    k.box(-0.36, 0.34, -0.32, 0.1, 0, 0.03, m["plank"], bevel=0.004)
    for x, y, z, s in ((-0.34, -0.3, 0.03, 0.2), (-0.11, -0.3, 0.03, 0.2), (0.12, -0.3, 0.03, 0.2), (-0.34, -0.08, 0.03, 0.17), (-0.24, -0.27, 0.2, 0.19), (0.1, 0.16, 0, 0.17)):
        crate(k, m, x, y, z, s)
    tarp_over(k, m, -0.08, 0.38, -0.34, 0.0, 0.03, 0.25, "tarp", 4)
    jerrycan(k, m, -0.08, 0.2, 0, 0.3)
    jerrycan(k, m, -0.16, 0.26, 0, 0.1)
    return k


def fuel():
    """Brandstofvaten met een handpomp en jerrycans."""
    k, m = Kit("fuel"), mats()
    for i, (x, y) in enumerate(((-0.26, -0.24), (-0.06, -0.26), (0.14, -0.24), (-0.18, -0.06), (0.03, -0.07))):
        drum(k, m, x, y, 0.0, "rust" if i == 3 else "drum")
    k.tube((-0.06, 0.24, 0.085), (0.21, 0.2, 0.085), 0.085, 0.085, m["drum"], 18, bevel=0.008)
    k.tube((0.14, -0.24, 0.27), (0.14, -0.24, 0.42), 0.012, 0.012, m["steel"], 7)
    k.tube((0.14, -0.24, 0.42), (0.22, -0.2, 0.38), 0.009, 0.009, m["steel"], 6)
    k.tube((0.14, -0.24, 0.4), (0.07, -0.3, 0.46), 0.007, 0.007, m["steel"], 6)
    for i in range(3):
        jerrycan(k, m, 0.32, -0.1 + i * 0.07, 0, 0.05 * i)
    return k


def tyres():
    """Banden, een wiel tegen een bok en een gereedschapskist."""
    k, m = Kit("tyres"), mats()
    for i in range(4):
        tyre(k, m, -0.2 + 0.012 * (i % 2), -0.18, i * 0.062, 0.13)
    for i in range(2):
        tyre(k, m, 0.08, -0.25, i * 0.062, 0.13)
    tyre(k, m, -0.12, 0.17, 0, 0.12)
    for x in (0.2, 0.38):  # schraag met een motorblok
        for s in (-1, 1):
            k.tube((x, s * 0.09 + 0.08, 0), (x, 0.08, 0.2), 0.011, 0.011, m["wood"], 6)
    k.box(0.17, 0.41, 0.055, 0.105, 0.2, 0.225, m["plank"], bevel=0.004)
    k.box(0.21, 0.36, 0.02, 0.14, 0.225, 0.33, m["iron"], bevel=0.01)
    for i in range(3):
        k.tube((0.235 + i * 0.05, 0.08, 0.33), (0.235 + i * 0.05, 0.08, 0.365), 0.016, 0.016, m["steel"], 8)
    k.box(0.12, 0.27, 0.27, 0.35, 0, 0.07, m["olive"], bevel=0.008)
    k.tube((0.14, 0.31, 0.095), (0.25, 0.31, 0.095), 0.006, 0.006, m["steel"], 6)
    k.tube((-0.36, 0.3, 0.008), (-0.18, 0.36, 0.008), 0.009, 0.009, m["steel"], 6)
    return k


def cables():
    """Haspels met kabel en een stapel palen."""
    k, m = Kit("cables"), mats()
    def reel(x, y, r, wide):
        for s in (-1, 1):
            k.tube((x, y + s * wide, r), (x, y + s * (wide + 0.018), r), r, r, m["plank"], 20, bevel=0.003)
            k.tube((x, y + s * (wide + 0.018), r), (x, y + s * (wide + 0.022), r), 0.03, 0.03, m["steel"], 10)
        for i in range(8):
            y0 = y - wide + (i + 0.5) * wide / 4
            k.tube((x, y0 - wide * 0.12, r), (x, y0 + wide * 0.12, r), r * 0.72, r * 0.72, m["dark"], 18, bevel=0.004)
    reel(-0.18, -0.16, 0.19, 0.085)
    reel(0.17, -0.2, 0.14, 0.07)
    for i, (y, z) in enumerate(((0.16, 0.03), (0.225, 0.03), (0.29, 0.03), (0.192, 0.082), (0.257, 0.082))):
        k.tube((-0.38, y, z), (0.32 - 0.03 * (i % 3), y, z), 0.03, 0.026, m["wood"], 9)
    for x in (-0.2, -0.18, 0.12):
        k.box(x, x + 0.008, 0.12, 0.33, 0.115, 0.12, m["rope"], bevel=0)
    return k


def timber():
    """Balken op een stapel, met een zaagbok en zaagsel."""
    k, m, rng = Kit("timber"), mats(), random.Random(5)
    for layer in range(4):
        for i in range(5 - layer % 2):
            y = -0.34 + i * 0.075 + (layer % 2) * 0.03
            k.box(-0.38 + rng.uniform(0, 0.05), 0.34 + rng.uniform(0, 0.06), y, y + 0.066, 0.03 + layer * 0.05, 0.075 + layer * 0.05, m["plank"], bevel=0.004)
    for x in (-0.24, 0.2):
        k.box(x, x + 0.04, -0.36, 0.05, 0, 0.03, m["wood"], bevel=0.003)
    for x in (-0.16, 0.14):
        for s in (-1, 1):
            k.tube((x, 0.25 - s * 0.1, 0), (x, 0.25 + s * 0.07, 0.24), 0.012, 0.012, m["wood"], 6)
    k.tube((-0.16, 0.25, 0.13), (0.14, 0.25, 0.13), 0.009, 0.009, m["wood"], 6)
    k.tube((-0.32, 0.25, 0.19), (0.3, 0.25, 0.19), 0.034, 0.03, m["wood"], 10)
    k.box(0.02, 0.026, 0.12, 0.4, 0.2, 0.26, m["steel"], bevel=0)
    for _ in range(26):
        k.ball((rng.gauss(0.02, 0.1), rng.gauss(0.28, 0.06), 0.003), 0.012, m["sandheap"], 0.4, 1)
    return k


def washing():
    """Waslijn met hemden en handdoeken, met een teil eronder."""
    k, m, rng = Kit("washing"), mats(), random.Random(3)
    for x in (-0.38, 0.38):
        k.tube((x, 0, 0), (x, 0, 0.5), 0.013, 0.011, m["wood"], 7)
        k.tube((x, -0.05, 0.47), (x, 0.05, 0.47), 0.009, 0.009, m["wood"], 6)
        rope(k, m, (x, 0, 0.48), (x * 1.18, 0.1, 0))
    line = [(-0.38 + 0.076 * i, 0, 0.48 - 0.04 * math.sin(math.pi * i / 10)) for i in range(11)]
    for a, b in zip(line, line[1:]):
        rope(k, m, a, b)
    for x, w, h, mat in ((-0.32, 0.12, 0.17, "cloth"), (-0.16, 0.15, 0.2, "olive"), (0.03, 0.1, 0.24, "canvas"), (0.17, 0.15, 0.18, "cloth")):
        top = 0.45
        n, points = 5, []
        for j in range(4):
            for i in range(n + 1):
                points.append((x + w * i / n, 0.014 * math.sin(i * 1.9 + j) + 0.01 * j, top - h * j / 3 + rng.uniform(-0.006, 0.006)))
        k.poly(points, [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(3) for i in range(n)], m[mat], smooth=True)
        if mat in ("olive", "cloth") and w > 0.12:  # mouwen
            for s, a in ((-1, x), (1, x + w)):
                k.poly([(a, 0.004, top), (a, 0.004, top - 0.07), (a + s * 0.045, 0.01, top - 0.12), (a + s * 0.055, 0.01, top - 0.07)], [(0, 1, 2, 3)], m[mat])
    k.tube((-0.06, 0.24, 0), (-0.06, 0.24, 0.1), 0.1, 0.12, m["iron"], 18)
    k.tube((-0.06, 0.24, 0.085), (-0.06, 0.24, 0.102), 0.104, 0.108, m["pane"], 18)
    k.box(0.12, 0.26, 0.18, 0.32, 0, 0.09, m["wood"], bevel=0.005)
    return k


def campfire():
    """Kampvuur met een ketel, kistjes om op te zitten en geweren in een rot."""
    k, m, rng = Kit("campfire"), mats(), random.Random(7)
    k.ball((0.08, 0.08, -0.02), 0.13, m["ash"], 0.3, 3)
    for i in range(10):
        t = i * 0.628
        k.ball((0.08 + 0.14 * math.cos(t), 0.08 + 0.14 * math.sin(t), 0.012), rng.uniform(0.024, 0.034), m["iron"], 0.7, 2)
    for i in range(5):
        t = i * 1.257
        k.tube((0.08 + 0.09 * math.cos(t), 0.08 + 0.09 * math.sin(t), 0.01), (0.08, 0.08, 0.07), 0.014, 0.01, m["ash" if i % 2 else "wood"], 6)
    for i in range(3):
        t = i * 2.094 + 0.4
        k.tube((0.08 + 0.17 * math.cos(t), 0.08 + 0.17 * math.sin(t), 0), (0.08, 0.08, 0.33), 0.008, 0.007, m["steel"], 6)
    rope(k, m, (0.08, 0.08, 0.33), (0.08, 0.08, 0.2))
    k.tube((0.08, 0.08, 0.12), (0.08, 0.08, 0.2), 0.05, 0.055, m["dark"], 14, bevel=0.006)
    for i in range(4):  # geweren tegen elkaar
        t = i * 1.571 + 0.3
        foot, top = (-0.24 + 0.1 * math.cos(t), -0.2 + 0.1 * math.sin(t), 0), (-0.24 - 0.025 * math.cos(t), -0.2 - 0.025 * math.sin(t), 0.36)
        middle = tuple(a + (b - a) * 0.55 for a, b in zip(foot, top))
        k.tube(foot, middle, 0.016, 0.011, m["wood"], 6)
        k.tube(middle, top, 0.007, 0.006, m["steel"], 6)
    crate(k, m, 0.2, -0.32, 0, 0.14)
    crate(k, m, -0.32, 0.16, 0, 0.14)
    k.ball((0.27, -0.25, 0.12), 0.05, m["olive"], 0.8, 2)
    return k


def map_table():
    """Kaartentafel onder een zeil, met radio en antenne."""
    k, m = Kit("map_table"), mats()
    for x, y, z in ((-0.36, -0.34, 0.5), (0.34, -0.34, 0.5), (-0.36, 0.3, 0.42), (0.34, 0.3, 0.42)):
        k.tube((x, y, 0), (x, y, z), 0.012, 0.01, m["wood"], 6)
        rope(k, m, (x, y, z - 0.01), (x * 1.22, y * 1.22, 0))
    n, points = 8, []
    for j in range(n + 1):
        for i in range(n + 1):
            u, v = i / n, j / n
            # Alleen de achterste helft is overdekt, zodat de tafel te zien blijft.
            points.append((-0.38 + 0.74 * u, -0.36 + 0.3 * v, 0.51 - 0.05 * v - 0.045 * math.sin(math.pi * u) * math.sin(math.pi * v)))
    k.poly(points, [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(n) for i in range(n)], m["tarp"], smooth=True)
    for x in (-0.2, 0.2):
        for y in (-0.1, 0.14):
            k.tube((x, y, 0), (x, y, 0.2), 0.011, 0.011, m["wood"], 6)
    k.box(-0.24, 0.24, -0.14, 0.18, 0.2, 0.218, m["plank"], bevel=0.004)
    k.box(-0.19, 0.12, -0.1, 0.14, 0.218, 0.223, m["map"], bevel=0)
    k.box(-0.12, 0.05, 0.0, 0.006, 0.223, 0.226, m["rust"], bevel=0)
    k.box(0.14, 0.22, -0.1, 0.06, 0.218, 0.31, m["olive"], bevel=0.006)
    k.tube((0.18, -0.08, 0.31), (0.18, -0.1, 0.72), 0.005, 0.003, m["steel"], 5)
    crate(k, m, -0.36, 0.14, 0, 0.13)
    return k


def stretchers():
    """Brancards en kistjes verband bij de hulppost."""
    k, m = Kit("stretchers"), mats()
    stretcher(k, m, -0.34, -0.3, 0.0)
    stretcher(k, m, -0.34, -0.06, 0.0)
    k.box(-0.28, 0.02, -0.02, 0.06, 0.05, 0.075, m["cloth"], bevel=0.014)
    for x, y, z, s in ((0.16, -0.3, 0, 0.17), (0.17, -0.1, 0, 0.15), (0.18, -0.27, 0.145, 0.13)):
        k.box(x, x + s, y, y + s, z, z + s * 0.8, m["white"], bevel=0.008)
        k.box(x - 0.004, x + s + 0.004, y - 0.004, y + s + 0.004, z + s * 0.6, z + s * 0.66, m["wood"], bevel=0.002)
    k.tube((-0.1, 0.27, 0), (-0.1, 0.27, 0.09), 0.055, 0.065, m["iron"], 14)
    for i in range(3):
        k.tube((0.12 + i * 0.07, 0.24, 0.03), (0.12 + i * 0.07, 0.36, 0.03), 0.03, 0.03, m["cloth"], 10)
    return k


def shells():
    """Granaten op latten en open munitiekisten."""
    k, m = Kit("shells"), mats()
    k.box(-0.36, 0.02, -0.34, 0.0, 0, 0.028, m["plank"], bevel=0.004)
    for i in range(5):
        for j in range(4):
            x, y = -0.32 + i * 0.075, -0.3 + j * 0.08
            k.tube((x, y, 0.028), (x, y, 0.17), 0.028, 0.028, m["brass"], 10)
            k.tube((x, y, 0.17), (x, y, 0.26), 0.026, 0.005, m["olive2"], 10)
    for x, y, z in ((0.12, -0.32, 0), (0.12, -0.18, 0), (0.12, -0.25, 0.09), (-0.3, 0.12, 0)):
        k.box(x, x + 0.25, y, y + 0.12, z, z + 0.085, m["olive"], bevel=0.005)
        k.box(x + 0.05, x + 0.2, y + 0.121, y + 0.124, z + 0.03, z + 0.05, m["yellow"], bevel=0)
        for a in (-0.006, 0.246):
            k.box(x + a, x + a + 0.01, y + 0.04, y + 0.08, z + 0.05, z + 0.062, m["rope"], bevel=0.002)
    lid = k.box(0, 0.25, 0, 0.12, 0, 0.012, m["olive"], bevel=0.003)
    lid.location, lid.rotation_euler = (0.06, -0.12, 0.0), (0.5, 0, -0.3)
    for i in range(4):
        k.tube((-0.27 + i * 0.05, 0.14, 0.09), (-0.27 + i * 0.05, 0.22, 0.09), 0.018, 0.018, m["brass"], 8)
    return k


def sand_heap():
    """Zandhoop met schop en kruiwagen, en gevulde zakken."""
    k, m, rng = Kit("sand"), mats(), random.Random(9)
    k.ball((-0.12, -0.14, -0.04), (0.27, 0.24), m["sandheap"], 1.0, 4)
    for _ in range(40):
        t, r = rng.uniform(0, 6.3), rng.uniform(0.2, 0.32)
        k.ball((-0.12 + r * math.cos(t), -0.14 + r * 0.9 * math.sin(t), 0.004), rng.uniform(0.01, 0.024), m["sandheap"], 0.6, 1)
    k.tube((-0.06, -0.02, 0.12), (0.03, 0.06, 0.42), 0.01, 0.01, m["wood"], 6)
    k.tube((0.0, 0.035, 0.42), (0.06, 0.085, 0.42), 0.01, 0.01, m["wood"], 6)
    sandbags(k, m, [(0.18 + 0.13 * i, -0.32, 0) for i in range(2)], 3, 4)
    # Kruiwagen.
    k.loft([[(0.02, 0.16, 0.12), (0.26, 0.18, 0.12), (0.26, 0.32, 0.12), (0.02, 0.34, 0.12)], [(-0.05, 0.12, 0.23), (0.3, 0.15, 0.21), (0.3, 0.35, 0.21), (-0.05, 0.38, 0.23)]], m["olive2"], bevel=0.005)
    k.ball((0.13, 0.25, 0.19), (0.13, 0.09), m["sandheap"], 0.7, 3)
    for y in (0.18, 0.32):
        k.tube((0.36, 0.25, 0.08), (-0.26, y + (y - 0.25) * 0.4, 0.17), 0.011, 0.011, m["wood"], 6)
        k.tube((0.02, y, 0.12), (0.0, y, 0), 0.009, 0.009, m["wood"], 5)
    k.tube((0.36, 0.235, 0.08), (0.36, 0.265, 0.08), 0.08, 0.08, m["iron"], 16)
    return k


def fence(along="x"):
    """Hekwerk van palen met prikkeldraad, een hele cel lang."""
    k, m, rng = Kit("fence"), mats(), random.Random(11)
    def at(a, z, off=0.0):
        return (a, off, z) if along == "x" else (off, a, z)
    for a in (-0.47, -0.02, 0.44):
        k.tube(at(a, 0), at(a + rng.uniform(-0.012, 0.012), 0.36), 0.017, 0.014, m["wood"], 7)
        k.ball(at(a, 0.0), 0.04, m["mud"], 0.4, 2)
    for z in (0.12, 0.22, 0.32):
        last = None
        for i in range(21):
            a = -0.5 + i * 0.05
            spot = at(a, z - 0.012 * math.sin(math.pi * ((i % 10) / 10)), 0.014)
            if last:
                k.tube(last, spot, 0.0035, 0.0035, m["iron"], 4)
            if i % 2:
                for lean in (-1, 1):
                    k.tube((spot[0] - 0.008 * lean, spot[1], spot[2] - 0.013), (spot[0] + 0.008 * lean, spot[1], spot[2] + 0.013), 0.0025, 0.0025, m["iron"], 3)
            last = spot
    return k


def bags():
    """Hoek van zandzakken met een kist en een lantaarn."""
    k, m = Kit("bags"), mats()
    sandbags(k, m, [(-0.34 + i * 0.135, -0.32, 0) for i in range(6)], 4, 3)
    sandbags(k, m, [(-0.38, -0.2 + i * 0.135, math.pi / 2) for i in range(4)], 3, 5)
    crate(k, m, -0.2, -0.18, 0, 0.17)
    k.tube((-0.11, -0.09, 0.145), (-0.11, -0.09, 0.2), 0.022, 0.018, m["glass"], 10)
    k.tube((-0.11, -0.09, 0.2), (-0.11, -0.09, 0.215), 0.026, 0.01, m["steel"], 10)
    k.box(0.08, 0.33, -0.18, -0.06, 0, 0.085, m["olive"], bevel=0.005)
    return k


def patch(k, mat, rng, rx, ry, height=0.004, x=0.0, y=0.0, rough=0.25):
    """Grillige, platte vlek."""
    n = 34
    rim = [rng.uniform(1 - rough, 1) for _ in range(n)]
    rim = [(rim[i - 1] + rim[i] + rim[(i + 1) % n]) / 3 for i in range(n)]
    points = [(x, y, height)] + [(x + rx * r * math.cos(i * 6.283 / n), y + ry * r * math.sin(i * 6.283 / n), height * 0.6) for i, r in enumerate(rim)]
    k.poly(points, [(0, i + 1, (i + 1) % n + 1) for i in range(n)], mat)


def ruts(along="x", seed=1, only=2):
    """Diepe bandensporen met profiel, een hele cel lang."""
    k, m, rng = Kit("ruts"), mats(), random.Random(seed)
    def put(a0, a1, b0, b1, z, mat):
        k.box(*((a0, a1, b0, b1) if along == "x" else (b0, b1, a0, a1)), 0, z, mat, bevel=0.003)
    for side in (-0.2, 0.2)[:only]:
        n = 26
        edge = [side + 0.012 * math.sin(seed + i * 0.5) for i in range(n + 1)]
        for i in range(n):
            a = -0.5 + i / n
            put(a, a + 1 / n + 0.002, edge[i] - 0.062, edge[i] + 0.062, 0.004, m["wet"] if rng.random() < 0.2 else m["mud"])
            put(a + 0.004, a + 0.02, edge[i] - 0.052, edge[i] - 0.008, 0.008, m["mud"])
            put(a + 0.02, a + 0.036, edge[i] + 0.008, edge[i] + 0.052, 0.008, m["mud"])
            for s in (-1, 1):  # opgeworpen randen
                if rng.random() < 0.75:
                    spot = (a, edge[i] + s * rng.uniform(0.066, 0.09), 0.0)
                    k.ball(spot if along == "x" else (spot[1], spot[0], 0.0), rng.uniform(0.012, 0.026), m["mud"], 0.7, 1)
    return k


def duckboards(along="x"):
    """Loopplanken over de modder."""
    k, m, rng = Kit("boards"), mats(), random.Random(13)
    patch(k, m["mud"], rng, *((0.5, 0.24) if along == "x" else (0.24, 0.5)), 0.003)
    def put(a0, a1, b0, b1, z0, z1, mat):
        return k.box(*((a0, a1, b0, b1) if along == "x" else (b0, b1, a0, a1)), z0, z1, mat, bevel=0.003)
    for b in (-0.12, 0.09):
        put(-0.49, 0.49, b, b + 0.03, 0.004, 0.022, m["wood"])
    for i in range(15):
        if i in (4, 11):
            continue
        a, off = -0.49 + i * 0.066, rng.uniform(-0.012, 0.012)
        put(a, a + 0.05, -0.16 + off, 0.16 + off, 0.022, 0.034, m["plank"])
    return k


def puddle():
    k, m, rng = Kit("puddle"), mats(), random.Random(17)
    patch(k, m["mud"], rng, 0.4, 0.33, 0.003)
    water = material("camp_water", (84, 82, 70), (62, 60, 50), scale=4, roughness=0.06, dirt=0, bump=0)
    patch(k, water, rng, 0.25, 0.17, 0.006, 0.03, 0.02, 0.35)
    patch(k, water, rng, 0.09, 0.07, 0.006, -0.24, -0.12, 0.35)
    for _ in range(46):
        t, r = rng.uniform(0, 6.3), rng.uniform(0.28, 0.4)
        k.ball((r * math.cos(t), r * 0.8 * math.sin(t), 0.004), rng.uniform(0.008, 0.02), m["mud"], 0.6, 1)
    return k


def litter():
    """Losse planken, touw, een schop en een jerrycan op platgelopen grond."""
    k, m, rng = Kit("litter"), mats(), random.Random(19)
    patch(k, m["mud"], rng, 0.36, 0.28, 0.003)
    for x, y, n, turn in ((-0.16, -0.12, 0.2, 0.4), (-0.12, -0.02, 0.17, 0.1), (0.14, 0.16, 0.13, -0.7)):
        board = k.box(-n, n, -0.028, 0.028, 0, 0.016, m["plank"], bevel=0.003)
        board.location, board.rotation_euler = (x, -y, 0.006), (0, 0, turn)
    last = None
    for i in range(34):
        t = i * 0.42
        at = (0.17 + 0.07 * math.cos(t) * (1 + 0.004 * i), -0.13 + 0.06 * math.sin(t), 0.01 + i * 0.0006)
        if last:
            k.tube(last, at, 0.007, 0.007, m["rope"], 5)
        last = at
    can = k.box(-0.065, 0.065, -0.05, 0.05, 0, 0.045, m["olive2"], bevel=0.01)
    can.location, can.rotation_euler = (-0.17, -0.2, 0.005), (0, 0, 0.6)
    k.tube((0.0, 0.24, 0.014), (0.24, 0.3, 0.014), 0.009, 0.009, m["wood"], 6)
    k.box(0.24, 0.32, 0.27, 0.34, 0.004, 0.012, m["steel"], bevel=0.004)
    return k


FRAMES = [
    tent, crates, fuel, tyres, cables, timber, washing, campfire,
    map_table, stretchers, shells, sand_heap, fence, lambda: fence("y"), bags, lambda: swapped(tent()),
    ruts, lambda: ruts("y", 2), duckboards, lambda: duckboards("y"), puddle, litter, lambda: ruts("x", 5), lambda: ruts("y", 7),
]


def house_bags(seed):
    """Lage wal van zandzakken langs de muur van een bezet huis, iets korter dan een cel."""
    k, m, rng = Kit("house_bags"), mats(), random.Random(seed)
    path = [(-0.4 + i * 0.134, 0.012 * math.sin(i * 1.7 + seed), rng.gauss(0, 0.05)) for i in range(7)]
    sandbags(k, m, path, 2, seed)
    # De bovenste rij is nooit helemaal af.
    first = rng.randrange(2)
    sandbags(k, m, [(x, y, a) for x, y, a in path[first:first + 5]], 3, seed + 9)
    if seed % 2:
        crate(k, m, 0.14, 0.1, 0, 0.12)
    return k


# Bezette huizen: drie stukken langs x en drie langs y, zie GarrisonView.
HOUSE_BAGS = [lambda s=s: house_bags(s) for s in (3, 4, 6)] + [lambda s=s: swapped(house_bags(s)) for s in (3, 4, 6)]
