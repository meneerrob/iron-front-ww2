"""Boerderijen, dorp en molen, zoals rond 1940 op het platteland. Maten in cellen."""
import math
import random

from mathutils import Matrix

from homestead import anchors, firewood_side, gutter, ivy, life, weathered_wall
from scenery import leaf_mats, tiled_roof, window
from studio import Kit, material


def paints():
    return {
        "brick": material("brick", (156, 90, 66), (140, 78, 58), scale=16, contrast=0.3, dirt=0.8, bump=0.6, bump_scale=34, streaks=0.3, streak_scale=9),
        "brick2": material("brick2", (134, 95, 75), (120, 84, 67), scale=16, contrast=0.3, dirt=0.8, bump=0.6, bump_scale=34, streaks=0.3, streak_scale=9),
        "plaster": material("plaster", (208, 200, 178), (182, 170, 142), scale=2.2, contrast=0.6, dirt=0.85, bump=0.4, bump_scale=14, streaks=0.4, streak_scale=8),
        "plinth": material("plinth", (74, 70, 64), (56, 52, 48), scale=6, dirt=0.6),
        "stone": material("stone", (150, 142, 126), (118, 110, 96), scale=9, bump=0.8, bump_scale=14),
        "tar": material("tar", (66, 58, 50), (46, 42, 38), scale=5, contrast=0.8, dirt=0.4, bump=0.5, bump_scale=30, wear=0.3, streaks=0.4, streak_scale=14, dust=0.2),
        "timber": material("timber", (104, 78, 52), (76, 56, 38), scale=9),
        "char": material("char", (44, 38, 34), (26, 24, 22), scale=9, dirt=0.2),
        "white": material("frame", (214, 208, 192), scale=7),
        "green": material("farm_green", (58, 92, 62), (44, 72, 48), scale=6, wear=0.4, streaks=0.3, streak_scale=16, chips=0.5, chip_size=0.004),
        "blue": material("farm_blue", (74, 98, 116), (56, 76, 92), scale=6, wear=0.4, streaks=0.3, streak_scale=16, chips=0.5, chip_size=0.004),
        "red": material("tiles", (152, 77, 52), (128, 63, 45), scale=6, contrast=0.4, dirt=0.5, bump=0.2),
        "slate": material("slate", (88, 94, 102), (64, 70, 78), scale=5, contrast=0.7, dirt=0.4),
        "thatch": material("thatch", (152, 130, 90), (116, 104, 66), scale=3.2, contrast=0.35, roughness=1, dirt=0.4, bump=1.0, bump_scale=52),
        "ridge": material("ridge", (112, 94, 64), (82, 68, 46), scale=9, roughness=1, bump=1.0, bump_scale=40),
        "hay": material("hay", (190, 158, 86), (168, 136, 72), scale=12, contrast=0.1, roughness=1, dirt=0.3, bump=1.0, bump_scale=60),
        "glass": material("glass_dark", (44, 54, 62), roughness=0.1, dirt=0.1, bump=0),
        "yard": material("yard", (142, 128, 106), (108, 96, 78), scale=5, bump=0.8, bump_scale=30),
    }


def swapped(kit):
    """Verwisselt x en y, voor dezelfde gebouwen in de andere richting."""
    kit.root.matrix_world = Matrix(((0, -1, 0, 0), (-1, 0, 0, 0), (0, 0, 1, 0), (0, 0, 0, 1)))
    return kit


def walls(k, x0, x1, y0, y1, wall, ridge, mat, m):
    k.box(x0 - 0.02, x1 + 0.02, y0 - 0.02, y1 + 0.02, 0, 0.1, m["plinth"])
    k.box(x0, x1, y0, y1, 0.08, wall, mat, bevel=0.006)
    if ridge:
        mid = (y0 + y1) / 2
        k.loft([[(x, y0, wall - 0.01), (x, y1, wall - 0.01), (x, mid, ridge - 0.02)] for x in (x0, x1)], mat)
    kind = {"brick": "brick", "brick2": "brick", "plaster": "plaster"}.get(mat.name)
    if kind:
        weathered_wall(k, x0, x1, y0, y1, wall, kind, int(x0 * 41 + x1 * 17 + wall * 29))
    if kind == "brick" and wall > 0.75:
        anchors(k, x1, y0, y1, wall - 0.05)


def tiled(k, x0, x1, y0, y1, wall, ridge, mat, m, over=0.08, has_gutter=True):
    mid = (y0 + y1) / 2
    for side in (y0 - over, y1 + over):
        drop = (ridge - wall) * over / (mid - y0)
        tiled_roof(k, x0 - over, x1 + over, mid, side, ridge + 0.02, wall - drop + 0.02, mat)
        k.poly([(x0 - over, mid, ridge), (x1 + over, mid, ridge), (x1 + over, side, wall - drop), (x0 - over, side, wall - drop)],
               [(0, 1, 2, 3)], m["timber"])
    k.tube((x0 - over, mid, ridge + 0.03), (x1 + over, mid, ridge + 0.03), 0.032, 0.032, mat, 10)
    # Naden tussen de nokvorsten en een windveer langs de kopgevel.
    count = int((x1 - x0 + 2 * over) / 0.12)
    for i in range(1, count):
        x = x0 - over + i * (x1 - x0 + 2 * over) / count
        k.tube((x - 0.006, mid, ridge + 0.03), (x + 0.006, mid, ridge + 0.03), 0.037, 0.037, mat, 10)
    drop = (ridge - wall) * over / (mid - y0)
    for side in (y0 - over, y1 + over):
        k.tube((x1 + over, mid, ridge), (x1 + over, side, wall - drop), 0.016, 0.016, m["timber"], 4)
    if has_gutter:
        gutter(k, x0 - over, x1 + over, y1 + over + 0.012, wall - drop - 0.004, y1)


def thatched(k, x0, x1, y0, y1, wall, ridge, m, hip=0.35, over=0.12):
    """Dik rieten dak met schuine einden."""
    mid = (y0 + y1) / 2
    a, b, c, d = x0 - over, x1 + over, y0 - over, y1 + over
    low = wall - 0.1
    rings = []
    for f, z in ((0.0, low), (0.0, low + 0.09), (0.5, None), (0.97, None), (1.0, ridge)):
        z = low + 0.09 + (ridge - low - 0.09) * f if z is None else z
        bulge = 0.03 * math.sin(math.pi * f)
        rings.append([(a + hip * f - bulge, c + (mid - c) * f - bulge, z), (b - hip * f + bulge, c + (mid - c) * f - bulge, z),
                      (b - hip * f + bulge, d + (mid - d) * f + bulge, z), (a + hip * f - bulge, d + (mid - d) * f + bulge, z)])
    k.loft(rings, m["thatch"], bevel=0.02)
    k.tube((a + hip - 0.02, mid, ridge), (b - hip + 0.02, mid, ridge), 0.05, 0.05, m["ridge"], 10)
    # Nok met houten spelden.
    run = d - mid
    base = low + 0.09
    slope = math.hypot(run, ridge - base)
    ny, nz = (ridge - base) / slope, run / slope
    at = lambda x, f, up=0.0: (x, d - run * f + 0.03 * math.sin(math.pi * f) + ny * up, base + (ridge - base) * f + nz * up)
    left, right = a + hip + 0.03, b - hip - 0.03
    k.poly([at(left - 0.06, 0.8, 0.012), at(right + 0.06, 0.8, 0.012), at(right, 0.99, 0.03), at(left, 0.99, 0.03)], [(0, 1, 2, 3)], m["ridge"])
    for f in (0.82, 0.9):
        k.tube(at(left - 0.04, f, 0.02), at(right + 0.04, f, 0.02), 0.007, 0.007, m["timber"], 5)
    count = max(3, int((right - left) / 0.13))
    for i in range(count):
        x, w = left + (right - left) * i / count, (right - left) / count
        k.tube(at(x, 0.82, 0.021), at(x + w, 0.9, 0.021), 0.006, 0.006, m["timber"], 5)
        k.tube(at(x + w, 0.82, 0.021), at(x, 0.9, 0.021), 0.006, 0.006, m["timber"], 5)


def chimney(k, x, y, z0, z1, m, size=0.1):
    k.box(x - size, x + size, y - size, y + size, z0, z1, m["brick2"], bevel=0.008)
    k.box(x - size - 0.02, x + size + 0.02, y - size - 0.02, y + size + 0.02, z1, z1 + 0.04, m["stone"])
    soot = material("soot", (58, 48, 44), (42, 36, 34), scale=10, dirt=0.2)
    k.box(x - size - 0.006, x + size + 0.006, y - size - 0.006, y + size + 0.006, z1 - 0.1, z1 - 0.075, m["brick"], bevel=0.003)
    k.box(x - size - 0.002, x + size + 0.002, y - size - 0.002, y + size + 0.002, z1 - 0.045, z1, soot, bevel=0.003)
    rng = random.Random(int(x * 71 + z1 * 43))
    loose = material("brick_loose0", (182, 112, 84), (150, 90, 68), scale=12, dirt=0.4)
    for _ in range(int((z1 - z0) * 26)):
        a, z = rng.uniform(-size + 0.01, size - 0.06), z0 + round(rng.uniform(0, z1 - z0 - 0.14) / 0.026) * 0.026
        if rng.random() < 0.5:
            k.box(x + a, x + a + 0.05, y + size - 0.01, y + size + 0.004, z, z + 0.019, loose, bevel=0)
        else:
            k.box(x + size - 0.01, x + size + 0.004, y + a, y + a + 0.05, z, z + 0.019, loose, bevel=0)
    for d in ((-size * 0.45, size * 0.45) if size >= 0.09 else (0,)):
        k.tube((x + d, y, z1 + 0.04), (x + d, y, z1 + 0.13), 0.034, 0.028, m["red"], 10)
        k.tube((x + d, y, z1 + 0.125), (x + d, y, z1 + 0.135), 0.034, 0.034, soot, 10)


def door(k, a0, a1, height, face, at, mat, m, arch=False):
    """Deur met planken; face als bij window."""
    def box(b0, b1, out0, out1, z0, z1, paint):
        if face == "y":
            k.box(b0, b1, at + out0, at + out1, z0, z1, paint, bevel=0.003)
        else:
            k.box(at + out0, at + out1, b0, b1, z0, z1, paint, bevel=0.003)
    box(a0 - 0.03, a1 + 0.03, -0.01, 0.015, 0.02, height + 0.03, m["white"])
    planks = max(2, round((a1 - a0) / 0.07))
    for i in range(planks):
        w = (a1 - a0) / planks
        box(a0 + w * i + 0.003, a0 + w * (i + 1) - 0.003, 0, 0.022, 0.03, height, mat)
    iron = material("hinge", (52, 50, 48), metallic=0.4, roughness=0.5)
    for z in (height * 0.25, height * 0.75):
        box(a0, a1, 0.015, 0.03, z - 0.012, z + 0.012, mat)
        box(a0 + 0.005, a0 + (a1 - a0) * 0.6, 0.028, 0.034, z - 0.005, z + 0.005, iron)
    box(a1 - 0.035, a1 - 0.02, 0.02, 0.042, height * 0.46, height * 0.52, iron)
    # Uitgesleten stoep.
    box(a0 - 0.05, a1 + 0.05, 0.0, 0.09, 0, 0.026, m["stone"])


def farmhouse():
    """Langgevelboerderij: woonhuis en stal onder één rieten dak (4x2)."""
    k, m = Kit("farm"), paints()
    x0, x1, y0, y1, wall, ridge = 0.2, 3.8, 0.28, 1.72, 0.52, 1.36
    walls(k, x0, x1, y0, y1, wall, 0, m["brick"], m)
    thatched(k, x0, x1, y0, y1, wall, ridge, m, 0.5)
    for x in (2.42, 2.78, 3.42):
        window(k, x, y1, 0.17, 0.17, 0.2, "y", m["white"], m["glass"], m["green"])
    door(k, 3.12, 3.28, 0.4, "y", y1, m["green"], m)
    door(k, 0.86, 1.36, 0.42, "y", y1, m["green"], m)
    door(k, 1.72, 1.88, 0.38, "y", y1, m["green"], m)
    for x in (0.42, 1.52, 2.06):
        window(k, x, y1, 0.27, 0.12, 0.09, "y", m["white"], m["glass"])
    for y in (0.55, 1.18):
        window(k, x1, y, 0.17, 0.17, 0.2, "x", m["white"], m["glass"], m["green"])
    chimney(k, 3.0, 1.0, 1.1, 1.62, m)
    k.box(0.1, 3.9, y1 + 0.02, y1 + 0.2, 0, 0.02, m["yard"], bevel=0)
    k.tube((2.2, y1 + 0.1, 0), (2.2, y1 + 0.1, 0.18), 0.06, 0.06, m["timber"], 14, bevel=0.004)
    k.box(0.3, 0.62, y1 + 0.05, y1 + 0.17, 0, 0.13, m["timber"])
    k.leaves([(3.55 + 0.05 * i, y1 + 0.05, 0.12 + 0.08 * i, 0.08) for i in range(4)], 500, 0.02, leaf_mats("hedge"), 4)
    life(k, y1, [("bench", 2.76), ("churns", 1.44), ("tools", 0.68), ("wheel", 2.42), ("pots", 3.36)], 3)
    firewood_side(k, x1, 0.6, 2, 0.5)
    return k


def barn():
    """Zwart geteerde schuur met pannendak en open deur (3x2)."""
    k, m = Kit("barn"), paints()
    x0, x1, y0, y1, wall, ridge = 0.2, 2.8, 0.2, 1.8, 0.56, 1.3
    walls(k, x0, x1, y0, y1, wall, ridge, m["tar"], m)
    for i in range(24):
        x = x0 + (x1 - x0) * (i + 0.5) / 24
        k.box(x - 0.008, x + 0.008, y1, y1 + 0.012, 0.1, wall, m["tar"], bevel=0)
    mid = (y0 + y1) / 2
    for i in range(15):
        y = y0 + (y1 - y0) * (i + 0.5) / 15
        top = wall + (ridge - wall) * (1 - abs(y - mid) / (mid - y0))
        k.box(x1, x1 + 0.012, y - 0.008, y + 0.008, 0.1, top - 0.03, m["tar"], bevel=0)
    tiled(k, x0, x1, y0, y1, wall, ridge, m["red"], m)
    door(k, mid - 0.32, mid + 0.32, 0.62, "x", x1 + 0.01, m["green"], m)
    k.box(x1 + 0.005, x1 + 0.03, mid - 0.13, mid + 0.13, 0.82, 1.04, m["char"])
    k.ball((x1 + 0.02, mid, 0.84), (0.1, 0.13), m["hay"], 0.8, 2)
    door(k, 0.5, 1.0, 0.46, "y", y1 + 0.005, m["green"], m)
    for x in (1.4, 2.1):
        window(k, x, y1 + 0.01, 0.28, 0.14, 0.12, "y", m["white"], m["glass"])
    for x, y, r in ((1.36, 1.92, 0.07), (1.56, 1.9, 0.055)):
        k.tube((x, y, 0), (x, y, r * 2.6), r, r, m["timber"], 14, bevel=0.004)
    k.ball((2.5, 1.92, 0.02), (0.18, 0.09), m["hay"], 1.1, 3)
    life(k, y1, [("wheel", 0.24), ("tools", 1.12), ("sacks", 1.72)], 5)
    ivy(k, x1, y0 + 0.18, 0.62, 0.3, 4, "x")
    return k


def hayrick():
    """Hooiberg: vier palen met een kap die in hoogte verstelbaar is (2x2)."""
    k, m = Kit("hayrick"), paints()
    c = 1.0
    k.tube((c, c, 0), (c, c, 0.72), 0.52, 0.56, m["hay"], 28)
    k.ball((c, c, 0.7), 0.55, m["hay"], 0.35, 4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            k.tube((c + sx * 0.52, c + sy * 0.52, 0), (c + sx * 0.52, c + sy * 0.52, 1.38), 0.032, 0.026, m["timber"], 10)
    base, top = [], []
    for i in range(8):
        t = math.pi / 8 + 2 * math.pi * i / 8
        base.append((c + 0.78 * math.cos(t), c + 0.78 * math.sin(t)))
        top.append((c + 0.03 * math.cos(t), c + 0.03 * math.sin(t)))
    k.loft([[(x, y, 0.98) for x, y in base], [(x, y, 1.05) for x, y in base],
            [((x + tx) / 2 + (x - c) * 0.06, (y + ty) / 2 + (y - c) * 0.06, 1.33) for (x, y), (tx, ty) in zip(base, top)],
            [(x, y, 1.56) for x, y in top]], m["thatch"], bevel=0.02)
    k.ball((1.5, 1.62, 0.0), (0.24, 0.16), m["hay"], 1.0, 3)
    k.tube((1.68, 1.42, 0), (1.28, 1.36, 0.95), 0.012, 0.012, m["timber"], 6)
    return k


def stepped_gable(k, x, y0, y1, wall, ridge, mat, m, steps=5, depth=0.08):
    mid = (y0 + y1) / 2
    for i in range(steps):
        half = (mid - y0 + 0.03) * (1 - i / steps)
        z = wall + (ridge - wall + 0.08) * i / steps
        k.box(x - depth, x, mid - half, mid + half, z - 0.02, z + (ridge - wall + 0.08) / steps, mat, bevel=0.004)
        k.box(x - depth - 0.012, x + 0.012, mid - half - 0.012, mid + half + 0.012,
              z + (ridge - wall + 0.08) / steps, z + (ridge - wall + 0.08) / steps + 0.022, m["stone"], bevel=0.003)


def townhouse(style=0):
    """Dorpshuizen met verdieping: trapgevel, winkel of gepleisterd (2x2)."""
    k, m = Kit("town"), paints()
    mat = (m["brick"], m["brick2"], m["plaster"])[style]
    paint = (m["green"], m["blue"], m["timber"])[style]
    x0, x1, y0, y1, wall, ridge = 0.18, 1.82, 0.24, 1.76, 0.98, 1.62
    mid = (y0 + y1) / 2
    walls(k, x0, x1, y0, y1, wall, ridge, mat, m)
    tiled(k, x0, x1 - (0.07 if style == 0 else 0), y0, y1, wall, ridge, (m["red"], m["slate"], m["red"])[style], m, 0.05 if style == 0 else 0.08)
    if style == 0:
        stepped_gable(k, x1 + 0.02, y0, y1, wall, ridge, mat, m)
    for z in (0.22, 0.64):
        for y in ((0.42, 1.38) if z < 0.5 else (0.42, 0.9, 1.38)):
            window(k, x1 + (0.02 if style == 0 else 0), y, z, 0.17, 0.25, "x", m["white"], m["glass"], paint if style == 2 else None)
        for x in (0.4, 1.0, 1.44):
            if z > 0.5 or x != 1.0 or style != 1:
                window(k, x, y1, z, 0.17, 0.25, "y", m["white"], m["glass"], paint if style != 1 else None)
    out = 0.02 if style == 0 else 0
    door(k, mid - 0.1, mid + 0.1, 0.46, "x", x1 + out, paint, m)
    k.box(x1, x1 + 0.13, mid - 0.16, mid + 0.16, 0, 0.05, m["stone"])
    window(k, x1 + out, mid - 0.07, 1.14, 0.14, 0.17, "x", m["white"], m["glass"])
    if style == 1:
        # Winkel met luifel en etalage.
        k.box(0.82, 1.34, y1, y1 + 0.02, 0.16, 0.5, m["white"])
        k.box(0.86, 1.3, y1 + 0.005, y1 + 0.028, 0.2, 0.46, m["glass"])
        k.poly([(0.76, y1, 0.62), (1.4, y1, 0.62), (1.4, y1 + 0.22, 0.52), (0.76, y1 + 0.22, 0.52)], [(0, 1, 2, 3)], m["blue"])
    chimney(k, 0.56, mid - 0.2, 1.3, 1.86, m, 0.09)
    k.box(x0, x1 + 0.12, y1, y1 + 0.16, 0, 0.018, m["yard"], bevel=0)
    life(k, y1, ([("pots", 0.24), ("bicycle", 1.34)], [("crates", 0.3), ("sacks", 1.36)], [("bench", 0.86), ("pots", 1.5)])[style], style + 2)
    if style != 1:
        ivy(k, x0 + 0.12, y1, 0.95, 0.34, style + 3)
    return k


def church():
    """Dorpskerk met toren aan de voorkant (4x2)."""
    k, m = Kit("church"), paints()
    y0, y1, mid = 0.3, 1.7, 1.0
    walls(k, 0.35, 2.75, y0, y1, 0.92, 1.68, m["brick2"], m)
    tiled(k, 0.35, 2.75, y0, y1, 0.92, 1.68, m["slate"], m, 0.07)
    for x in (0.62, 1.14, 1.66, 2.18):
        k.box(x, x + 0.17, y1 - 0.01, y1 + 0.02, 0.28, 0.66, m["white"])
        k.tube((x + 0.085, y1 - 0.01, 0.66), (x + 0.085, y1 + 0.02, 0.66), 0.085, 0.085, m["white"], 20)
        k.box(x + 0.022, x + 0.148, y1, y1 + 0.03, 0.3, 0.66, m["glass"])
        arc = [(x + 0.085 + 0.063 * math.cos(math.pi * i / 10), y1 + 0.031, 0.659 + 0.063 * math.sin(math.pi * i / 10)) for i in range(11)]
        k.poly(arc, [tuple(range(11))], m["glass"])
        k.box(x + 0.3, x + 0.4, y1, y1 + 0.12, 0, 0.66, m["brick2"])
        k.box(x + 0.29, x + 0.41, y1, y1 + 0.13, 0.64, 0.69, m["stone"])
    tx0, tx1, ty0, ty1, top = 2.72, 3.62, 0.55, 1.45, 2.0
    k.box(tx0 - 0.04, tx1 + 0.04, ty0 - 0.04, ty1 + 0.04, 0, 0.16, m["stone"])
    k.box(tx0, tx1, ty0, ty1, 0.1, top, m["brick2"])
    for z in (0.95, 1.45, top - 0.04):
        k.box(tx0 - 0.03, tx1 + 0.03, ty0 - 0.03, ty1 + 0.03, z, z + 0.05, m["stone"])
    cx, cy = (tx0 + tx1) / 2, (ty0 + ty1) / 2
    for face in ("x", "y"):
        for d in (-0.17, 0.17):
            if face == "x":
                k.box(tx1 - 0.005, tx1 + 0.012, cy + d - 0.07, cy + d + 0.07, 1.56, 1.84, m["char"])
            else:
                k.box(cx + d - 0.07, cx + d + 0.07, ty1 - 0.005, ty1 + 0.012, 1.56, 1.84, m["char"])
    k.tube((tx1, cy, 1.22), (tx1 + 0.025, cy, 1.22), 0.13, 0.13, m["white"], 24)
    k.tube((cx, ty1, 1.22), (cx, ty1 + 0.025, 1.22), 0.13, 0.13, m["white"], 24)
    for a, b in (((tx1 + 0.03, cy, 1.22), (tx1 + 0.03, cy + 0.05, 1.3)), ((cx, ty1 + 0.03, 1.22), (cx + 0.06, ty1 + 0.03, 1.28))):
        k.tube(a, b, 0.01, 0.006, m["char"], 6)
    door(k, cy - 0.15, cy + 0.15, 0.56, "x", tx1, m["timber"], m)
    o = 0.06
    k.loft([[(tx0 - o, ty0 - o, top + 0.02), (tx1 + o, ty0 - o, top + 0.02), (tx1 + o, ty1 + o, top + 0.02), (tx0 - o, ty1 + o, top + 0.02)],
            [(cx - 0.26, cy - 0.26, top + 0.3), (cx + 0.26, cy - 0.26, top + 0.3), (cx + 0.26, cy + 0.26, top + 0.3), (cx - 0.26, cy + 0.26, top + 0.3)],
            [(cx - 0.012, cy - 0.012, top + 1.05), (cx + 0.012, cy - 0.012, top + 1.05), (cx + 0.012, cy + 0.012, top + 1.05), (cx - 0.012, cy + 0.012, top + 1.05)]],
           m["slate"])
    k.tube((cx, cy, top + 1.02), (cx, cy, top + 1.24), 0.012, 0.01, m["char"], 6)
    k.box(cx - 0.05, cx + 0.05, cy - 0.008, cy + 0.008, top + 1.14, top + 1.16, m["char"], bevel=0)
    life(k, y1, [("bench", 1.36), ("pots", 0.42)], 6)
    ivy(k, 2.62, y1, 0.8, 0.3, 5)
    ivy(k, tx1, ty0 + 0.12, 1.1, 0.3, 8, "x")
    return k


def windmill():
    """Achtkante korenmolen met rieten kap (2x2)."""
    k, m = Kit("windmill"), paints()
    c = 1.0

    def ring(r, z):
        return [(c + r * math.cos(math.pi / 8 + math.pi * i / 4), c + r * math.sin(math.pi / 8 + math.pi * i / 4), z) for i in range(8)]
    k.loft([ring(0.72, 0), ring(0.7, 0.5)], m["brick"], bevel=0.008)
    k.loft([ring(0.72, 0.5), ring(0.71, 0.55)], m["white"])
    k.loft([ring(0.69, 0.55), ring(0.52, 1.2), ring(0.4, 1.78)], m["thatch"], bevel=0.012)
    k.loft([ring(0.43, 1.76), ring(0.43, 1.82)], m["white"])
    k.ball((c, c, 1.84), (0.44, 0.38), m["thatch"], 0.85, 4)
    door(k, c - 0.11, c + 0.11, 0.4, "x", c + 0.67, m["green"], m)
    for y in (0.62, 1.24):
        window(k, c + 0.665, y, 0.18, 0.12, 0.16, "x", m["white"], m["glass"])
    # De wieken draaien in de game en staan los in sails.py; hub op (c + 0.65, c, 1.96).
    k.tube((c + 0.2, c, 1.96), (c + 0.68, c, 1.96), 0.05, 0.045, m["timber"], 12)
    life(k, 1.62, [("sacks", 0.86), ("wheel", 0.52)], 4)
    # Rieten kraag en balken van de stelling.
    for r, z in ((0.625, 0.86), (0.545, 1.16), (0.47, 1.47)):
        k.loft([ring(r + 0.012, z), ring(r + 0.008, z + 0.018)], m["timber"])
    return k


def ruin():
    """Kapotgeschoten huis (3x2)."""
    k, m, rng = Kit("ruin"), paints(), random.Random(7)
    x0, x1, y0, y1 = 0.25, 2.75, 0.25, 1.75

    def broken(along, a0, a1, at, heights):
        n = len(heights) * 5
        w = (a1 - a0) / n
        for i in range(n):
            f = i / 5
            j = min(int(f), len(heights) - 2) if len(heights) > 1 else 0
            z = heights[j] + (heights[min(j + 1, len(heights) - 1)] - heights[j]) * min(1, f - j) + rng.uniform(-0.05, 0.05)
            a = a0 + w * i
            if z < 0.06:
                continue
            if along == "x":
                k.box(a, a + w + 0.002, at - 0.05, at + 0.05, 0, z, m["brick"], bevel=0.006)
            else:
                k.box(at - 0.05, at + 0.05, a, a + w + 0.002, 0, z, m["brick"], bevel=0.006)
    broken("x", x0, x1, y0, [0.7, 1.05, 0.9, 0.5, 0.75, 0.6])
    broken("y", y0, y1, x0, [0.7, 1.2, 1.25, 0.6])
    broken("x", x0, x1, y1, [0.5, 0.3, 0.12, 0.05, 0.3, 0.5])
    broken("y", y0, y1, x1, [0.65, 0.4, 0.1, 0.45])
    k.box(0.9, 1.12, y0 - 0.02, y0 + 0.07, 0.32, 0.58, m["char"])
    k.box(1.9, 2.1, y0 - 0.02, y0 + 0.07, 0.3, 0.5, m["char"])
    chimney(k, 0.5, 0.95, 0, 1.5, m, 0.11)
    for a, b in (((0.4, 0.5, 0.95), (1.9, 1.3, 0.06)), ((0.9, 0.35, 0.9), (1.3, 1.6, 0.1)), ((2.0, 0.4, 0.6), (2.5, 1.5, 0.08)),
                 ((1.4, 0.7, 0.05), (2.4, 0.95, 0.24))):
        k.tube(a, b, 0.032, 0.028, m["char"], 7)
    for _ in range(130):
        x, y = rng.uniform(0.2, 2.85), rng.uniform(0.35, 1.95)
        s = rng.uniform(0.02, 0.07)
        pile = 0.16 * max(0, 1 - math.hypot(x - 1.5, (y - 1.2) * 1.4))
        k.box(x - s, x + s, y - s * 0.7, y + s * 0.7, pile, pile + s, rng.choice([m["brick"], m["brick2"], m["stone"], m["red"]]), bevel=0.006)
    k.ball((1.5, 1.15, -0.1), (0.8, 0.5), m["brick2"], 0.5, 3)
    return k


def fence(length=4):
    """Houten weidehek langs x."""
    k, m, rng = Kit("fence"), paints(), random.Random(3)
    for i in range(length * 2 + 1):
        x = min(length - 0.03, max(0.03, i * 0.5))
        k.tube((x, 0.5, 0), (x + rng.uniform(-0.01, 0.01), 0.5, 0.32), 0.022, 0.018, m["timber"], 7)
    for z in (0.13, 0.25):
        for i in range(length):
            k.box(i, i + 1, 0.515, 0.532, z + rng.uniform(-0.01, 0.01), z + 0.035, m["timber"], bevel=0.004)
    return k


def stooks():
    """Schoven graan die tegen elkaar staan te drogen (1x1)."""
    k, m = Kit("stooks"), paints()
    for x, y in ((0.3, 0.34), (0.7, 0.62)):
        for i in range(6):
            t = math.pi * i / 3
            a = (x + 0.13 * math.cos(t), y + 0.13 * math.sin(t), 0)
            b = (x + 0.015 * math.cos(t), y + 0.015 * math.sin(t), 0.27)
            k.tube(a, b, 0.05, 0.028, m["hay"], 8)
            k.tube(b, (x + 0.05 * math.cos(t), y + 0.05 * math.sin(t), 0.38), 0.028, 0.055, m["hay"], 8)
    return k
