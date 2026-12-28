"""Oude en voorname bouwwerken: grote kerk, klooster, landhuis, fort en markthal. Maten in cellen."""
import math
import random

from battle import scatter
from countryside import chimney, door, tiled
from harbour import across_roof, ring
from homestead import ivy, life
from normandy import dormer, stone_walls
from scenery import leaf_mats
from studio import Kit, material
from town import paints as town_paints
from village import hipped, row_of_windows
from waterside import arched, paints as water_paints


def paints():
    m = town_paints() | water_paints()
    m |= {
        "lead_glass": material("lead_glass", (62, 74, 92), (92, 70, 74), scale=26, contrast=0.8, roughness=0.15, dirt=0.1, bump=0),
        "turf": material("rampart_turf", (98, 112, 58), (82, 98, 48), scale=5, contrast=0.6, dirt=0.3, bump=1.0, bump_scale=40),
        "gravel": material("court_gravel", (172, 158, 130), (146, 132, 106), scale=9, bump=0.8, bump_scale=44),
        "old": material("fort_stone", (170, 152, 122), (140, 122, 96), scale=6, contrast=0.6, dirt=0.9, bump=0.8, bump_scale=20, streaks=0.6, streak_scale=7),
        "bronze": material("old_bronze", (92, 98, 76), (74, 82, 64), scale=6, dirt=0.5, metallic=0.3, roughness=0.5),
    }
    return m


def spire(k, m, x, y, r, z0, z1, sides=8):
    """Achtkante spits met banden en een kruis."""
    turn = math.pi / sides
    at = lambda q, z: [(x + q * math.cos(turn + math.tau * i / sides), y + q * math.sin(turn + math.tau * i / sides), z) for i in range(sides)]
    rows = 14
    for i in range(rows):
        f, g = 1 - i / rows, 1 - (i + 1) / rows
        lo, hi = z0 + (z1 - z0) * i / rows, z0 + (z1 - z0) * (i + 1) / rows
        k.loft([at(r * f + 0.016, lo), at(r * f + 0.01, lo + 0.03), at(r * g + 0.008, hi + 0.008)], m["slate"])
    k.tube((x, y, z1 - 0.04), (x, y, z1 + 0.3), 0.014, 0.01, m["char"], 6)
    k.tube((x - 0.07, y, z1 + 0.19), (x + 0.07, y, z1 + 0.19), 0.01, 0.01, m["char"], 6)
    k.ball((x, y, z1 + 0.03), 0.035, m["lamp"], 1, 1)


def grand_church():
    """Grote stadskerk: schip met luchtbogen, dwarsschip en twee torens met spitsen (8x4)."""
    k, m = Kit("grand_church"), paints()
    # Schip loopt langs x; de westgevel met de torens staat aan de kant van de kijker.
    x0, x1, y0, y1, aisle, wall, ridge = 0.5, 6.3, 1.25, 2.75, 0.86, 1.72, 2.5
    k.box(0.4, 7.8, 0.36, 3.64, 0, 0.07, m["stone"], bevel=0.01)
    stone_walls(k, x0 + 0.4, x1 + 0.2, 0.55, 3.45, aisle, 0, m)
    for a, b in ((y0, 0.5), (y1, 3.5)):
        k.poly([(x0 + 0.36, a, aisle + 0.34), (x1, a, aisle + 0.34), (x1, b, aisle), (x0 + 0.36, b, aisle)], [(0, 1, 2, 3)], m["slate"])
    stone_walls(k, x0 + 0.4, x1 + 0.3, y0, y1, wall, ridge, m)
    tiled(k, x0 + 0.4, x1 + 0.1, y0, y1, wall, ridge, m["slate"], m, 0.05, False)
    # Koor met een halfronde afsluiting achteraan.
    k.loft([ring(0.92, 2.0, 0.74, 0.05, 20), ring(0.92, 2.0, 0.74, wall, 20)], m["lime"])
    k.loft([ring(0.92, 2.0, 0.8, wall, 20), ring(1.0, 2.0, 0.02, ridge, 20)], m["slate"])
    bays = [1.35 + i * 0.62 for i in range(8)]
    for i, x in enumerate(bays):
        if 3 <= i <= 4:
            continue
        # Steunbeer, luchtboog en pinakel.
        k.box(x - 0.055, x + 0.055, 3.42, 3.62, 0, 1.06, m["quoin"], bevel=0.006)
        k.loft([[(x - 0.05, 3.42, 1.06), (x + 0.05, 3.42, 1.06), (x + 0.05, 3.62, 1.06), (x - 0.05, 3.62, 1.06)], [(x - 0.004, 3.51, 1.3), (x + 0.004, 3.51, 1.3), (x + 0.004, 3.53, 1.3), (x - 0.004, 3.53, 1.3)]], m["quoin"])
        last = (x, 3.5, 1.02)
        for j in range(1, 7):
            f = j / 6
            p = (x, 3.5 - (3.5 - y1) * f, 1.02 + 0.5 * math.sin(f * math.pi / 2))
            k.tube(last, p, 0.03, 0.03, m["quoin"], 5)
            last = p
        if i < 7:
            arched(k, m, x + 0.2, 3.455, 0.26, 0.24, 0.5, "y", "lead_glass", bars=False)
            arched(k, m, x + 0.2, y1 + 0.005, 1.22, 0.2, 0.42, "y", "lead_glass", bars=False)
    # Dwarsschip, even hoog als het schip, met een roosvenster.
    a, b = 3.12, 4.14
    front = 3.72
    k.box(a, b, 0.4, front, 0.05, wall, m["lime"], bevel=0.006)
    mid = (a + b) / 2
    k.loft([[(a, y, wall - 0.01), (b, y, wall - 0.01), (mid, y, ridge - 0.06)] for y in (0.4, front)], m["lime"])
    across_roof(k, a, b, 0.4, front, wall, ridge - 0.04, m["slate"], m, 0.05)
    for x in (a, b - 0.12):
        k.box(x - 0.01, x + 0.13, front, front + 0.1, 0, wall, m["quoin"], bevel=0.006)
        k.loft([[(x, front - 0.06, wall), (x + 0.12, front - 0.06, wall), (x + 0.12, front + 0.08, wall), (x, front + 0.08, wall)], [(x + 0.055, front, wall + 0.4), (x + 0.065, front, wall + 0.4), (x + 0.065, front + 0.01, wall + 0.4), (x + 0.055, front + 0.01, wall + 0.4)]], m["quoin"])
    rose(k, m, mid, front + 0.004, 1.42, 0.27, "y")
    for dx in (-0.3, -0.09, 0.12):
        arched(k, m, mid + dx, front, 0.68, 0.17, 0.36, "y", "lead_glass", bars=False)
    door(k, mid - 0.16, mid + 0.16, 0.5, "y", front, m["beam"], m, True)
    # Vieringtorentje.
    k.box(mid - 0.13, mid + 0.13, 1.87, 2.13, ridge - 0.12, ridge + 0.3, m["beam"], bevel=0.006)
    spire(k, m, mid, 2.0, 0.17, ridge + 0.3, ridge + 1.15)
    # Westfront met twee torens.
    f0, f1, top = 6.2, 7.36, 2.95
    k.box(f0 + 0.2, f1 - 0.06, 1.1, 2.9, 0.05, 2.3, m["lime"], bevel=0.006)
    k.box(f0 + 0.2, f1 - 0.02, 1.1, 2.9, 2.26, 2.34, m["quoin"])
    for c in (0.95, 3.05):
        ya, yb = c - 0.5, c + 0.5
        stone_walls(k, f0 + 0.16, f1, ya, yb, top, 0, m)
        for z in (0.95, 1.75, top - 0.04):
            k.box(f0 + 0.12, f1 + 0.04, ya - 0.04, yb + 0.04, z, z + 0.055, m["quoin"], bevel=0.005)
        for x in (f0 + 0.16, f1 - 0.1):
            for y in (ya, yb - 0.1):
                k.box(x - 0.025, x + 0.125, y - 0.025, y + 0.125, 0, 1.76, m["quoin"], bevel=0.006)
                k.loft([[(x, y, top), (x + 0.1, y, top), (x + 0.1, y + 0.1, top), (x, y + 0.1, top)], [(x + 0.045, y + 0.045, top + 0.34), (x + 0.055, y + 0.045, top + 0.34), (x + 0.055, y + 0.055, top + 0.34), (x + 0.045, y + 0.055, top + 0.34)]], m["quoin"])
        for off in (0.17, 0.52):
            arched(k, m, f1, ya + off, 1.98, 0.3, 0.78, "x", "char", bars=False)
            arched(k, m, f0 + 0.2 + off, yb, 1.98, 0.3, 0.78, "y", "char", bars=False)
            for i in range(7):
                k.box(f1, f1 + 0.03, ya + off, ya + off + 0.3, 2.02 + i * 0.085, 2.04 + i * 0.085, m["beam"], bevel=0)
                k.box(f0 + 0.2 + off, f0 + 0.5 + off, yb, yb + 0.03, 2.02 + i * 0.085, 2.04 + i * 0.085, m["beam"], bevel=0)
        arched(k, m, f1, c - 0.12, 1.1, 0.24, 0.5, "x", "lead_glass", bars=False)
        arched(k, m, (f0 + f1) / 2 - 0.04, yb, 1.1, 0.24, 0.5, "y", "lead_glass", bars=False)
        arched(k, m, f1, c - 0.13, 0.06, 0.26, 0.56, "x", "beam", bars=False)
        spire(k, m, (f0 + 0.16 + f1) / 2, c, 0.52, top + 0.02, top + 1.35)
    rose(k, m, f1 - 0.06, 2.0, 1.5, 0.33, "x")
    k.loft([[(f1 - 0.1, y, 0.86), (f1 + 0.1, y, 0.86), (f1 + 0.1, y, 0.9), (f1 - 0.1, y, 0.9)] for y in (1.5, 2.5)], m["quoin"])
    for step in range(3):
        arched(k, m, f1 - 0.06 + 0.012 * step, 1.7 + 0.05 * step, 0.05, 0.6 - 0.1 * step, 0.78 - 0.06 * step, "x", ("quoin", "stone", "beam")[step], bars=False)
    for i in range(3):
        k.box(f1, f1 + 0.34 - i * 0.1, 1.45 + i * 0.07, 2.55 - i * 0.07, 0, 0.05 + i * 0.035, m["stone"], bevel=0.004)
    ivy(k, 1.7, 3.45, 0.7, 0.3, 5)
    life(k, 3.62, [("bench", 5.2), ("bench", 1.9)], 5)
    return k


def rose(k, m, x, y, z, r, face):
    """Roosvenster met spaken."""
    out = lambda d: ((x, y - 0.01, z), (x, y + d, z)) if face == "y" else ((x - 0.01, y, z), (x + d, y, z))
    k.tube(*out(0.014), r + 0.045, r + 0.045, m["quoin"], 30)
    k.tube(*out(0.02), r, r, m["lead_glass"], 30)
    for i in range(12):
        c, s = math.cos(math.tau * i / 12), math.sin(math.tau * i / 12)
        for a, b in ((0.18, 1.0),):
            p, q = ((x + r * f * c, y + 0.022, z + r * f * s) if face == "y" else (x + 0.022, y + r * f * c, z + r * f * s) for f in (a, b))
            k.tube(p, q, 0.009, 0.009, m["quoin"], 4)
    k.tube(*out(0.03), r * 0.2, r * 0.2, m["quoin"], 14)


def abbey():
    """Klooster: vier vleugels om een binnentuin, met een kapel (6x6)."""
    k, m = Kit("abbey"), paints()
    lo, hi, deep, wall, ridge = 0.3, 5.6, 1.15, 0.86, 1.5
    k.box(lo + deep, hi - deep, lo + deep, hi - deep, 0, 0.02, m["turf"], bevel=0)
    # Achterste twee vleugels.
    stone_walls(k, lo, hi, lo, lo + deep, wall, 0, m, "cream")
    stone_walls(k, lo, lo + deep, lo, hi, wall, 0, m, "cream")
    tiled(k, lo, hi, lo, lo + deep, wall, ridge, m["slate"], m, 0.05, False)
    across_roof(k, lo, lo + deep, lo + 0.5, hi, wall, ridge, m["slate"], m, 0.05)
    # Kloostergang met bogen langs de tuin.
    c0, c1 = lo + deep, hi - deep
    for i in range(6):
        a = c0 + 0.1 + i * 0.5
        if a + 0.34 < c1:
            arched(k, m, a, c0 + 0.26, 0.04, 0.32, 0.46, "y", "char", bars=False)
            arched(k, m, c0 + 0.26, a, 0.04, 0.32, 0.46, "x", "char", bars=False)
    k.box(c0, c1, c0, c0 + 0.25, 0, 0.56, m["lime"], bevel=0.004)
    k.box(c0, c0 + 0.25, c0, c1, 0, 0.56, m["lime"], bevel=0.004)
    k.poly([(c0, c0, 0.74), (c1, c0, 0.74), (c1, c0 + 0.32, 0.55), (c0, c0 + 0.32, 0.55)], [(0, 1, 2, 3)], m["slate"])
    k.poly([(c0, c0, 0.74), (c0, c1, 0.74), (c0 + 0.32, c1, 0.55), (c0 + 0.32, c0, 0.55)], [(0, 1, 2, 3)], m["slate"])
    # Tuin met paden en een put.
    mid = (c0 + c1) / 2
    k.box(c0 + 0.3, c1, mid - 0.09, mid + 0.09, 0.02, 0.028, m["gravel"], bevel=0)
    k.box(mid - 0.09, mid + 0.09, c0 + 0.3, c1, 0.02, 0.028, m["gravel"], bevel=0)
    k.loft([ring(mid, mid, 0.2, 0), ring(mid, mid, 0.19, 0.2)], m["stone"])
    k.loft([ring(mid, mid, 0.13, 0.19), ring(mid, mid, 0.13, 0.205)], m["char"])
    # Lage voorvleugel met poort: laag genoeg om in de tuin te kijken.
    front = hi - deep + 0.28
    low, crest = 0.56, 0.98
    stone_walls(k, lo + deep, hi, front, hi, low, 0, m, "cream")
    tiled(k, lo + deep - 0.05, hi, front, hi, low, crest, m["slate"], m, 0.05)
    row_of_windows(k, m, (1.7, 2.15, 2.6, 3.9, 4.35), hi, 0.2, 0.15, 0.24, "y")
    k.box(3.0, 3.62, front - 0.05, hi + 0.05, 0, 0.98, m["lime"], bevel=0.006)
    k.loft([[(2.94, y, 0.98), (3.68, y, 0.98), (3.31, y, 1.36)] for y in (front - 0.1, hi + 0.1)], m["slate"])
    arched(k, m, 3.12, hi + 0.05, 0.03, 0.38, 0.66, "y", "beam", bars=False)
    # Kapel in de rechtervleugel, met een klokkenruiter.
    a, b = hi - deep - 0.12, hi
    k.box(a, b, lo + 0.4, 3.4, 0.05, 1.14, m["lime"], bevel=0.006)
    chapel = (a + b) / 2
    k.loft([[(a, y, 1.13), (b, y, 1.13), (chapel, y, 1.96)] for y in (lo + 0.4, 3.4)], m["lime"])
    across_roof(k, a, b, lo + 0.4, 3.4, 1.14, 1.98, m["slate"], m, 0.06, 10)
    stone_walls(k, a + 0.24, hi, 3.41, front - 0.01, low, 0, m, "cream")
    across_roof(k, a + 0.24, hi, 3.42, front + 0.1, low, crest, m["slate"], m, 0.05, 6)
    for y in (0.95, 1.5, 2.05, 2.6):
        arched(k, m, hi, y, 0.3, 0.22, 0.62, "x", "lead_glass", bars=False)
        k.box(hi, hi + 0.13, y - 0.18, y - 0.08, 0, 0.86, m["quoin"], bevel=0.005)
    k.box(hi, hi + 0.13, 3.1, 3.2, 0, 0.86, m["quoin"], bevel=0.005)
    rose(k, m, chapel, 3.41, 1.32, 0.17, "y")
    row_of_windows(k, m, (3.7, 4.15), hi, 0.2, 0.15, 0.24, "x")
    k.box(chapel - 0.13, chapel + 0.13, 0.9, 1.16, 1.86, 2.3, m["lime"], bevel=0.005)
    arched(k, m, chapel - 0.07, 1.16, 2.0, 0.14, 0.24, "y", "char", bars=False)
    arched(k, m, chapel + 0.13, 0.96, 2.0, 0.14, 0.24, "x", "char", bars=False)
    spire(k, m, chapel, 1.03, 0.19, 2.3, 3.0)
    for x in (0.7, 2.6, 4.0):
        chimney(k, x, lo + 0.55, ridge - 0.2, ridge + 0.28, m, 0.08)
    row_of_windows(k, m, (1.7, 2.2, 2.7, 3.2, 3.7), lo + deep, 0.6, 0.13, 0.17, "y")
    row_of_windows(k, m, (0.44, 1.08), hi, 0.52, 0.15, 0.22, "y")
    row_of_windows(k, m, (0.44, 1.08), hi, 0.16, 0.15, 0.22, "y")
    k.loft([[(lo, hi, wall - 0.01), (lo + deep, hi, wall - 0.01), (lo + deep / 2, hi, ridge - 0.02)], [(lo, hi - 0.04, wall - 0.01), (lo + deep, hi - 0.04, wall - 0.01), (lo + deep / 2, hi - 0.04, ridge - 0.02)]], m["cream"])
    rng = random.Random(3)
    shrubs = [(mid + sx * d + rng.uniform(-0.05, 0.05), mid + sy * e + rng.uniform(-0.05, 0.05), 0.08, 0.1) for sx in (-1, 1) for sy in (-1, 1) for d, e in ((0.35, 0.35), (0.35, 0.75), (0.75, 0.35), (0.72, 0.74))]
    k.leaves([(x, y, z, r) for x, y, z, r in shrubs if c0 + 0.35 < x < c1 and c0 + 0.35 < y < c1], 5200, 0.022, leaf_mats("hedge"), 3)
    ivy(k, 4.0, hi, 0.5, 0.4, 6)
    ivy(k, hi, 4.2, 0.5, 0.4, 7, "x")
    return k


def manor():
    """Landhuis met bordes, balkon en hoge leien daken (6x3)."""
    k, m = Kit("manor"), paints()
    x0, x1, y0, y1, wall = 0.5, 5.5, 0.4, 2.1, 1.16
    stone_walls(k, x0, x1, y0, y1, wall, 0, m)
    for z in (0.58, wall - 0.05):
        k.box(x0 - 0.04, x1 + 0.04, y0 - 0.04, y1 + 0.04, z, z + 0.05, m["quoin"], bevel=0.005)
    hipped(k, x0, x1, y0, y1, wall, 1.96, 0.6, m["slate"], 0.08, 11)
    # Hoekpaviljoens met een eigen, steiler dak.
    for a, b in ((0.3, 1.45), (4.55, 5.7)):
        stone_walls(k, a, b, 0.32, 2.32, wall + 0.08, 0, m)
        k.box(a - 0.05, b + 0.05, 0.27, 2.37, wall + 0.02, wall + 0.1, m["quoin"], bevel=0.005)
        hipped(k, a, b, 0.32, 2.32, wall + 0.09, 2.2, 0.42, m["slate"], 0.07, 12)
        row_of_windows(k, m, (a + 0.2, a + 0.72), 2.32, 0.14, 0.22, 0.36, "y", m["white"])
        row_of_windows(k, m, (a + 0.2, a + 0.72), 2.32, 0.7, 0.22, 0.34, "y", m["white"])
        dormer(k, m, (a + b) / 2, 2.34, wall + 0.14, m["slate"])
    row_of_windows(k, m, (0.55, 1.05, 1.6), 5.7, 0.14, 0.22, 0.36, "x", m["white"])
    row_of_windows(k, m, (0.55, 1.05, 1.6), 5.7, 0.7, 0.22, 0.34, "x", m["white"])
    # Middenrisaliet met fronton.
    a, b, front = 2.34, 3.66, 2.24
    k.box(a, b, y1 - 0.2, front, 0, wall + 0.14, m["quoin"], bevel=0.006)
    k.loft([[(a - 0.05, y, wall + 0.12), (b + 0.05, y, wall + 0.12), (3.0, y, wall + 0.56)] for y in (y1 - 0.5, front + 0.03)], m["quoin"])
    for side in (a - 0.12, b + 0.12):
        k.poly([(3.0, y1 - 1.0, wall + 0.61), (3.0, front + 0.08, wall + 0.61), (side, front + 0.08, wall + 0.1), (side, y1 - 1.0, wall + 0.1)], [(0, 1, 2, 3)], m["slate"])
    k.tube((3.0, front + 0.02, wall + 0.28), (3.0, front + 0.045, wall + 0.28), 0.1, 0.1, m["stone"], 20)
    for x in (2.46, 3.3):
        arched(k, m, x, front, 0.16, 0.24, 0.42)
        row_of_windows(k, m, (x,), front, 0.72, 0.24, 0.36, "y")
    arched(k, m, 2.86, front, 0.72, 0.28, 0.42)
    door(k, 2.84, 3.16, 0.52, "y", front, m["green"], m, True)
    k.box(2.7, 3.3, front, front + 0.2, 0.62, 0.66, m["stone"], bevel=0.005)
    for i in range(10):
        k.tube((2.73 + i * 0.06, front + 0.18, 0.66), (2.73 + i * 0.06, front + 0.18, 0.82), 0.007, 0.007, m["char"], 4)
    k.tube((2.7, front + 0.18, 0.82), (3.3, front + 0.18, 0.82), 0.01, 0.01, m["char"], 4)
    for x in (2.72, 3.28):
        k.tube((x, front + 0.17, 0.08), (x, front + 0.17, 0.63), 0.03, 0.026, m["quoin"], 12)
    for i in range(4):
        k.box(2.62 - i * 0.05, 3.38 + i * 0.05, front, front + 0.24 + i * 0.08, 0, 0.12 - i * 0.03, m["stone"], bevel=0.004)
    for x in (1.68, 2.04, 3.78, 4.14):
        row_of_windows(k, m, (x,), y1, 0.14, 0.2, 0.36, "y", m["white"])
        row_of_windows(k, m, (x,), y1, 0.7, 0.2, 0.34, "y", m["white"])
    for x in (1.86, 4.12):
        dormer(k, m, x, y1 + 0.02, wall + 0.1, m["slate"])
    for x, y in ((0.88, 0.9), (2.1, 1.25), (3.9, 1.25), (5.12, 0.9)):
        chimney(k, x, y, 1.6, 2.4, m, 0.1)
    # Grindpad en stenen vazen.
    k.box(0.4, 5.6, 2.42, 2.92, 0, 0.012, m["gravel"], bevel=0)
    for x in (2.2, 3.8):
        k.box(x - 0.07, x + 0.07, 2.66, 2.8, 0, 0.16, m["quoin"], bevel=0.005)
        k.tube((x, 2.73, 0.16), (x, 2.73, 0.28), 0.03, 0.075, m["quoin"], 12)
        k.leaves([(x, 2.73, 0.33, 0.08)], 160, 0.022, leaf_mats("hedge"), int(x * 9))
    ivy(k, 1.5, y1, 1.0, 0.34, 6)
    ivy(k, 5.7, 0.6, 1.1, 0.4, 9, "x")
    return k


def fort():
    """Oud vestingwerk: lage, dikke muren met hoekbastions, begroeide wallen en een kazerne op het plein (7x7)."""
    k, m = Kit("fort"), paints()
    size, high = 7.0, 0.92
    lo, hi, tip = 0.95, size - 0.95, 0.12
    # Plattegrond: een vierkant met vier pijlvormige bastions, met de klok mee.
    def outline(grow, z):
        def corner(cx, cy, sx, sy):
            p, neck, side = tip + grow, lo + grow * 0.6, 1.95 + grow * 0.4
            shoulder = 1.75
            pts = [(p, p), (shoulder, neck - 0.42 + grow * 0.1), (side, lo + grow)]
            back = [(q, r) for r, q in pts[1:]][::-1]
            line = back + pts
            return [(a if sx > 0 else size - a, b if sy > 0 else size - b, z) for a, b in line]
        one = corner(0, 0, 1, 1)
        two = corner(0, 0, -1, 1)[::-1]
        three = corner(0, 0, -1, -1)
        four = corner(0, 0, 1, -1)[::-1]
        return one + two + three + four
    k.loft([outline(0.0, 0.0), outline(0.1, high - 0.12)], m["old"])
    k.loft([outline(0.06, high - 0.14), outline(0.06, high - 0.07)], m["quoin"])
    k.loft([outline(0.12, high - 0.07), outline(0.14, high)], m["old"])
    k.loft([outline(0.2, high - 0.01), outline(0.34, high + 0.13)], m["turf"])
    # Binnenplein, verdiept in de wal: het vlak ligt lager, dus de achterwanden zijn te zien.
    a, b, floor = 2.05, 4.95, high + 0.135
    k.box(a, b, a, b, high, floor, m["gravel"], bevel=0)
    for w in ((a - 0.08, b + 0.08, a - 0.08, a), (a - 0.08, a, a, b), (a - 0.08, b + 0.08, b, b + 0.08), (b, b + 0.08, a, b)):
        k.box(*w, high, floor + 0.09, m["quoin"], bevel=0.006)
    # Kazerne en kruithuis.
    def lifted(z0, build):
        start = len(k.objects)
        build()
        for obj in k.objects[start:]:
            obj.location.z += z0
    def barrack():
        stone_walls(k, 2.2, 4.6, 2.2, 3.0, 0.62, 1.04, m)
        tiled(k, 2.2, 4.6, 2.2, 3.0, 0.62, 1.04, m["red"], m, 0.05, False)
        row_of_windows(k, m, (2.36, 2.76, 3.6, 4.0, 4.32), 3.0, 0.2, 0.16, 0.24, "y")
        door(k, 3.18, 3.4, 0.44, "y", 3.0, m["green"], m)
        row_of_windows(k, m, (2.5,), 4.6, 0.2, 0.16, 0.24, "x")
        for x in (2.7, 4.0):
            chimney(k, x, 2.6, 0.9, 1.22, m, 0.07)
        k.box(2.25, 2.95, 3.5, 4.5, 0, 0.36, m["lime"], bevel=0.006)
        across_roof(k, 2.25, 2.95, 3.5, 4.5, 0.36, 0.72, m["slate"], m, 0.05, 5)
    lifted(floor, barrack)
    # Kanonnen op de bastions en sandwich van schietgaten.
    for cx, cy, turn in ((0.95, 0.95, 3.9), (6.05, 0.95, -0.8), (0.95, 6.05, 2.36), (6.05, 6.05, 0.78)):
        cannon(k, m, cx, cy, high + 0.13, turn)
    for i in range(5):
        p = 2.3 + i * 0.6
        for w in ((p, p + 0.2, hi - 0.22, hi - 0.03), (hi - 0.22, hi - 0.03, p, p + 0.2)):
            k.box(*w, high + 0.02, high + 0.22, m["old"], bevel=0.008)
    # Poort aan de voorkant met een brug over de droge gracht.
    face = hi + 0.0
    k.box(3.0, 4.0, hi - 0.5, face + 0.12, 0, high + 0.34, m["quoin"], bevel=0.01)
    k.loft([[(2.94, y, high + 0.34), (4.06, y, high + 0.34), (3.5, y, high + 0.66)] for y in (hi - 0.54, face + 0.16)], m["quoin"])
    arched(k, m, 3.26, face + 0.12, 0.03, 0.48, 0.78, "y", "beam", bars=False)
    for x in (3.1, 3.82):
        k.box(x, x + 0.08, face + 0.11, face + 0.17, 0, high + 0.3, m["old"], bevel=0.004)
    k.box(3.3, 3.7, face + 0.12, face + 0.135, high + 0.0, high + 0.22, m["stone"], bevel=0.004)
    k.box(3.16, 3.84, face + 0.1, size - 0.04, 0, 0.03, m["timber"], bevel=0.004)
    # Vlaggenmast, begroeiing langs de voet en losse stenen in de muur.
    k.tube((3.9, 4.2, floor), (3.9, 4.2, floor + 1.5), 0.02, 0.012, m["white"], 7)
    rng, bushes = random.Random(5), []
    for x, y, _ in outline(-0.12, 0)[8:]:
        for _ in range(2):
            bushes.append((x + rng.uniform(-0.16, 0.16), y + rng.uniform(-0.1, 0.1), 0.05, rng.uniform(0.06, 0.12)))
    bushes += [(rng.uniform(1.3, 5.7), rng.choice((1.4, 5.5)), high + 0.14, 0.07) for _ in range(16)]
    k.leaves([q for q in bushes if q[0] < size - 0.1 and q[1] < size - 0.1], 5200, 0.024, leaf_mats("hedge"), 5)
    for _ in range(80):
        p, z = rng.uniform(2.1, 4.9), rng.uniform(0.1, 0.72)
        if rng.random() < 0.5:
            if not 2.95 < p < 4.1:
                k.box(p, p + 0.13, hi - 0.1, hi - 0.012 - z * 0.1, z, z + 0.06, m[rng.choice(("quoin", "lime"))], bevel=0.004)
        else:
            k.box(hi - 0.1, hi - 0.012 - z * 0.1, p, p + 0.13, z, z + 0.06, m[rng.choice(("quoin", "lime"))], bevel=0.004)
    return k


def cannon(k, m, x, y, z, turn):
    """Oud vestinggeschut op een houten affuit."""
    c, s = math.cos(turn), math.sin(turn)
    at = lambda a, b, h: (x + a * c - b * s, y + a * s + b * c, z + h)
    k.tube(at(-0.26, 0, 0.15), at(0.34, 0, 0.21), 0.055, 0.034, m["bronze"], 12)
    for b in (-0.08, 0.08):
        k.tube(at(-0.3, b, 0.05), at(0.12, b, 0.15), 0.028, 0.028, m["beam"], 5)
        k.tube(at(0.06, b * 1.2, 0.08), at(0.06, b * 1.7, 0.08), 0.085, 0.085, m["beam"], 14)
    for i in range(6):
        k.ball(at(-0.3 + 0.05 * (i % 3), 0.24 + 0.05 * (i // 3), 0.03), 0.028, m["char"], 1, 1)


def market_hall():
    """Oude markthal: een groot leien dak op eiken stijlen, met kramen eronder (5x3)."""
    k, m = Kit("market_hall"), paints()
    x0, x1, y0, y1, wall, ridge = 0.35, 4.6, 0.45, 2.5, 0.78, 1.86
    k.box(x0 - 0.2, x1 + 0.2, y0 - 0.2, y1 + 0.2, 0, 0.06, m["stone"], bevel=0.01)
    columns = [x0 + 0.05 + i * (x1 - x0 - 0.1) / 6 for i in range(7)]
    for x in columns:
        for y in (y0 + 0.05, y1 - 0.05):
            k.box(x - 0.075, x + 0.075, y - 0.075, y + 0.075, 0.05, 0.2, m["quoin"], bevel=0.008)
            k.box(x - 0.045, x + 0.045, y - 0.045, y + 0.045, 0.2, wall, m["beam"], bevel=0.006)
            for s in (-1, 1):
                if x0 < x + s * 0.3 < x1:
                    k.tube((x, y, 0.5), (x + s * 0.24, y, wall - 0.02), 0.024, 0.024, m["beam"], 5)
    for y in (y0 + 0.05, y1 - 0.05):
        k.box(x0, x1, y - 0.045, y + 0.045, wall - 0.06, wall + 0.02, m["beam"], bevel=0.005)
    for y in (y0 + 0.7, y1 - 0.7):
        k.box(x1 - 0.1, x1 - 0.01, y - 0.045, y + 0.045, 0.05, wall, m["beam"], bevel=0.005)
    hipped(k, x0, x1, y0, y1, wall, ridge, 0.8, m["slate"], 0.17, 15)
    k.box(2.3, 2.66, 1.3, 1.66, ridge - 0.12, ridge + 0.26, m["beam"], bevel=0.006)
    k.tube((2.48, 1.66, ridge + 0.12), (2.48, 1.675, ridge + 0.12), 0.08, 0.08, m["white"], 18)
    spire(k, m, 2.48, 1.48, 0.25, ridge + 0.26, ridge + 0.72)
    # Kisten, manden en tafels in de schaduw.
    rng = random.Random(8)
    for i, x in enumerate((0.6, 1.3, 2.0, 2.75, 3.45, 4.05)):
        table(k, m, rng, x, y1 - 0.42, 0.06)
    return k


GOODS = ((186, 60, 44), (196, 146, 58), (104, 134, 62), (206, 182, 118), (142, 84, 50))


def table(k, m, rng, x, y, z, w=0.46):
    k.box(x, x + w, y, y + 0.22, z + 0.17, z + 0.2, m["timber"], bevel=0.003)
    for a in (x + 0.02, x + w - 0.05):
        for b in (y + 0.01, y + 0.18):
            k.box(a, a + 0.03, b, b + 0.03, z, z + 0.17, m["timber"], bevel=0)
    for i in range(3):
        tone = GOODS[rng.randrange(len(GOODS))]
        mat = material(f"goods_{tone[0]}", tone, tuple(round(c * 0.8) for c in tone), scale=14, dirt=0.3)
        a = x + 0.02 + i * w / 3
        k.box(a, a + w / 3 - 0.03, y + 0.02, y + 0.2, z + 0.2, z + 0.245, m["deck"], bevel=0.002)
        for _ in range(12):
            k.ball((a + rng.uniform(0.02, w / 3 - 0.05), y + rng.uniform(0.04, 0.18), z + 0.25), 0.02, mat, 1, 1)


def market_stall(style=0):
    """Marktkraam met een gestreept zeil (2x1)."""
    k, m = Kit("market_stall"), paints()
    rng = random.Random(style + 2)
    stripe = m[("awning", "blue", "green")[style]]
    for i, x in enumerate((0.2, 1.08)):
        table(k, m, rng, x, 0.42, 0.0, 0.7)
        for a in (x, x + 0.7):
            k.tube((a, 0.28, 0), (a, 0.28, 0.66), 0.014, 0.014, m["timber"], 6)
            k.tube((a, 0.82, 0), (a, 0.82, 0.52), 0.014, 0.014, m["timber"], 6)
        for j in range(8):
            a = x - 0.04 + j * 0.0975
            k.poly([(a, 0.22, 0.68), (a + 0.0975, 0.22, 0.68), (a + 0.0975, 0.9, 0.5), (a, 0.9, 0.5)], [(0, 1, 2, 3)], stripe if (j + i) % 2 else m["sheet_white"])
            k.poly([(a, 0.9, 0.5), (a + 0.0975, 0.9, 0.5), (a + 0.0975, 0.905, 0.44), (a, 0.905, 0.44)], [(0, 1, 2, 3)], stripe if (j + i) % 2 else m["sheet_white"])
    for x in (0.95, 1.86):
        k.box(x - 0.08, x + 0.08, 0.66, 0.82, 0, 0.12, m["timber"], bevel=0.005)
    return k


def fountain():
    """Stenen fontein in het park (2x2)."""
    k, m = Kit("fountain"), paints()
    k.loft([ring(1, 1, 0.82, 0, 32), ring(1, 1, 0.8, 0.05, 32)], m["gravel"])
    k.loft([ring(1, 1, 0.66, 0.02, 32), ring(1, 1, 0.68, 0.2, 32)], m["quoin"])
    k.loft([ring(1, 1, 0.58, 0.18, 32), ring(1, 1, 0.58, 0.205, 32)], m["canal"])
    for lo, hi, r0, r1 in ((0.2, 0.52, 0.1, 0.07), (0.52, 0.6, 0.07, 0.3), (0.6, 0.86, 0.06, 0.045), (0.86, 0.91, 0.045, 0.16)):
        k.tube((1, 1, lo), (1, 1, hi), r0, r1, m["quoin"], 18)
    k.tube((1, 1, 0.6), (1, 1, 0.612), 0.27, 0.27, m["canal"], 18)
    k.ball((1, 1, 0.96), 0.06, m["quoin"], 1, 2)
    return k


def parterre():
    """Geschoren hagen in een patroon, met een bol in het midden (3x3)."""
    k, m = Kit("parterre"), paints()
    c, blobs = 1.5, []
    k.box(0.12, 2.88, 0.12, 2.88, 0, 0.012, m["gravel"], bevel=0)
    def hedge(xa, ya, xb, yb):
        n = max(1, round(math.dist((xa, ya), (xb, yb)) / 0.07))
        for i in range(n + 1):
            blobs.append((xa + (xb - xa) * i / n, ya + (yb - ya) * i / n, 0.07, 0.075))
    for sx in (0, 1):
        for sy in (0, 1):
            x0, x1 = (0.25, 1.28) if sx == 0 else (1.72, 2.75)
            y0, y1 = (0.25, 1.28) if sy == 0 else (1.72, 2.75)
            for line in ((x0, y0, x1, y0), (x0, y1, x1, y1), (x0, y0, x0, y1), (x1, y0, x1, y1), (x0, y0, x1, y1), (x0, y1, x1, y0)):
                hedge(*line)
            blobs.append(((x0 + x1) / 2, (y0 + y1) / 2, 0.2, 0.17))
    blobs += [(c, c, 0.14, 0.2), (c, c, 0.4, 0.15), (c, c, 0.58, 0.09)]
    k.leaves(blobs, 26000, 0.017, leaf_mats("hedge")[:3], 4)
    return k


def grave(k, m, rng, x, y):
    """Eén graf: zerk, kruis of kleine obelisk, licht scheefgezakt."""
    lean, kind = rng.uniform(-0.03, 0.03), rng.random()
    mat = m[rng.choice(("quoin", "stone", "lime"))]
    k.box(x - 0.09, x + 0.09, y, y + 0.44, 0, 0.03, m[rng.choice(("stone", "gravel", "turf"))], bevel=0.005)
    if kind < 0.5:
        n = 8
        top = [(x - 0.09 * math.cos(math.pi * i / n), 0.2 + 0.09 * math.sin(math.pi * i / n)) for i in range(n + 1)]
        shape = [(x - 0.09, 0), *top, (x + 0.09, 0)]
        k.loft([[(a + lean * b * 4, q, b) for a, b in shape] for q in (y - 0.045, y)], mat)
    elif kind < 0.88:
        k.box(x - 0.06, x + 0.06, y - 0.05, y + 0.03, 0, 0.06, m["stone"], bevel=0.004)
        k.box(x - 0.022 + lean, x + 0.022 + lean, y - 0.03, y + 0.01, 0.05, 0.36, mat, bevel=0.004)
        k.box(x - 0.09 + lean, x + 0.09 + lean, y - 0.03, y + 0.01, 0.22, 0.264, mat, bevel=0.004)
    else:
        k.box(x - 0.08, x + 0.08, y - 0.1, y + 0.06, 0, 0.1, mat, bevel=0.005)
        k.loft([[(x + a * w, y - 0.02 + b * w, z) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for w, z in ((0.05, 0.1), (0.034, 0.42), (0.002, 0.48))], mat)


def graves(seed=1):
    """Vak met zes oude graven (2x2)."""
    k, m, rng = Kit("graves"), paints(), random.Random(seed)
    for row in range(2):
        for i in range(3):
            if rng.random() > 0.03:
                grave(k, m, rng, 0.36 + i * 0.62 + rng.uniform(-0.05, 0.05), 0.3 + row * 0.92 + rng.uniform(-0.05, 0.05))
    weeds = [(rng.uniform(0.15, 1.85), rng.uniform(0.15, 1.85), 0.02, 0.05) for _ in range(12)]
    k.leaves(weeds, 900, 0.02, leaf_mats("hedge"), seed)
    return k


def crypt():
    """Grafkapel op het kerkhof (1x2)."""
    k, m = Kit("crypt"), paints()
    stone_walls(k, 0.14, 0.86, 0.3, 1.4, 0.66, 0, m)
    k.loft([[(0.08, y, 0.64), (0.92, y, 0.64), (0.5, y, 1.02)] for y in (0.24, 1.46)], m["quoin"])
    across_roof(k, 0.12, 0.88, 0.26, 1.42, 0.68, 1.06, m["slate"], m, 0.03, 5)
    arched(k, m, 0.36, 1.4, 0.05, 0.28, 0.46, "y", "char", bars=False)
    arched(k, m, 0.86, 0.72, 0.24, 0.18, 0.3, "x", "lead_glass", bars=False)
    k.box(0.28, 0.72, 1.4, 1.56, 0, 0.05, m["stone"], bevel=0.005)
    k.box(0.48, 0.52, 1.4, 1.44, 1.04, 1.3, m["quoin"], bevel=0.003)
    k.box(0.41, 0.59, 1.4, 1.44, 1.17, 1.21, m["quoin"], bevel=0.003)
    ivy(k, 0.86, 0.5, 0.6, 0.3, 3, "x")
    return k
