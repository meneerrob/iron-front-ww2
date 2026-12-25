"""Spullen en slijtage rond huizen en boerderijen. Maten in cellen.

De voorgevel ligt langs x op diepte y; spullen staan ervoor, dus met grotere y.
"""
import math
import random

from hay import halms, straws
from scenery import leaf_mats
from studio import material


def mats():
    return {
        "wood": material("prop_wood", (134, 104, 68), (102, 78, 50), scale=10, dirt=0.6, streaks=0.3, streak_scale=16),
        "grey_wood": material("prop_grey", (128, 118, 100), (98, 90, 76), scale=10, dirt=0.6),
        "cut": material("log_end", (196, 164, 116), (168, 134, 90), scale=14, dirt=0.4),
        "bark": material("log_bark", (92, 72, 52), (66, 50, 36), scale=12, dirt=0.5, bump=0.6),
        "iron": material("prop_iron", (62, 60, 58), metallic=0.4, roughness=0.5, dirt=0.5),
        "zinc": material("zinc", (138, 144, 146), (112, 116, 116), scale=5, metallic=0.4, roughness=0.5, dirt=0.6),
        "pot": material("clay_pot", (170, 94, 62), (140, 74, 50), scale=8, dirt=0.4),
        "earth": material("pot_earth", (74, 56, 40), dirt=0.2),
        "red": material("petal_red", (196, 52, 44), dirt=0, bump=0),
        "yellow": material("petal_yellow", (226, 184, 70), dirt=0, bump=0),
        "white": material("linen", (222, 218, 204), (200, 196, 184), scale=4, dirt=0.3, bump=0.2),
        "blue": material("cloth_blue", (92, 118, 148), (76, 100, 130), scale=4, dirt=0.3, bump=0.2),
        "sack": material("prop_sack", (172, 150, 108), (148, 126, 88), scale=9, dirt=0.6, bump=0.5),
        "hay": material("prop_hay", (196, 164, 92), (164, 132, 66), scale=9, dirt=0.2, bump=1.0, bump_scale=30),
    }


def flowers(k, x, y, z, w, seed, along="x"):
    """Blad met bloemen over een breedte w."""
    m, rng = mats(), random.Random(seed)
    at = lambda f, d: (x + w * f, y + d, z) if along == "x" else (x + d, y + w * f, z)
    count = max(2, round(w / 0.05))
    k.leaves([(*at((i + 0.5) / count, 0), 0.034) for i in range(count)], count * 26, 0.013, leaf_mats("hedge")[:3], seed)
    petal = m[rng.choice(("red", "yellow", "white"))]
    for _ in range(count * 3):
        px, py, pz = at(rng.random(), rng.uniform(-0.02, 0.035))
        k.ball((px, py, pz + rng.uniform(0.015, 0.045)), 0.0125, petal, 0.8, 1)


def pots(k, x, y, seed=0):
    m, rng = mats(), random.Random(seed)
    for i, r in enumerate((0.05, 0.038)):
        px = x + i * 0.12
        k.tube((px, y, 0), (px, y, r * 1.8), r * 0.75, r, m["pot"], 14)
        flowers(k, px - r * 0.7, y, r * 1.9 + 0.012, r * 1.4, seed + i)


def bench(k, x, y, seed=0):
    m = mats()
    for s in (0.02, 0.09):
        k.box(x, x + 0.34, y + s, y + s + 0.05, 0.1, 0.115, m["grey_wood"], bevel=0.003)
    k.box(x, x + 0.34, y - 0.005, y + 0.01, 0.16, 0.2, m["grey_wood"], bevel=0.003)
    for px in (x + 0.03, x + 0.29):
        k.box(px, px + 0.022, y, y + 0.02, 0, 0.21, m["grey_wood"], bevel=0.002)
        k.box(px, px + 0.022, y + 0.11, y + 0.13, 0, 0.1, m["grey_wood"], bevel=0.002)


def firewood(k, x, y, seed=0, w=0.42, rows=4):
    """Gekloofd hout, met de kopse kant naar voren."""
    m, rng = mats(), random.Random(seed)
    for row in range(rows):
        for i in range(int(w / 0.055) - row % 2):
            r = rng.uniform(0.02, 0.028)
            px, pz = x + 0.028 + (i + 0.5 * (row % 2)) * 0.055, 0.026 + row * 0.046
            k.tube((px, y, pz), (px, y + 0.13, pz), r, r, m["bark"], 8)
            k.tube((px, y + 0.13, pz), (px, y + 0.133, pz), r * 0.86, r * 0.86, m["cut"], 8)
    for px in (x - 0.008, x + w):
        k.box(px - 0.01, px + 0.01, y + 0.03, y + 0.05, 0, rows * 0.052, m["wood"], bevel=0.002)


def firewood_side(k, x, y, seed=0, w=0.42, rows=4):
    """Dezelfde stapel tegen een zijgevel."""
    m, rng = mats(), random.Random(seed)
    for row in range(rows):
        for i in range(int(w / 0.055) - row % 2):
            r = rng.uniform(0.02, 0.028)
            py, pz = y + 0.028 + (i + 0.5 * (row % 2)) * 0.055, 0.026 + row * 0.046
            k.tube((x, py, pz), (x + 0.13, py, pz), r, r, m["bark"], 8)
            k.tube((x + 0.13, py, pz), (x + 0.133, py, pz), r * 0.86, r * 0.86, m["cut"], 8)


def ring(k, x, y, z, r, thick, mat, spokes=0, spoke_mat=None):
    """Staand wiel langs de gevel."""
    points = [(x + r * math.cos(2 * math.pi * i / 18), y, z + r * math.sin(2 * math.pi * i / 18)) for i in range(18)]
    for a, b in zip(points, points[1:] + points[:1]):
        k.tube(a, b, thick, thick, mat, 5)
    for i in range(spokes):
        t = 2 * math.pi * i / spokes
        k.tube((x, y, z), (x + r * math.cos(t), y, z + r * math.sin(t)), thick * 0.6, thick * 0.6, spoke_mat or mat, 4)


def wheel(k, x, y, seed=0):
    m = mats()
    ring(k, x + 0.13, y + 0.03, 0.135, 0.12, 0.013, m["wood"], 8)
    k.tube((x + 0.13, y + 0.01, 0.135), (x + 0.13, y + 0.055, 0.135), 0.024, 0.024, m["wood"], 10)


def bicycle(k, x, y, seed=0):
    m = mats()
    y += 0.03
    for wx in (x + 0.08, x + 0.33):
        ring(k, wx, y, 0.082, 0.076, 0.0065, m["iron"], 8, m["zinc"])
    a, b, c, d = (x + 0.08, y, 0.082), (x + 0.18, y, 0.075), (x + 0.15, y, 0.18), (x + 0.29, y, 0.18)
    for p, q in ((a, b), (a, c), (b, c), (c, d), (b, d), (d, (x + 0.33, y, 0.082)), (d, (x + 0.28, y, 0.22))):
        k.tube(p, q, 0.006, 0.006, m["iron"], 6)
    k.box(x + 0.12, x + 0.175, y - 0.012, y + 0.012, 0.19, 0.203, m["bark"], bevel=0.004)
    k.tube((x + 0.28, y - 0.035, 0.225), (x + 0.28, y + 0.035, 0.225), 0.006, 0.006, m["zinc"], 6)


def churns(k, x, y, seed=0):
    m = mats()
    for i, (dx, dy) in enumerate(((0, 0.05), (0.1, 0.06), (0.05, 0.13))):
        px, py = x + dx, y + dy
        k.tube((px, py, 0), (px, py, 0.12), 0.042, 0.042, m["zinc"], 14, bevel=0.004)
        k.tube((px, py, 0.12), (px, py, 0.15), 0.04, 0.024, m["zinc"], 14)
        k.tube((px, py, 0.15), (px, py, 0.18), 0.024, 0.032, m["zinc"], 14)


def sacks(k, x, y, seed=0):
    m, rng = mats(), random.Random(seed)
    for dx, dy, z in ((0, 0.06, 0.03), (0.15, 0.07, 0.03), (0.29, 0.06, 0.03), (0.08, 0.06, 0.09), (0.21, 0.07, 0.09)):
        k.ball((x + dx + 0.06, y + dy, z), (0.082, 0.056), m["sack"], rng.uniform(0.6, 0.75), 2)


def crates(k, x, y, seed=0):
    m, rng = mats(), random.Random(seed)
    for dx, z, s in ((0, 0, 0.15), (0.18, 0, 0.13), (0.05, 0.12, 0.11)):
        k.box(x + dx, x + dx + s, y + 0.02, y + 0.02 + s * 0.8, z, z + s * 0.8, m["wood"], bevel=0.004)
        for f in (0.12, 0.45, 0.78):
            k.box(x + dx - 0.003, x + dx + s + 0.003, y + 0.017, y + 0.024 + s * 0.8, z + s * 0.8 * f, z + s * 0.8 * f + 0.012, m["grey_wood"], bevel=0.001)
    for _ in range(9):
        k.ball((x + 0.05 + rng.uniform(0.02, 0.09), y + 0.03 + rng.uniform(0.01, 0.07), 0.212), 0.016, m["red"], 0.9, 1)


def tools(k, x, y, seed=0):
    """Hooivork, schop en bezem tegen de muur."""
    m = mats()
    for i, dx in enumerate((0, 0.07, 0.15)):
        top = (x + dx + 0.02, y + 0.02, 0.34 - 0.03 * i)
        foot = (x + dx, y + 0.1, 0.02)
        k.tube(foot, top, 0.0075, 0.0075, m["wood"], 6)
        if i == 0:
            k.box(x - 0.028, x + 0.028, y + 0.094, y + 0.102, 0, 0.075, m["iron"], bevel=0.002)
        elif i == 1:
            k.tube((x + dx, y + 0.103, 0), (x + dx, y + 0.09, 0.07), 0.034, 0.012, m["hay"], 8)
        else:
            for s in (-0.02, 0, 0.02):
                k.tube((x + dx + s, y + 0.11, 0), (x + dx + s * 0.6, y + 0.09, 0.07), 0.004, 0.004, m["iron"], 4)


def trough(k, x, y, seed=0):
    m = mats()
    water = material("trough_water", (74, 96, 104), roughness=0.08, dirt=0, bump=0)
    k.box(x, x + 0.4, y + 0.03, y + 0.17, 0.02, 0.12, m["zinc"], bevel=0.008)
    k.box(x + 0.012, x + 0.388, y + 0.042, y + 0.158, 0.115, 0.1215, water, bevel=0)
    k.tube((x + 0.44, y + 0.05, 0), (x + 0.44, y + 0.05, 0.25), 0.016, 0.014, m["iron"], 8)
    k.tube((x + 0.44, y + 0.05, 0.2), (x + 0.36, y + 0.09, 0.17), 0.01, 0.01, m["iron"], 6)
    k.tube((x + 0.44, y + 0.05, 0.25), (x + 0.5, y + 0.05, 0.12), 0.007, 0.007, m["iron"], 6)


def barrel(k, x, y, seed=0):
    m = mats()
    px, py = x + 0.06, y + 0.08
    k.tube((px, py, 0), (px, py, 0.09), 0.05, 0.06, m["wood"], 16)
    k.tube((px, py, 0.09), (px, py, 0.18), 0.06, 0.05, m["wood"], 16)
    for z, r in ((0.03, 0.057), (0.15, 0.057)):
        k.tube((px, py, z), (px, py, z + 0.012), r, r, m["iron"], 16)


def hay(k, x, y, seed=0):
    """Drie geperste balen met touw en uitstekende halmen."""
    m, rng, colors = mats(), random.Random(seed), straws()["hay"]
    spots = []
    for dx, z in ((0, 0), (0.2, 0), (0.1, 0.11)):
        x0, x1, y0, y1, top = x + dx, x + dx + 0.185, y + 0.03, y + 0.15, z + 0.105
        k.box(x0, x1, y0, y1, z, top, m["hay"], bevel=0.012)
        for s in (0.05, 0.13):
            k.box(x0 + s, x0 + s + 0.006, y0 - 0.006, y1 + 0.007, z - 0.001, top + 0.006, m["wood"], bevel=0)
        for _ in range(420):
            a, b, c = rng.uniform(x0, x1), rng.uniform(y0, y1), rng.uniform(z, top)
            point, normal = rng.choice((((a, b, top), (0, 0, 1)), ((a, y1, c), (0, 1, 0)), ((x1, b, c), (1, 0, 0))))
            spots.append((point, tuple(rng.gauss(0, 0.8) * (1 - n) for n in normal), normal))
    halms(k, spots, colors, rng, 0.03, 0.0022)
    spots = [((x + rng.uniform(-0.06, 0.48), y + rng.uniform(0.03, 0.24), 0.005), (rng.gauss(0, 1), rng.gauss(0, 1), 0), (0, 0, 1)) for _ in range(130)]
    halms(k, spots, colors, rng, 0.045)


def laundry(k, x, y, seed=0):
    """Waslijn tussen twee palen."""
    m = mats()
    y += 0.12
    for px in (x, x + 0.62):
        k.tube((px, y, 0), (px, y, 0.34), 0.011, 0.009, m["wood"], 7)
    k.tube((x, y, 0.325), (x + 0.62, y, 0.325), 0.0035, 0.0035, m["white"], 4)
    for dx, w, h, mat in ((0.05, 0.15, 0.19, "white"), (0.23, 0.08, 0.13, "blue"), (0.34, 0.12, 0.16, "white"), (0.49, 0.08, 0.14, "red")):
        points = []
        for i in range(7):
            wave = 0.012 * math.sin(i * 1.7 + dx * 20)
            points += [(x + dx + w * i / 6, y, 0.325), (x + dx + w * i / 6, y + wave, 0.325 - h)]
        k.poly(points, [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(6)], m[mat])


PROPS = {
    "pots": pots, "bench": bench, "wood": firewood, "wheel": wheel, "bicycle": bicycle, "churns": churns, "sacks": sacks,
    "crates": crates, "tools": tools, "trough": trough, "barrel": barrel, "hay": hay, "laundry": laundry,
}


def life(k, y, items, seed=1):
    """Zet spullen voor een gevel: items is een lijst van (naam, x)."""
    for i, (name, x) in enumerate(items):
        PROPS[name](k, x, y + 0.01, seed + i)


def ivy(k, x, y, height, width=0.3, seed=1, face="y"):
    """Klimop die vanaf de grond over een gevel uitwaaiert."""
    rng, blobs = random.Random(seed), []
    for i in range(int(height / 0.05)):
        z = 0.04 + i * 0.05
        spread = width * (1 - 0.75 * z / height)
        for _ in range(2):
            a = rng.uniform(-spread, spread) * 0.5
            blobs.append((x + a, y + 0.012, z, 0.05) if face == "y" else (x + 0.012, y + a, z, 0.05))
    k.leaves(blobs, len(blobs) * 34, 0.018, leaf_mats("hedge"), seed)


def weathered_wall(k, x0, x1, y0, y1, wall, kind, seed=1):
    """Losse stenen in een andere tint en, bij pleisterwerk, plekken kale baksteen."""
    rng = random.Random(seed)
    tones = {
        "brick": (((182, 112, 84), (150, 90, 68)), ((116, 66, 50), (100, 56, 44))),
        "lime": (((216, 204, 174), (196, 182, 150)), ((160, 146, 116), (140, 126, 98))),
        "plaster": (((158, 96, 72), (136, 80, 60)), ((178, 112, 84), (150, 92, 70))),
    }[kind]
    paints = [material(f"{kind}_loose{i}", *tone, scale=12, dirt=0.4) for i, tone in enumerate(tones)]
    w, h, joint = (0.09, 0.045, 0.012) if kind == "lime" else (0.056, 0.02, 0.006)

    def put(face, a, z, paint):
        low, high = (x0, x1) if face == "y" else (y0, y1)
        a0, a1 = max(low + 0.02, a), min(high - 0.02, a + w)
        if a1 - a0 < 0.015 or z + h > wall - 0.02 or z < 0.1:
            return
        if face == "y":
            k.box(a0, a1, y1 - 0.01, y1 + 0.005, z, z + h, paint, bevel=0.002)
        else:
            k.box(x1 - 0.01, x1 + 0.005, a0, a1, z, z + h, paint, bevel=0.002)
    for face, low, high in (("y", x0, x1), ("x", y0, y1)):
        area = (high - low) * wall
        if kind == "plaster":
            for _ in range(max(1, round(area * 1.6))):
                # Een gat in het pleisterwerk: rijen steen in halfsteensverband.
                ca, cz, r = rng.uniform(low, high), rng.choice((rng.uniform(0.12, 0.3), rng.uniform(0.12, wall))), rng.uniform(0.07, 0.13)
                for row in range(int(2 * r / (h + joint)) + 1):
                    z = cz - r + row * (h + joint)
                    half = math.sqrt(max(0.0, r * r - (z - cz) ** 2)) * rng.uniform(0.9, 1.5)
                    a = ca - half + (w / 2 if row % 2 else 0)
                    while a < ca + half:
                        put(face, a, z, rng.choice(paints))
                        a += w + joint
        else:
            for _ in range(int(area * (26 if kind == "brick" else 14))):
                row = rng.randrange(int(wall / (h + joint)))
                column = rng.randrange(max(1, int((high - low) / (w + joint))))
                put(face, low + column * (w + joint) + (w / 2 if row % 2 else 0), 0.1 + row * (h + joint), rng.choice(paints))


def anchors(k, x, y0, y1, z):
    """Smeedijzeren muurankers op een kopgevel."""
    m = mats()
    for f in (0.2, 0.5, 0.8):
        y = y0 + (y1 - y0) * f
        k.box(x, x + 0.012, y - 0.006, y + 0.006, z - 0.055, z + 0.055, m["iron"], bevel=0.001)
        k.box(x, x + 0.012, y - 0.02, y + 0.02, z - 0.006, z + 0.006, m["iron"], bevel=0.001)


def gutter(k, x0, x1, y, z, wall_y, foot=0.04):
    """Zinken goot langs de dakrand, met een regenpijp op de rechterhoek."""
    m = mats()
    k.tube((x0, y, z), (x1, y, z), 0.017, 0.017, m["zinc"], 8)
    px = x1 - 0.12
    route = [(px, y, z), (px, wall_y + 0.02, z - 0.07), (px, wall_y + 0.02, foot)]
    for a, b in zip(route, route[1:]):
        k.tube(a, b, 0.011, 0.011, m["zinc"], 8)
    for f in (0.25, 0.7):
        h = foot + (z - 0.07 - foot) * f
        k.tube((px, wall_y + 0.02, h), (px, wall_y + 0.02, h + 0.014), 0.016, 0.016, m["iron"], 8)
