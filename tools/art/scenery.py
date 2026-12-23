"""Natuur en burgergebouwen. Maten in cellen, oorsprong op de achterste hoek van de
voetafdruk (gebouwen, heggen) of in het midden van de cel (bomen, rotsen)."""
import math
import random

import bpy
from mathutils import Vector, noise

from studio import Kit, material


def leaf_mats(kind):
    colors = {
        "tree": [((74, 98, 38), 0), ((58, 84, 32), 1), ((92, 112, 46), 2), ((48, 72, 28), 3)],
        "birch": [((112, 124, 50), 0), ((92, 110, 42), 1), ((130, 134, 60), 2), ((78, 96, 38), 3)],
        "hedge": [((58, 82, 34), 0), ((46, 70, 28), 1), ((74, 94, 40), 2), ((38, 58, 24), 3)],
        "pine": [((44, 68, 40), 0), ((34, 56, 34), 1), ((56, 78, 44), 2), ((28, 46, 28), 3)],
    }[kind]
    return [material(f"{kind}{i}", c, roughness=0.75, dirt=0, bump=0) for c, i in colors]


def tree(seed=1, kind="tree"):
    rng, k = random.Random(seed), Kit("tree", 1.25)
    bark = material("bark", (92, 74, 54), (62, 48, 36), scale=12, bump=0.8, bump_scale=24, dirt=0.3)
    height = rng.uniform(1.0, 1.25)
    k.tube((0, 0, 0), (0.02, 0.01, height * 0.65), 0.055, 0.035, bark, 10)
    for i in range(5):
        t = i * 2.4 + rng.random()
        k.tube((0.01, 0, height * 0.42), (0.2 * math.cos(t), 0.2 * math.sin(t), height * 0.75), 0.022, 0.01, bark, 6)
    blobs = [(0, 0, height * 0.9, 0.3)]
    for i in range(9):
        t, r = i * 2.4 + rng.random(), rng.uniform(0.16, 0.27)
        blobs.append((r * math.cos(t), r * math.sin(t), height * rng.uniform(0.66, 1.08), rng.uniform(0.15, 0.22)))
    mats = leaf_mats(kind)
    for x, y, z, r in blobs:
        k.ball((x, y, z), r * 0.84, mats[3], detail=2)
    k.leaves(blobs, 5200, 0.03, mats, seed)
    return k


def pine(seed=1):
    rng, k = random.Random(seed), Kit("pine", 1.15)
    bark = material("bark", (92, 74, 54), (62, 48, 36), scale=12, bump=0.8, bump_scale=24, dirt=0.3)
    height, mats, blobs = rng.uniform(1.5, 1.8), leaf_mats("pine"), []
    k.tube((0, 0, 0), (0, 0, height), 0.045, 0.01, bark, 8)
    for level in range(9):
        f = level / 8
        z, r = height * (0.2 + 0.78 * f), 0.32 * (1 - f) + 0.03
        k.tube((0, 0, z - 0.08), (0, 0, z + 0.14), r * 0.8, 0.01, mats[3], 12)
        n = max(3, int(12 * (1 - f)))
        for i in range(n):
            t = 2 * math.pi * i / n + level
            blobs.append((r * 0.8 * math.cos(t), r * 0.8 * math.sin(t), z - 0.05, 0.09))
    k.leaves(blobs, 5200, 0.028, mats, seed)
    return k


def hedge(w, h, seed=5):
    rng, k, mats, blobs = random.Random(seed), Kit("hedge"), leaf_mats("hedge"), []
    for i in range(int(13 * max(w, h))):
        x, y = rng.uniform(0.28, w - 0.28), rng.uniform(0.28, h - 0.28)
        blobs.append((x, y, rng.uniform(0.14, 0.32), rng.uniform(0.14, 0.2)))
    for x, y, z, r in blobs:
        k.ball((x, y, z), r * 0.85, mats[3], detail=2)
    k.leaves(blobs, 5200 * max(w, h) // 2, 0.028, mats, seed)
    return k


def cliff(w, h, seed=1, height=0.95):
    """Rotsplateau met steile wanden in lagen en begroeiing bovenop."""
    stone = material("rock", (138, 124, 100), (92, 82, 68), scale=2.6, contrast=0.8, bump=1.0, bump_scale=12,
                     dirt=0.75, dirt_color=(58, 52, 36), wear=0.3, roughness=0.95)
    turf = material("turf", (92, 100, 48), (72, 84, 38), scale=2.2, contrast=0.8, bump=0.9, bump_scale=40, dirt=0.2)
    k, offset = Kit("cliff"), Vector((seed * 13.7, seed * 5.1, 0))
    step = 0.035
    nx, ny = int(w / step), int(h / step)
    points, faces, tops = [], [], []
    for j in range(ny + 1):
        for i in range(nx + 1):
            x, y = i * step, j * step
            v = Vector((x, y, 0)) + offset
            # Grillige rand: grote inhammen plus hoekige brokken.
            edge = min(x, w - x, y, h - y)
            edge += 0.13 * noise.noise(v * 1.3) + 0.1 * noise.noise(v * 3.1)
            cell = noise.voronoi(v * 2.6)[0]
            edge += 0.16 * (cell[1] - cell[0]) - 0.08
            t = max(0.0, min(1.0, (edge - 0.05) / 0.3))
            layers = 4
            f = t * layers
            z = (int(f) + min(1.0, (f - int(f)) * 3.2)) / layers  # terrassen
            z = min(z, 1.0) * height * (0.86 + 0.22 * noise.noise(v * 0.7))
            z += 0.035 * noise.noise(v * 9) * (1 if t > 0 else 0)
            points.append((x, y, max(z, -0.02) if t > 0 else -0.03))
            tops.append(t >= 1.0 and noise.noise(v * 2.3) > -0.25)
    row = nx + 1
    groups = {True: [], False: []}
    for j in range(ny):
        for i in range(nx):
            q = (j * row + i, j * row + i + 1, (j + 1) * row + i + 1, (j + 1) * row + i)
            if max(points[c][2] for c in q) <= -0.02:
                continue
            groups[all(tops[c] for c in q)].append(q)
    for is_top, quads in groups.items():
        if quads:
            k.poly(points, quads, turf if is_top else stone)
    rng = random.Random(seed)
    for _ in range(int(5 * (w + h))):
        side = rng.random()
        x, y = (rng.uniform(0.1, w - 0.1), h - rng.uniform(0.0, 0.1)) if side < 0.55 else (w - rng.uniform(0.0, 0.1), rng.uniform(0.1, h - 0.1))
        k.ball((x, y, 0.02), rng.uniform(0.03, 0.09), stone, rng.uniform(0.6, 0.9), 1)
    bushes = [(rng.uniform(0.4, w - 0.4), rng.uniform(0.4, h - 0.4), height * 0.95, rng.uniform(0.07, 0.15)) for _ in range(int(w * h * 0.5))]
    k.leaves(bushes, 260 * len(bushes), 0.026, leaf_mats("hedge"), seed)
    return k


def tiled_roof(k, x0, x1, ridge_y, edge_y, ridge_z, edge_z, mat, step=0.055):
    """Overlappende rijen dakpannen tussen nok en dakrand."""
    length = math.hypot(edge_y - ridge_y, edge_z - ridge_z)
    rows = max(3, int(length / 0.085))
    dy, dz = (edge_y - ridge_y) / rows, (edge_z - ridge_z) / rows
    side = 1 if edge_y > ridge_y else -1
    ny, nz = side * abs(dz) / math.hypot(dy, dz), abs(dy) / math.hypot(dy, dz)
    for r in range(rows):
        ya, za = ridge_y + dy * r, ridge_z + dz * r
        yb, zb = ya + dy * 1.15, za + dz * 1.15
        columns = int((x1 - x0) / step)
        points, faces = [], []
        for c in range(columns + 1):
            x = x0 + (x1 - x0) * c / columns
            lift = 0.016 if c % 2 else 0.004
            points += [(x, ya + ny * lift, za + nz * lift), (x, yb + ny * (lift + 0.02), zb + nz * (lift + 0.02)),
                       (x, yb, zb)]
        for c in range(columns):
            a, b = c * 3, c * 3 + 3
            faces += [(a, a + 1, b + 1, b), (a + 1, a + 2, b + 2, b + 1)]
        k.poly(points, faces, mat)


def window(k, x, y, z, w, h, face, frame, glass, shutter=None):
    """Face 'y' kijkt naar linksvoor, 'x' naar rechtsvoor."""
    def box(a0, a1, out0, out1, z0, z1, mat):
        if face == "y":
            k.box(a0, a1, y + out0, y + out1, z0, z1, mat, bevel=0.003)
        else:
            k.box(x + out0, x + out1, a0, a1, z0, z1, mat, bevel=0.003)
    a = x if face == "y" else y
    box(a - 0.018, a + w + 0.018, -0.01, 0.018, z - 0.018, z + h + 0.018, frame)
    box(a, a + w, 0.0, 0.021, z, z + h, glass)
    box(a + w / 2 - 0.006, a + w / 2 + 0.006, 0, 0.027, z, z + h, frame)
    box(a, a + w, 0, 0.027, z + h * 0.55, z + h * 0.55 + 0.012, frame)
    box(a - 0.03, a + w + 0.03, 0, 0.04, z - 0.035, z - 0.015, frame)
    if shutter:
        box(a - 0.018 - w * 0.5, a - 0.022, 0, 0.02, z - 0.01, z + h + 0.01, shutter)
        box(a + w + 0.022, a + w * 1.5 + 0.018, 0, 0.02, z - 0.01, z + h + 0.01, shutter)


def house():
    k = Kit("house")
    plaster = material("plaster", (198, 184, 154), (170, 154, 124), scale=2.2, contrast=0.6, dirt=0.85, bump=0.4, bump_scale=14)
    stone = material("stone", (140, 130, 112), (112, 104, 92), scale=9, bump=0.8, bump_scale=14)
    tiles = material("tiles", (150, 78, 52), (112, 56, 42), scale=5, contrast=0.8, dirt=0.5, bump=0.2)
    timber = material("timber", (98, 72, 48), (72, 52, 36), scale=9)
    paint = material("shutter", (72, 98, 84), (56, 80, 70), scale=7, wear=0.4)
    white = material("frame", (208, 202, 184), scale=7)
    glass = material("glass_dark", (44, 54, 62), roughness=0.1, dirt=0.1, bump=0)
    x0, x1, y0, y1, wall, ridge = 0.16, 2.84, 0.16, 1.84, 0.68, 1.28
    mid = (y0 + y1) / 2
    k.box(x0 - 0.03, x1 + 0.03, y0 - 0.03, y1 + 0.03, 0, 0.1, stone)
    k.box(x0, x1, y0, y1, 0.08, wall, plaster, bevel=0.008)
    k.loft([[(x, y0, wall - 0.01), (x, y1, wall - 0.01), (x, mid, ridge - 0.02)] for x in (x0, x1)], plaster)
    for side in (y0 - 0.1, y1 + 0.1):
        tiled_roof(k, x0 - 0.08, x1 + 0.08, mid, side, ridge + 0.02, wall - 0.05, tiles)
        k.poly([(x0 - 0.07, mid, ridge), (x1 + 0.07, mid, ridge), (x1 + 0.07, side, wall - 0.075), (x0 - 0.07, side, wall - 0.075)],
               [(0, 1, 2, 3)], timber)
    k.tube((x0 - 0.09, mid, ridge + 0.03), (x1 + 0.09, mid, ridge + 0.03), 0.035, 0.035, tiles, 10)
    for x in (0.46, 0.98, 2.0, 2.44):
        window(k, x, y1, 0.3, 0.16, 0.24, "y", white, glass, paint)
    for y in (0.46, 1.32):
        window(k, x1, y, 0.3, 0.16, 0.24, "x", white, glass, paint)
    window(k, x1, mid - 0.07, 0.8, 0.14, 0.17, "x", white, glass)
    k.box(1.46, 1.72, y1 - 0.01, y1 + 0.025, 0.06, 0.54, timber)
    k.box(1.42, 1.76, y1 - 0.01, y1 + 0.02, 0.05, 0.58, stone)
    k.box(1.4, 1.78, y1, y1 + 0.14, 0, 0.05, stone)
    k.box(0.7, 0.94, 0.62, 0.86, 0.9, 1.5, stone, bevel=0.015)
    k.box(0.67, 0.97, 0.59, 0.89, 1.48, 1.54, stone)
    for x in (0.76, 0.88):
        k.tube((x, 0.74, 1.54), (x, 0.74, 1.64), 0.035, 0.03, tiles, 10)
    k.leaves([(0.28, y1 + 0.02, 0.2 + 0.09 * i, 0.09) for i in range(6)], 700, 0.022, leaf_mats("hedge"), 4)
    k.tube((2.72, y1 + 0.1, 0), (2.72, y1 + 0.1, 0.22), 0.075, 0.075, timber, 16, bevel=0.005)
    return k


def bridge(length=6, width=2):
    """Houten brug langs de x-as, vlak genoeg om eroverheen te lopen."""
    k, rng = Kit("bridge"), random.Random(8)
    deck = material("deck", (146, 118, 82), (104, 82, 56), scale=5, contrast=0.8, bump=0.5, dirt=0.7)
    beam = material("beam", (104, 80, 54), (78, 58, 40), scale=6, bump=0.5, dirt=0.7)
    for y in (0.1, width / 2, width - 0.1):
        k.box(0, length, y - 0.06, y + 0.06, -0.16, -0.04, beam)
    n = int(length / 0.125)
    for i in range(n):
        x = i * length / n
        k.box(x + 0.006, x + length / n - 0.006, 0.02 + rng.uniform(-0.03, 0.03), width - 0.02 + rng.uniform(-0.03, 0.03),
              -0.045, rng.uniform(-0.006, 0.006), deck, bevel=0.006)
    for y in (0.05, width - 0.05):
        k.box(0.05, length - 0.05, y - 0.045, y + 0.045, 0.0, 0.07, beam)
    for x in (1.2, length / 2, length - 1.2):
        for y in (0.03, width - 0.03):
            k.tube((x, y, -0.5), (x, y, 0.02), 0.07, 0.07, beam, 12)
    return k


def tuft(seed=1, dry=False, flowers=None):
    k, rng = Kit("tuft"), random.Random(seed)
    colors = [(132, 122, 62), (112, 108, 54)] if dry else [(96, 112, 46), (78, 96, 38)]
    mats = [material(f"grass{int(dry)}{i}", c, dirt=0, bump=0) for i, c in enumerate(colors)]
    for _ in range(46):
        t, r = rng.uniform(0, 6.3), abs(rng.gauss(0, 0.07))
        x, y, h = r * math.cos(t), r * math.sin(t), rng.uniform(0.06, 0.15)
        a, lean = rng.uniform(0, 6.3), rng.uniform(0.01, 0.06)
        dx, dy = 0.007 * math.cos(a), 0.007 * math.sin(a)
        k.poly([(x - dx, y - dy, 0), (x + dx, y + dy, 0), (x + lean * math.cos(t), y + lean * math.sin(t), h)], [(0, 1, 2)], mats[rng.randrange(2)])
    if flowers:
        mat = material(f"flower{flowers}", flowers, dirt=0, bump=0)
        for _ in range(9):
            t, r = rng.uniform(0, 6.3), rng.uniform(0, 0.13)
            k.ball((r * math.cos(t), r * math.sin(t), rng.uniform(0.07, 0.14)), 0.013, mat, 0.6, 1)
    return k


def pebbles(seed=1):
    k, rng = Kit("pebbles"), random.Random(seed)
    stone = material("rock", (138, 124, 100), (92, 82, 68), scale=2.6, contrast=0.8, bump=1.0, bump_scale=12,
                     dirt=0.75, dirt_color=(58, 52, 36), wear=0.3, roughness=0.95)
    for i in range(6):
        k.ball((rng.gauss(0, 0.1), rng.gauss(0, 0.1), 0.01), rng.uniform(0.015, 0.05), stone, rng.uniform(0.5, 0.9), 1)
    return k


def shrub(seed=1):
    k, rng, mats = Kit("shrub"), random.Random(seed), leaf_mats("tree")
    blobs = [(rng.gauss(0, 0.06), rng.gauss(0, 0.06), rng.uniform(0.05, 0.12), rng.uniform(0.06, 0.1)) for _ in range(4)]
    k.leaves(blobs, 420, 0.024, mats, seed)
    return k
