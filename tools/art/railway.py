"""Spoorlijn: locomotieven, wagons, rails en alles rond het station.

Treinen zijn in meters gemodelleerd met de neus richting +x en staan in hun
voetafdruk van één cel breed. De rest is in cellen vanaf de achterste hoek.
"""
import math
import random

from countryside import chimney, door, tiled
from homestead import firewood_side, ivy, life
from normandy import dormer, mats, row_of_windows, stone_walls
from scenery import leaf_mats
from studio import Kit, P, material
from vehicles import star

METERS = 0.178
LOCOMOTIVE, WAGON = 5, 3  # lengte in cellen


def paints(side="de"):
    return {
        "black": material(f"{side}_loco", *(((46, 47, 50), (34, 35, 38)) if side == "de" else ((74, 80, 66), (56, 62, 50))), scale=1.6, wear=0.35, dirt=0.7, roughness=0.55, chips=0.5, streaks=0.5, streak_scale=2.5, dust=0.28),
        "red": material("wheel_red", (150, 48, 38), (104, 38, 32), scale=4, dirt=0.8, chips=0.4),
        "steel": material("rod", (150, 150, 146), metallic=0.8, roughness=0.3, dirt=0.3),
        "dark": material("under", (40, 38, 36), dirt=0.7),
        "glass": material("lamp", (240, 226, 180), roughness=0.2, dirt=0),
        "window": material("glass_dark", (44, 54, 62), roughness=0.1, dirt=0.1, bump=0),
        "coal": material("coal", (34, 33, 34), (22, 22, 24), scale=9, bump=1.0, bump_scale=9, dirt=0),
        "white": material("rail_white", (222, 220, 206), dirt=0.3),
        "brown": material("wagon_brown", (118, 64, 46), (92, 50, 38), scale=1.4, wear=0.3, dirt=0.8, chips=0.6, streaks=0.6, streak_scale=3.0, dust=0.3),
        "grey": material("wagon_grey", (112, 114, 112), (90, 92, 92), scale=1.4, wear=0.3, dirt=0.8, chips=0.6, streaks=0.6, streak_scale=3.0, dust=0.3),
        "plank": material("wagon_floor", (128, 98, 64), (98, 74, 48), scale=6, dirt=0.6),
        "canvas": material("tarp", (108, 108, 80), (86, 88, 64), scale=2, dirt=0.5, bump=0.5, bump_scale=8),
        "brass": material("brass", (176, 138, 66), metallic=0.8, roughness=0.35),
        "roof": material("wagon_roof", (98, 100, 98), (74, 76, 76), scale=1.1, contrast=0.8, dirt=0.8, chips=0.4, dust=0.4, mud=None),
        "rust": material("rail_rust", (128, 80, 52), (84, 58, 44), scale=5, contrast=0.8, dirt=0.6),
        "crate": material("crate_wood", (156, 124, 82), (122, 94, 60), scale=5, contrast=0.8, dirt=0.7, chips=0.4, dust=0.2),
        "crate2": material("crate_green", (98, 104, 66), (76, 82, 52), scale=4, contrast=0.7, dirt=0.7, chips=0.5, dust=0.25),
        "rope": material("rope", (178, 160, 120), scale=12, dirt=0.5),
        "leaf": material("camo_leaf", (86, 104, 44), (62, 80, 32), scale=9, dirt=0.3),
        "leaf2": material("camo_leaf2", (116, 120, 58), (88, 96, 44), scale=9, dirt=0.3),
        "sand": material("sandbag", (170, 152, 112), (138, 120, 84), scale=4, bump=0.8, dirt=0.6),
        "shadow": material("gap", (18, 17, 16), dirt=0, bump=0),
    }


def rivets(k, m, start, end, count, radius=0.035, mat="black"):
    for i in range(count):
        t = i / max(1, count - 1)
        k.ball(tuple(a + (b - a) * t for a, b in zip(start, end)), radius, m[mat], 0.8, 1)


def ladder(k, m, x, y, z0, z1, width=0.4, mat="dark"):
    """Laddertje langs de zijkant."""
    for s in (-1, 1):
        k.tube((x + s * width / 2, y, z0), (x + s * width / 2, y, z1), 0.026, 0.026, m[mat], 6)
    n = max(2, int((z1 - z0) / 0.3))
    for i in range(n):
        z = z0 + (i + 0.5) * (z1 - z0) / n
        k.tube((x - width / 2, y, z), (x + width / 2, y, z), 0.022, 0.022, m[mat], 5)


def pipe(k, m, points, radius=0.035, mat="steel"):
    for a, b in zip(points, points[1:]):
        k.tube(a, b, radius, radius, m[mat], 8)
        k.ball(b, radius * 1.05, m[mat], 1, 2)


def big_crate(k, m, x0, x1, y0, y1, z, h, mat="crate"):
    """Kist van losse planken met klampen, hoeken en een sjabloon."""
    k.box(x0 + 0.03, x1 - 0.03, y0 + 0.03, y1 - 0.03, z, z + h - 0.02, m["shadow"], bevel=0)
    n = max(3, round(h / 0.24))
    for i in range(n):
        a = z + i * h / n
        k.box(x0, x1, y0, y1, a + 0.012, a + h / n - 0.012, m[mat], bevel=0.012)
    boards = max(3, round((y1 - y0) / 0.26))
    for i in range(boards):
        a = y0 + i * (y1 - y0) / boards
        k.box(x0 - 0.01, x1 + 0.01, a + 0.012, a + (y1 - y0) / boards - 0.012, z + h - 0.03, z + h + 0.015, m[mat], bevel=0.01)
    for x in (x0 + 0.12, x1 - 0.24):
        k.box(x, x + 0.13, y0 - 0.04, y1 + 0.04, z, z + h + 0.05, m[mat], bevel=0.012)
    for x in (x0, x1):
        for y in (y0, y1):
            k.box(x - 0.045, x + 0.045, y - 0.045, y + 0.045, z, z + h + 0.03, m["dark"], bevel=0.01)


def tarpaulin(k, m, x0, x1, half, z, h, seed=1):
    """Dekzeil over lading, met plooien en touwen."""
    rng, rings = random.Random(seed), []
    bumps = [(rng.uniform(x0, x1), rng.uniform(-0.6, 0.6), rng.uniform(0.6, 1.0)) for _ in range(5)]
    for i in range(25):
        x = x0 + (x1 - x0) * i / 24
        end = min(1.0, 5 * min(i, 24 - i) / 24 + 0.35)
        ring = []
        for j in range(21):
            t = math.pi * j / 20
            y = -math.cos(t) * half * (1 + 0.03 * math.sin(i * 2.1 + j))
            lift = max(0.55, *(b * math.exp(-((x - a) ** 2 + (y - c) ** 2) * 1.4) for a, c, b in bumps))
            ring.append((x, y, z + h * end * lift * min(1.0, math.sin(t) * 2.4) + 0.03 * math.sin(i * 1.7 + j * 1.3) * math.sin(t)))
        rings.append(ring)
    k.loft(rings, m["canvas"], smooth=True)
    for i in (5, 10, 15, 20):
        for a, b in zip(rings[i], rings[i][1:]):
            k.tube((a[0], a[1], a[2] + 0.02), (b[0], b[1], b[2] + 0.02), 0.03, 0.03, m["rope"], 5)


def wheel(k, m, x, side, radius, spokes=0, rim="red"):
    y0, y1 = side * 0.66, side * 0.82
    k.tube((x, y0, radius), (x, y1, radius), radius, radius, m["dark"], 28, bevel=0.02)
    k.tube((x, y1, radius), (x, y1 + side * 0.03, radius), radius * 0.86, radius * 0.84, m[rim], 28)
    k.tube((x, y1 + side * 0.02, radius), (x, y1 + side * 0.09, radius), radius * 0.24, radius * 0.2, m[rim], 14)
    for i in range(spokes):
        t = i * 2 * math.pi / spokes
        k.tube((x, y1 + side * 0.04, radius), (x + radius * 0.8 * math.cos(t), y1 + side * 0.04, radius + radius * 0.8 * math.sin(t)), 0.05, 0.04, m["dark"], 5)


def underframe(k, m, half, axles, body):
    """Onderstel met buffers en koppeling."""
    k.box(-half, half, -0.95, 0.95, 0.95, 1.2, m["dark"], bevel=0.02)
    for x in axles:
        for side in (-1, 1):
            wheel(k, m, x, side, 0.48, 0, "dark")
            k.box(x - 0.24, x + 0.24, side * 0.96 - 0.07, side * 0.96 + 0.07, 0.36, 0.95, m["dark"], bevel=0.03)
            k.tube((x - 0.55, side * 0.98, 0.86), (x + 0.55, side * 0.98, 0.86), 0.07, 0.07, m["dark"], 8)
    # Luchtketel, remstangen en veren.
    k.tube((-1.6, 0.55, 0.72), (0.2, 0.55, 0.72), 0.26, 0.26, m["dark"], 14, bevel=0.04)
    k.tube((-half + 1, -0.6, 0.7), (half - 1, -0.6, 0.7), 0.04, 0.04, m["rust"], 6)
    for x in axles:
        for side in (-1, 1):
            for i in range(3):
                k.box(x - 0.5 + i * 0.12, x + 0.5 - i * 0.12, side * 1.0 - 0.06, side * 1.0 + 0.06, 0.9 - i * 0.05, 0.94 - i * 0.05, m["steel"], bevel=0.006)
    for end in (-1, 1):
        k.tube((end * half, 0, 1.0), (end * (half + 0.3), 0, 0.85), 0.06, 0.06, m["steel"], 8)
        for side in (-1, 1):
            k.tube((end * half, side * 0.75, 1.08), (end * (half + 0.42), side * 0.75, 1.08), 0.09, 0.09, m["dark"], 10)
            k.tube((end * (half + 0.4), side * 0.75, 1.08), (end * (half + 0.47), side * 0.75, 1.08), 0.25, 0.25, m["dark"], 18)


def place(k, cells):
    k.root.location = P(cells / 2, 0.5)
    return k


def locomotive(side="de"):
    k, m = Kit("loco", METERS), paints(side)
    rim = "red" if side == "de" else "dark"
    # Zwaartepunt van loc met tender ligt op 0; de tender begint bij -4.6.
    k.box(-4.2, 12.9, -0.62, 0.62, 0.75, 1.25, m["red" if side == "de" else "dark"], bevel=0.03)
    for x in (0.3, 2.15, 4.0, 5.85, 7.7):
        for s in (-1, 1):
            wheel(k, m, x, s, 0.72, 10, rim)
    for s in (-1, 1):
        wheel(k, m, 10.6, s, 0.45, 6, rim)
        k.tube((10.0, s * 0.98, 1.12), (11.7, s * 0.98, 1.12), 0.42, 0.42, m["black"], 20, bevel=0.03)
        k.tube((0.3, s * 0.95, 0.5), (7.7, s * 0.95, 0.5), 0.075, 0.075, m["steel"], 8)
        k.tube((4.0, s * 1.02, 0.52), (10.1, s * 1.0, 1.1), 0.07, 0.07, m["steel"], 8)
        k.box(-1.2, 12.2, s * 1.18 - 0.28, s * 1.18 + 0.28, 1.74, 1.8, m["black"], bevel=0.01)  # loopplank
        k.box(9.6, 12.1, s * 1.36 - 0.03, s * 1.36 + 0.03, 1.8, 3.05, m["black"], bevel=0.02)  # windleiplaat
        k.tube((-0.9, s * 0.98, 2.62), (11.8, s * 0.98, 2.62), 0.035, 0.035, m["steel"], 6)
        k.box(12.8, 13.0, s * 0.95 - 0.35, s * 0.95 + 0.35, 0.95, 1.35, m["red"], bevel=0.02)
        k.tube((12.9, s * 0.8, 1.15), (13.4, s * 0.8, 1.15), 0.1, 0.1, m["dark"], 10)
        k.tube((13.38, s * 0.8, 1.15), (13.46, s * 0.8, 1.15), 0.27, 0.27, m["dark"], 18)
        k.tube((12.75, s * 0.85, 1.72), (12.98, s * 0.85, 1.72), 0.17, 0.17, m["glass"], 14)
    k.box(12.5, 13.0, -1.3, 1.3, 1.3, 1.44, m["black"], bevel=0.02)
    # Ketel, rookkast, domes en schoorsteen.
    k.tube((-0.6, 0, 2.55), (9.3, 0, 2.55), 0.9, 0.9, m["black"], 30)
    k.tube((9.3, 0, 2.55), (12.2, 0, 2.55), 0.94, 0.94, m["black"], 30, bevel=0.05)
    k.ball((12.2, 0, 2.55), 0.78, m["black"], 0.9, 3)
    k.tube((12.75, 0, 2.55), (12.98, 0, 2.55), 0.12, 0.12, m["steel"], 12)
    k.tube((12.35, 0, 3.55), (12.6, 0, 3.55), 0.17, 0.17, m["glass"], 14)
    for x in (1.0, 2.8, 4.6, 6.4, 8.2):
        k.tube((x, 0, 2.55), (x + 0.1, 0, 2.55), 0.925, 0.925, m["steel" if side == "de" else "black"], 30)
    k.tube((11.1, 0, 3.4), (11.1, 0, 3.95), 0.3, 0.34, m["black"], 20, bevel=0.03)
    for x, r in ((8.4, 0.42), (5.6, 0.46), (3.0, 0.34)):
        k.tube((x, 0, 3.2), (x, 0, 3.72), r, r * 0.9, m["black"], 18, bevel=0.06)
    # Machinistenhuis.
    k.box(-3.1, -0.6, -1.35, 1.35, 1.5, 3.35, m["black"], bevel=0.03)
    k.loft([[(x, 1.45 * math.cos(math.pi * i / 12), 3.3 + 0.6 * math.sin(math.pi * i / 12)) for i in range(13)] for x in (-3.35, -0.45)], m["black"], smooth=True)
    for s in (-1, 1):
        k.box(-2.5, -1.3, s * 1.36 - 0.012, s * 1.36 + 0.012, 2.45, 3.1, m["window"], bevel=0.005)
        if side == "us":
            star(k, m, (-1.9, s * 1.38, 1.98), 0.36, "y")
        else:
            k.box(-2.2, -1.6, s * 1.365 - 0.01, s * 1.365 + 0.01, 1.9, 2.1, m["brass"], bevel=0.005)
    # Tender met kolen.
    k.box(-13.3, -4.4, -1.0, 1.0, 1.0, 1.3, m["dark"], bevel=0.02)
    for x in (-5.8, -7.6, -10.1, -11.9):
        for s in (-1, 1):
            wheel(k, m, x, s, 0.48, 8, rim)
            k.box(x - 0.3, x + 0.3, s * 0.98 - 0.08, s * 0.98 + 0.08, 0.35, 0.95, m["dark"], bevel=0.03)
    ring = lambda x: [(x, 1.36 * math.cos(t), 2.25 + 0.98 * math.sin(t)) for t in (math.pi * (0.0 - i / 14) for i in range(15))]
    k.loft([ring(-13.2) + [(-13.2, -1.36, 2.95), (-13.2, 1.36, 2.95)], ring(-4.7) + [(-4.7, -1.36, 2.95), (-4.7, 1.36, 2.95)]], m["black"], bevel=0.02)
    k.box(-13.2, -10.6, -1.3, 1.3, 2.9, 3.1, m["black"], bevel=0.05)
    rng = random.Random(3)
    k.ball((-7.7, 0, 2.86), (2.7, 1.16), m["coal"], 0.42, 4)
    for _ in range(90):
        k.ball((-7.7 + rng.uniform(-2.5, 2.5), rng.uniform(-1.0, 1.0), 3.0 + rng.uniform(0, 0.2)), rng.uniform(0.1, 0.22), m["coal"], 0.8, 1)
    for s in (-1, 1):
        k.tube((-13.3, s * 0.8, 1.15), (-13.75, s * 0.8, 1.15), 0.1, 0.1, m["dark"], 10)
        k.tube((-13.7, s * 0.8, 1.15), (-13.78, s * 0.8, 1.15), 0.27, 0.27, m["dark"], 18)
    # Klinknagels, leidingen, handgrepen, luchtpomp, bel en gereedschap.
    for s in (-1, 1):
        for x in (1.05, 2.85, 4.65, 6.45, 8.25):
            for t in (0.25, 0.6, 0.95):
                a = math.pi / 2 - s * (math.pi / 2 - t)
                k.ball((x, 0.935 * math.cos(a), 2.55 + 0.935 * math.sin(a)), 0.045, m["black"], 1, 1)
        rivets(k, m, (9.7, s * 1.4, 1.95), (12.0, s * 1.4, 1.95), 9)
        rivets(k, m, (9.7, s * 1.4, 2.95), (12.0, s * 1.4, 2.95), 9)
        rivets(k, m, (-3.0, s * 1.36, 1.6), (-0.7, s * 1.36, 1.6), 9)
        rivets(k, m, (-3.0, s * 1.36, 3.22), (-0.7, s * 1.36, 3.22), 9)
        k.box(-2.62, -1.18, s * 1.375 - 0.03, s * 1.375 + 0.03, 2.38, 2.46, m["steel"], bevel=0.01)
        k.box(-1.93, -1.87, s * 1.375 - 0.02, s * 1.375 + 0.02, 2.45, 3.1, m["black"], bevel=0.005)
        for x in (-3.0, -0.72):
            k.tube((x, s * 1.42, 1.5), (x, s * 1.42, 3.0), 0.03, 0.03, m["brass"], 6)
        ladder(k, m, -0.95, s * 1.3, 0.5, 1.5, 0.45)
        ladder(k, m, -4.95, s * 1.38, 0.9, 2.9, 0.45)
        pipe(k, m, [(0.2, s * 0.9, 2.0), (4.4, s * 0.94, 1.96), (5.0, s * 0.95, 2.3), (9.0, s * 0.95, 2.3)], 0.045)
        pipe(k, m, [(3.0, s * 0.3, 3.45), (3.0, s * 0.8, 3.05), (3.3, s * 1.0, 2.4), (3.3, s * 1.05, 1.8)], 0.04, "brass")
        pipe(k, m, [(9.4, s * 0.92, 2.9), (9.9, s * 1.05, 2.2), (10.4, s * 1.08, 1.55)], 0.11, "black")
        k.box(8.6, 9.3, s * 1.2 - 0.2, s * 1.2 + 0.2, 1.8, 2.05, m["dark"], bevel=0.03)
        for x in (0.3, 2.15, 4.0, 5.85, 7.7):
            k.ball((x, s * 0.99, 0.6), 0.13, m["steel"], 1, 2)
            k.box(x + 0.72, x + 0.82, s * 0.8 - 0.06, s * 0.8 + 0.06, 0.3, 0.95, m["dark"], bevel=0.02)
        k.tube((-5.2, s * 1.4, 2.98), (-13.0, s * 1.4, 2.98), 0.035, 0.035, m["steel"], 6)
        for i in range(8):
            rivets(k, m, (-13.0 + i * 1.12, s * 1.37, 2.35), (-13.0 + i * 1.12, s * 1.37, 2.85), 3)
        k.tube((-9.0, s * 1.05, 0.72), (-8.4, s * 1.05, 0.72), 0.2, 0.2, m["dark"], 14, bevel=0.02)
    for x in (6.9, 7.25):
        k.tube((x, 1.12, 1.85), (x, 1.12, 2.5), 0.15, 0.15, m["dark"], 12, bevel=0.03)
    k.tube((-0.9, 0, 3.4), (-0.9, 0, 3.8), 0.05, 0.05, m["brass"], 8)
    k.ball((9.55, 0, 3.62), (0.14, 0.14), m["brass"], 1.1, 3)
    for y in (-0.45, 0.45):
        k.box(-2.3, -1.5, y - 0.28, y + 0.28, 3.84, 3.9, m["black"], bevel=0.02)
    k.tube((11.1, 0, 3.92), (11.1, 0, 3.99), 0.38, 0.38, m["dark"], 20)
    for i in range(10):
        t = 2 * math.pi * i / 10
        k.ball((12.72, 0.62 * math.cos(t), 2.55 + 0.62 * math.sin(t)), 0.05, m["steel"], 1, 1)
    k.tube((-11.6, 0, 3.08), (-11.6, 0, 3.2), 0.34, 0.34, m["dark"], 16, bevel=0.02)
    k.box(-5.2, -4.8, -1.2, 1.2, 2.95, 3.12, m["plank"], bevel=0.02)
    k.tube((-10.4, -1.05, 3.05), (-6.2, -1.05, 3.12), 0.04, 0.04, m["plank"], 6)
    k.tube((-13.35, -0.3, 1.0), (-13.5, -0.3, 0.55), 0.05, 0.05, m["dark"], 8)
    if side == "de":
        # Takken tegen vliegtuigen.
        spots = [(-2.4, -0.7, 3.75, 0.4), (-1.2, 0.5, 3.8, 0.42), (-12.4, 0.6, 3.1, 0.4), (-11.0, -0.8, 3.05, 0.34), (6.9, -0.3, 3.4, 0.32), (0.4, 0.4, 3.35, 0.34)]
        k.leaves(spots, 130 * len(spots), 0.11, [m["leaf"], m["leaf2"], m["leaf"]], 4)
    else:
        k.box(9.7, 9.95, -0.4, 0.4, 3.35, 3.4, m["black"], bevel=0.02)
    return place(k, LOCOMOTIVE)


HALF = 7.6


def boxcar():
    k, m = Kit("boxcar", METERS), paints()
    underframe(k, m, HALF, (-5.2, 5.2), "brown")
    k.box(-HALF, HALF, -1.32, 1.32, 1.2, 3.45, m["brown"], bevel=0.02)
    rings = [[(x, 1.42 * math.cos(math.pi * i / 14), 3.42 + 0.5 * math.sin(math.pi * i / 14)) for i in range(15)] for x in (-HALF - 0.08, HALF + 0.08)]
    k.loft(rings, m["roof"], smooth=True)
    for i in range(13):
        # Naden van de dakplaten, met ventilatoren ertussen.
        x = -HALF + 0.3 + i * (2 * HALF - 0.6) / 12
        arc = [(x, 1.43 * math.cos(math.pi * j / 14), 3.425 + 0.505 * math.sin(math.pi * j / 14)) for j in range(15)]
        for a, b in zip(arc, arc[1:]):
            k.tube(a, b, 0.035, 0.035, m["roof"], 6)
    for x in (-5.0, -1.7, 1.7, 5.0):
        k.tube((x, 0, 3.9), (x, 0, 4.08), 0.13, 0.13, m["roof"], 12)
        k.tube((x, 0, 4.08), (x, 0, 4.16), 0.26, 0.2, m["roof"], 14, bevel=0.02)
    k.box(-HALF + 0.2, HALF - 0.2, 0.42, 0.72, 3.88, 3.93, m["plank"], bevel=0.01)
    for x, y in ((-6.2, -0.5), (-3.2, 0.2), (3.3, -0.4)):  # opgelapte plekken
        k.box(x - 0.45, x + 0.45, y - 0.28, y + 0.28, 3.84, 3.93, m["rust"], bevel=0.02)
    for s in (-1, 1):
        for i in range(17):
            x = -HALF + 0.12 + i * (2 * HALF - 0.24) / 16
            k.box(x - 0.045, x + 0.045, s * 1.34 - 0.035, s * 1.34 + 0.035, 1.2, 3.42, m["brown"], bevel=0.006)
        k.box(-1.35, 1.35, s * 1.4 - 0.05, s * 1.4 + 0.05, 1.25, 3.3, m["brown"], bevel=0.02)
        k.box(-1.5, 3.1, s * 1.42 - 0.04, s * 1.42 + 0.04, 3.3, 3.4, m["dark"], bevel=0.01)
        k.box(-1.2, 1.2, s * 1.46 - 0.012, s * 1.46 + 0.012, 2.2, 2.3, m["dark"], bevel=0.004)
        for x in (-5.4, 4.9):
            k.box(x - 0.4, x + 0.4, s * 1.36 - 0.02, s * 1.36 + 0.02, 2.75, 3.15, m["dark"], bevel=0.01)
        # Losse planken, deur met beslag, ladder, remstangen en krijtstrepen.
        for i in range(9):
            z = 1.42 + i * 0.22
            k.box(-HALF + 0.05, HALF - 0.05, s * 1.322 - 0.006, s * 1.322 + 0.006, z, z + 0.018, m["shadow"], bevel=0)
        for i in range(8):
            x = -1.2 + i * 0.34
            k.box(x, x + 0.02, s * 1.452 - 0.004, s * 1.452 + 0.004, 1.3, 3.25, m["shadow"], bevel=0)
        for z in (1.6, 2.95):
            k.box(-1.3, 1.3, s * 1.46 - 0.02, s * 1.46 + 0.02, z, z + 0.09, m["dark"], bevel=0.008)
        k.tube((0.9, s * 1.5, 2.0), (0.9, s * 1.5, 2.55), 0.035, 0.035, m["steel"], 6)
        for x in (-1.0, 0.9):
            k.tube((x, s * 1.46, 3.42), (x, s * 1.46, 3.3), 0.09, 0.09, m["steel"], 10)
        ladder(k, m, 6.9, s * 1.44, 1.0, 3.5, 0.5)
        k.box(-1.0, 1.0, s * 1.3 - 0.14, s * 1.3 + 0.14, 0.62, 0.68, m["plank"], bevel=0.01)
        for x in (-0.9, 0.9):
            k.tube((x, s * 1.25, 0.66), (x, s * 1.1, 1.2), 0.03, 0.03, m["dark"], 6)
        for i, (x, z, w) in enumerate(((2.2, 1.7, 0.5), (2.3, 1.55, 0.7), (-6.6, 2.0, 0.4), (3.4, 2.3, 0.35))):
            k.box(x, x + w, s * 1.385 - 0.004, s * 1.385 + 0.004, z, z + 0.05, m["white"], bevel=0)
        for i in range(5):
            k.box(-5.75 + i * 0.16, -5.69 + i * 0.16, s * 1.39 - 0.01, s * 1.39 + 0.01, 2.78, 3.12, m["shadow"], bevel=0)
        k.box(-4.6, -3.2, s * 1.385 - 0.008, s * 1.385 + 0.008, 1.75, 1.95, m["white"], bevel=0.002)
    return place(k, WAGON)


def flatcar(load="crates"):
    k, m = Kit("flatcar", METERS), paints()
    underframe(k, m, HALF, (-5.6, -4.2, 4.2, 5.6), "grey")
    k.box(-HALF, HALF, -1.32, 1.32, 1.2, 1.36, m["plank"], bevel=0.01)
    for s in (-1, 1):
        k.box(-HALF, HALF, s * 1.33 - 0.03, s * 1.33 + 0.03, 1.12, 1.42, m["grey"], bevel=0.01)
        for i in range(6):
            x = -6.5 + i * 2.6
            k.box(x - 0.07, x + 0.07, s * 1.38 - 0.05, s * 1.38 + 0.05, 1.2, 2.1, m["dark"], bevel=0.01)
        rivets(k, m, (-HALF + 0.2, s * 1.37, 1.27), (HALF - 0.2, s * 1.37, 1.27), 26, 0.035, "grey")
        k.box(-1.2, -0.2, s * 1.375 - 0.005, s * 1.375 + 0.005, 1.2, 1.33, m["white"], bevel=0)
    for i in range(38):
        x = -HALF + 0.1 + i * 0.4
        k.box(x, x + 0.03, -1.3, 1.3, 1.362, 1.366, m["shadow"], bevel=0)
    if load == "crates":
        for x0, w, h, half, mat in ((-7.1, 2.1, 1.3, 1.05, "crate"), (-4.8, 1.5, 0.8, 0.95, "crate2"), (-3.0, 2.2, 1.5, 1.05, "crate"), (4.7, 2.3, 1.0, 1.05, "crate2")):
            big_crate(k, m, x0, x0 + w, -half, half, 1.36, h, mat)
        big_crate(k, m, -6.6, -5.5, -0.5, 0.6, 2.72, 0.55, "crate2")
        big_crate(k, m, -4.6, -3.7, -0.7, 0.1, 2.2, 0.5)
        big_crate(k, m, 5.2, 6.2, -0.8, 0.1, 2.4, 0.5)
        tarpaulin(k, m, -0.5, 4.4, 1.15, 1.36, 1.5, 2)
        for x in (-6.0, -1.9, 5.9):  # sjorbanden
            top = 2.74 if x < 0 else 2.42
            pipe(k, m, [(x, -1.35, 1.4), (x, -1.08, top), (x, 1.08, top), (x, 1.35, 1.4)], 0.032, "rope")
        for x, y in ((-3.5, 0.6), (-3.15, 0.75)):
            k.tube((x, y, 1.36), (x, y, 1.95), 0.17, 0.17, m["grey"], 12, bevel=0.02)
    else:
        # Granaten in houten rekken, met riemen en wiggen.
        for x in (-5.6, -3.4, -1.2, 1.0, 3.2, 5.4):
            for d in (-0.6, 0.15):
                k.box(x + d - 0.07, x + d + 0.07, -1.2, 1.2, 1.36, 1.5, m["crate"], bevel=0.01)
                k.box(x + d - 0.05, x + d + 0.05, -1.0, 1.0, 1.8, 1.88, m["crate"], bevel=0.01)
            for row, n in enumerate((4, 3)):
                for i in range(n):
                    y, z = (i - (n - 1) / 2) * 0.55, 1.6 + row * 0.46
                    k.tube((x - 0.9, y, z), (x + 0.35, y, z), 0.23, 0.23, m["crate2"], 16)
                    k.tube((x - 0.74, y, z), (x - 0.68, y, z), 0.242, 0.242, m["brass"], 16)
                    k.tube((x + 0.2, y, z), (x + 0.27, y, z), 0.238, 0.238, m["red"], 16)
                    k.tube((x + 0.35, y, z), (x + 0.95, y, z), 0.23, 0.05, m["dark"], 16)
                    k.tube((x + 0.95, y, z), (x + 1.02, y, z), 0.05, 0.03, m["brass"], 8)
            pipe(k, m, [(x - 0.2, -1.34, 1.42), (x - 0.2, -0.85, 2.3), (x - 0.2, 0.85, 2.3), (x - 0.2, 1.34, 1.42)], 0.028, "rope")
    return place(k, WAGON)


def tank_car():
    k, m = Kit("tankcar", METERS), paints()
    underframe(k, m, HALF, (-5.2, 5.2), "grey")
    k.tube((-7.0, 0, 2.35), (7.0, 0, 2.35), 1.12, 1.12, m["grey"], 30, bevel=0.12)
    for x in (-4.5, -1.6, 1.6, 4.5):
        k.tube((x - 0.06, 0, 2.35), (x + 0.06, 0, 2.35), 1.15, 1.15, m["dark"], 30)
    k.tube((0, 0, 3.3), (0, 0, 3.75), 0.42, 0.42, m["grey"], 18, bevel=0.04)
    for x in (-5.4, 5.4):
        k.box(x - 0.5, x + 0.5, -0.95, 0.95, 1.2, 1.6, m["dark"], bevel=0.03)
    for i in range(9):
        k.box(-1.4 + i * 0.315, -1.16 + i * 0.315, -0.5, 0.5, 3.47, 3.52, m["plank"], bevel=0.005)
    for x in (-6.8, -3.0, 0.0, 3.0, 6.8):  # lasnaden met klinknagels
        for i in range(11):
            t = math.pi * i / 10
            k.ball((x, 1.125 * math.cos(t), 2.35 + 1.125 * math.sin(t)), 0.04, m["grey"], 1, 1)
    k.tube((0, 0, 3.75), (0, 0, 3.82), 0.36, 0.34, m["dark"], 18, bevel=0.02)
    pipe(k, m, [(0.0, 0.2, 1.3), (0.0, 0.9, 1.05), (0.0, 1.2, 1.0)], 0.09, "rust")
    for x, w in ((-0.7, 0.5), (0.55, 0.6), (3.2, 0.4)):  # gemorste olie langs de zijkant
        for s in (-1, 1):
            arc = [(x, s * 1.127 * math.sin(t), 2.35 + 1.127 * math.cos(t)) for t in (0.35 + i * 0.14 for i in range(int(10 * w * 1.6)))]
            for i, (a, b) in enumerate(zip(arc, arc[1:])):
                k.tube(a, b, 0.09 * w * (1 - i / len(arc)) + 0.01, 0.09 * w * (1 - (i + 1) / len(arc)) + 0.01, m["dark"], 6)
    for end in (-1, 1):
        for y in (-0.8, 0.8):
            k.tube((end * 7.35, y, 1.2), (end * 7.35, y, 2.6), 0.035, 0.035, m["dark"], 6)
        k.tube((end * 7.35, -0.8, 2.6), (end * 7.35, 0.8, 2.6), 0.035, 0.035, m["dark"], 6)
    for s in (-1, 1):
        k.box(-3.6, -2.2, s * 1.14 - 0.01, s * 1.14 + 0.01, 2.2, 2.5, m["white"], bevel=0)
        k.box(2.4, 2.85, s * 1.14 - 0.012, s * 1.14 + 0.012, 2.15, 2.55, m["red"], bevel=0)
        k.tube((-5.0, s * 1.02, 2.95), (5.0, s * 1.02, 2.95), 0.035, 0.035, m["dark"], 6)
        k.tube((-0.5, s * 1.18, 1.3), (-0.5, s * 0.55, 3.5), 0.035, 0.035, m["dark"], 6)
        k.tube((0.0, s * 1.18, 1.3), (0.0, s * 0.55, 3.5), 0.035, 0.035, m["dark"], 6)
    return place(k, WAGON)


def turned(kit, cells):
    """Neus naar -x, in dezelfde voetafdruk."""
    kit.root.rotation_euler.z = math.pi
    return kit


def rails(length=4):
    """Recht stuk spoor, sluit aan beide kanten aan op het volgende."""
    rng, k = random.Random(12), Kit("rails")
    ballast = material("ballast", (122, 114, 100), (92, 86, 76), scale=20, contrast=1.0, bump=1.0, bump_scale=38, dirt=0.3)
    sleeper = material("sleeper", (88, 68, 50), (66, 52, 40), scale=8, dirt=0.6, bump=0.5)
    rust = material("rail_side", (112, 74, 52), (88, 60, 44), scale=8, dirt=0.5)
    steel = material("rail_top", (176, 174, 168), metallic=0.8, roughness=0.25, dirt=0.1)
    ring = [(0.02, -0.02), (0.12, 0.035), (0.88, 0.035), (0.98, -0.02)]
    k.loft([[(x, y, z) for y, z in ring] for x in (0, length)], ballast)
    n = int(length / 0.125)
    for i in range(n):
        x = (i + 0.5) * length / n
        turn = rng.uniform(-0.006, 0.006)
        k.box(x - 0.032 + turn, x + 0.032 + turn, 0.17, 0.83, 0.02, 0.055, sleeper, bevel=0.004)
    for y in (0.37, 0.63):
        k.box(0, length, y - 0.014, y + 0.014, 0.05, 0.085, rust, bevel=0)
        k.box(0, length, y - 0.012, y + 0.012, 0.085, 0.09, steel, bevel=0)
    return k


def platform(length=6):
    """Perron met een lichte rand; laag genoeg om op te lopen."""
    k, m = Kit("platform"), mats()
    pave = [material(f"paving{i}", a, b, scale=5, contrast=0.6, dirt=0.7, bump=0.5, bump_scale=16) for i, (a, b) in enumerate(
        (((150, 144, 130), (128, 122, 110)), ((138, 132, 118), (116, 110, 98)), ((158, 150, 134), (138, 130, 116))))]
    joint = material("paving_joint", (92, 88, 70), (76, 80, 52), scale=7, dirt=0.4)
    rng = random.Random(4)
    k.box(0, length, 0.02, 0.98, -0.02, 0.043, joint, bevel=0)
    for row in range(4):  # tegels in halfsteensverband, sommige gebarsten of verzakt
        for i in range(length * 4 + 1):
            x0, x1 = max(0.0, (i - 0.5 * (row % 2)) * 0.25 + 0.004), min(length, (i + 1 - 0.5 * (row % 2)) * 0.25 - 0.004)
            if x1 - x0 > 0.03:
                k.box(x0, x1, 0.024 + row * 0.208, 0.226 + row * 0.208, 0, 0.049 + rng.uniform(-0.003, 0.003), rng.choice(pave), bevel=0.003)
    for i in range(length * 2):
        k.box(i * 0.5 + 0.006, i * 0.5 + 0.494, 0.86, 0.99, 0.045, 0.065 + rng.uniform(-0.002, 0.002), m["quoin"], bevel=0.004)
        k.box(i * 0.5 + 0.02, i * 0.5 + 0.48, 0.872, 0.888, 0.064, 0.0665, m["white"], bevel=0)
    weeds = [(rng.uniform(0.1, length - 0.1), rng.choice((0.02, 0.23, 0.44, 0.65)), 0.045, 0.028) for _ in range(length * 3)]
    k.leaves(weeds, 14 * len(weeds), 0.014, leaf_mats("hedge"), 3)
    return k


def station():
    """Stationsgebouw van Saint-Vaast: hoog middendeel met klok, twee vleugels en een luifel (8x3)."""
    k, m = Kit("station"), mats()
    slate, paint = m["slate"], m["green"]
    front = 2.3
    # Vleugels.
    for x0, x1 in ((0.2, 2.75), (5.25, 7.8)):
        stone_walls(k, x0, x1, 0.5, front - 0.12, 0.86, 1.5, m)
        tiled(k, x0, x1, 0.5, front - 0.12, 0.86, 1.5, slate, m, 0.07)
        xs = [x0 + 0.28 + i * 0.5 for i in range(5)]
        row_of_windows(k, m, xs, front - 0.12, 0.2, 0.24, 0.42, "y", paint)
    row_of_windows(k, m, (0.86, 1.6), 7.8, 0.22, 0.22, 0.4, "x", paint)
    chimney(k, 0.9, 1.3, 1.2, 1.78, m, 0.1)
    chimney(k, 7.1, 1.3, 1.2, 1.78, m, 0.1)
    # Middendeel met twee verdiepingen.
    stone_walls(k, 2.7, 5.3, 0.36, front, 1.62, 2.4, m)
    tiled(k, 2.7, 5.3, 0.36, front, 1.62, 2.4, slate, m, 0.08)
    for x in (3.02, 3.72, 4.42):
        door(k, x + 0.08, x + 0.48, 0.62, "y", front, paint, m, True)
    row_of_windows(k, m, (2.98, 3.5, 4.24, 4.78), front, 0.98, 0.24, 0.4, "y", paint)
    row_of_windows(k, m, (0.8, 1.5), 5.3, 1.0, 0.24, 0.38, "x", paint)
    # Klok in een fronton.
    k.loft([[(3.55, y, 1.6), (4.45, y, 1.6), (4.45, y, 1.92), (4.0, y, 2.28), (3.55, y, 1.92)] for y in (front - 0.5, front + 0.05)], m["quoin"], bevel=0.01)
    white, black = material("clock", (238, 234, 220), dirt=0.05), material("clock_hand", (24, 24, 24), dirt=0)
    k.tube((4.0, front + 0.05, 1.88), (4.0, front + 0.075, 1.88), 0.17, 0.17, white, 26)
    for angle, length in ((0.6, 0.13), (2.4, 0.09)):
        k.tube((4.0, front + 0.085, 1.88), (4.0 + length * math.cos(angle), front + 0.085, 1.88 + length * math.sin(angle)), 0.012, 0.008, black, 5)
    # Glazen luifel op gietijzeren palen, met het naambord.
    iron = material("cast_iron", (52, 74, 62), (42, 60, 50), scale=6, wear=0.3)
    pane = material("canopy", (150, 170, 172), roughness=0.15, dirt=0.4, bump=0)
    k.poly([(0.7, front - 0.1, 0.98), (7.3, front - 0.1, 0.98), (7.3, 2.94, 0.84), (0.7, 2.94, 0.84)], [(0, 1, 2, 3)], pane)
    for i in range(14):
        x = 0.7 + i * 6.6 / 13
        k.tube((x, front - 0.1, 0.99), (x, 2.94, 0.85), 0.012, 0.012, iron, 6)
    k.box(0.68, 7.32, 2.92, 2.96, 0.8, 0.88, iron, bevel=0.005)
    for x in (0.75, 2.4, 4.0, 5.6, 7.25):
        k.tube((x, 2.86, 0), (x, 2.86, 0.84), 0.026, 0.02, iron, 10)
    k.box(3.2, 4.8, 2.965, 2.985, 0.72, 0.93, white, bevel=0.005)
    for i in range(9):
        k.box(3.42 + i * 0.13, 3.5 + i * 0.13, 2.985, 2.99, 0.78, 0.87, black, bevel=0)
    life(k, front - 0.12, [("bench", 0.62), ("crates", 1.44), ("bicycle", 5.44), ("bench", 6.3), ("sacks", 7.1)], 4)
    life(k, front, [("bench", 3.32)], 9)
    ivy(k, 0.3, front - 0.12, 0.8, 0.26, 7)
    ivy(k, 7.8, 0.62, 0.78, 0.3, 11, "x")
    # Lampen onder de luifel.
    lamp = material("lamp_glow", (255, 226, 160), dirt=0, bump=0, emission=1.2)
    for x in (1.6, 3.2, 4.8, 6.4):
        k.tube((x, 2.8, 0.72), (x, 2.8, 0.85), 0.006, 0.006, iron, 5)
        k.tube((x, 2.8, 0.7), (x, 2.8, 0.735), 0.045, 0.012, iron, 12)
        k.ball((x, 2.8, 0.7), 0.02, lamp, 1, 2)
    return k


def signal_box():
    """Seinhuis: stenen onderbouw en een glazen bovenkamer met trap (2x2)."""
    k, m = Kit("signalbox"), mats()
    glass = material("glass_dark", (44, 54, 62), roughness=0.1, dirt=0.1, bump=0)
    frame = material("frame_green", (74, 98, 78), (60, 82, 66), scale=6, wear=0.3)
    stone_walls(k, 0.35, 1.65, 0.45, 1.55, 0.78, 0.8, m)
    k.box(0.28, 1.72, 0.38, 1.62, 0.78, 0.86, frame, bevel=0.01)
    k.box(0.38, 1.62, 0.48, 1.52, 0.86, 1.02, frame, bevel=0.01)
    k.box(0.4, 1.6, 0.5, 1.5, 1.02, 1.42, glass, bevel=0)
    for i in range(7):
        x = 0.4 + i * 0.2
        k.box(x - 0.018, x + 0.018, 1.49, 1.525, 1.0, 1.44, frame, bevel=0)
    for i in range(6):
        y = 0.5 + i * 0.2
        k.box(1.59, 1.625, y - 0.018, y + 0.018, 1.0, 1.44, frame, bevel=0)
    for x0, x1 in ((0.4, 0.46), (1.56, 1.62)):  # topgevels
        k.loft([[(x, 0.5, 1.4), (x, 1.5, 1.4), (x, 1.0, 1.8)] for x in (x0, x1)], frame, bevel=0)
    tiled(k, 0.38, 1.62, 0.48, 1.52, 1.42, 1.82, m["slate"], m, 0.14)
    chimney(k, 0.6, 0.8, 1.5, 1.98, m, 0.07)
    wood = m["beam"]
    for i in range(9):  # buitentrap
        x = 0.42 + i * 0.13
        k.box(x, x + 0.12, 1.62, 1.88, i * 0.092, i * 0.092 + 0.025, wood, bevel=0)
    for y in (1.63, 1.87):
        k.tube((0.4, y, 0.3), (1.62, y, 1.12), 0.014, 0.014, wood, 6)
        for i in (0, 4, 8):
            k.tube((0.44 + i * 0.13, y, i * 0.092), (0.44 + i * 0.13, y, i * 0.092 + 0.33), 0.012, 0.012, wood, 6)
        k.poly([(0.42, y, 0), (0.55, y, 0), (1.62, y, 0.74), (1.62, y, 0.83)], [(0, 1, 2, 3)], wood)
    life(k, 1.55, [("barrel", 0.36)], 3)
    firewood_side(k, 1.65, 0.6, 4, 0.5)
    k.tube((1.4, 0.7, 1.6), (1.4, 0.7, 2.1), 0.01, 0.007, m["char"], 6)
    return k


def goods_shed():
    """Goederenloods met laadperron (5x3)."""
    k, m = Kit("goods"), mats()
    k.box(0.15, 4.85, 0.35, 2.85, 0, 0.2, m["concrete"], bevel=0.01)
    stone_walls(k, 0.3, 4.7, 0.45, 2.35, 1.02, 1.85, m, "lime")
    tiled(k, 0.3, 4.7, 0.45, 2.35, 1.02, 1.85, m["red"], m, 0.2)
    for x in (0.75, 2.1, 3.45):
        k.box(x, x + 0.8, 2.35, 2.39, 0.2, 0.82, m["faded"], bevel=0.01)
        for i in range(5):
            k.box(x + 0.04 + i * 0.16, x + 0.05 + i * 0.16, 2.39, 2.395, 0.22, 0.8, m["beam"], bevel=0)
    k.box(4.7, 4.74, 1.0, 1.8, 0.2, 0.82, m["faded"], bevel=0.01)
    crate = material("crate_wood", (132, 100, 62), (104, 78, 48), scale=9, dirt=0.5)
    for x, y, s in ((0.45, 2.58, 0.24), (0.72, 2.6, 0.18), (1.85, 2.56, 0.26), (3.2, 2.58, 0.22), (4.45, 2.55, 0.26)):
        k.box(x, x + s, y - s / 2, y + s / 2, 0.2, 0.2 + s, crate, bevel=0.008)
    for x in (1.5, 2.85, 4.2):
        k.tube((x, 2.4, 0.95), (x, 2.5, 0.97), 0.007, 0.007, m["char"], 5)
        k.tube((x, 2.5, 0.93), (x, 2.5, 0.98), 0.04, 0.012, m["char"], 10)
    ivy(k, 4.7, 0.62, 0.9, 0.34, 8, "x")
    return k


def semaphore():
    """Armsein op een vakwerkmast (1x1)."""
    k = Kit("semaphore")
    iron = material("mast", (196, 192, 180), (170, 166, 156), scale=6, wear=0.3, dirt=0.5)
    red, white = material("arm_red", (178, 40, 34), dirt=0.2), material("rail_white", (222, 220, 206), dirt=0.3)
    dark = material("under", (40, 38, 36), dirt=0.7)
    k.box(0.4, 0.6, 0.4, 0.6, 0, 0.06, dark)
    k.tube((0.5, 0.5, 0), (0.5, 0.5, 1.75), 0.03, 0.02, iron, 10)
    k.box(0.5, 0.98, 0.52, 0.54, 1.58, 1.68, red, bevel=0.004)
    k.box(0.84, 0.88, 0.54, 0.545, 1.58, 1.68, white, bevel=0)
    k.box(0.42, 0.5, 0.52, 0.56, 1.52, 1.72, dark, bevel=0.01)
    for i in range(9):
        k.box(0.44, 0.56, 0.44, 0.46, 0.15 + i * 0.15, 0.165 + i * 0.15, iron, bevel=0)
    return k


def buffer_stop():
    """Stootjuk aan het eind van een zijspoor (1x1)."""
    k = Kit("buffer")
    red, white = material("arm_red", (178, 40, 34), dirt=0.4), material("rail_white", (222, 220, 206), dirt=0.3)
    steel = material("rusty", (96, 72, 58), (72, 54, 46), scale=8, metallic=0.3, roughness=0.7, dirt=0.5)
    for y in (0.34, 0.66):
        k.tube((0.2, y, 0), (0.42, y, 0.36), 0.03, 0.03, steel, 8)
        k.tube((0.75, y, 0), (0.42, y, 0.36), 0.03, 0.03, steel, 8)
    for i in range(6):
        k.box(0.36, 0.46, 0.14 + i * 0.12, 0.26 + i * 0.12, 0.3, 0.42, red if i % 2 else white, bevel=0.004)
    return k


def coal_heap():
    k, m, rng = Kit("coal"), paints(), random.Random(5)
    k.ball((1.0, 1.0, -0.05), (0.82, 0.76), m["coal"], 0.62, 5)
    for _ in range(170):
        t, r = rng.uniform(0, 6.3), rng.uniform(0, 0.92)
        z = 0.44 * max(0.0, 1 - (r / 0.84) ** 2) ** 0.5
        k.ball((1 + r * math.cos(t), 1 + r * 0.92 * math.sin(t), z), rng.uniform(0.02, 0.055), m["coal"], 0.8, 1)
    return k
