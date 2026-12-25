"""Puin, ruïnes, munitiedepot en alles wat beweegt op de basis. Maten in cellen."""
import math
import random

import buildings
from countryside import chimney, paints
from hay import halms, heap, straws
from normandy import mats as norman_mats
from homestead import ivy
from scenery import leaf_mats
from studio import Kit, material


def rubble_mats(style):
    """Materialen van een huis: brokken, dakpannen, muur en binnenkant."""
    m = paints() | norman_mats()
    m["ash"] = material("ash", (74, 66, 58), (48, 43, 38), scale=5, contrast=0.9, dirt=0, bump=0.9, bump_scale=14)
    m["iron"] = material("old_iron", (74, 62, 54), (48, 44, 42), scale=8, contrast=0.8, metallic=0.4, roughness=0.6)
    m["board"] = material("board", (134, 104, 70), (92, 70, 48), scale=8, contrast=0.8, dirt=0.6)
    m["cloth"] = material("mattress", (176, 166, 142), (136, 124, 100), scale=5, contrast=0.8, bump=0.8, bump_scale=10)
    if style == "stone":
        m["inner"] = material("inner_stone", (186, 174, 140), (150, 136, 104), scale=3, contrast=0.9, dirt=0.8, streaks=0.6, streak_scale=8)
        return m, (m["lime"], m["quoin"], m["stone"]), m["slate"], m["lime"]
    m["inner"] = material("inner_brick", (160, 170, 142), (124, 132, 108), scale=3, contrast=0.9, dirt=0.8, streaks=0.6, streak_scale=8)
    return m, (m["brick"], m["brick2"], m["brick"], m["stone"]), m["red"], m["brick"]


def ground_dust(k, w, h, rng, style):
    """Grillige vlek stof en gruis onder en rond het puin."""
    dust = material(f"rubble_dust_{style}", (150, 138, 114) if style == "stone" else (138, 108, 86), (104, 92, 74), scale=6, contrast=0.8, dirt=0.4, bump=0.9, bump_scale=16)
    points, n = [(w / 2, h / 2, 0.012)], 48
    for i in range(n):
        t = 2 * math.pi * i / n
        # Superellips, dus een rechthoek met ronde hoeken.
        c, s = math.cos(t), math.sin(t)
        r = (abs(c) ** 4 + abs(s) ** 4) ** -0.25 * rng.uniform(0.88, 1.01)
        points.append((w / 2 + c * r * (w / 2 - 0.06), h / 2 + s * r * (h / 2 - 0.06), 0.006))
    k.poly(points, [(0, i + 1, (i + 1) % n + 1) for i in range(n)], dust)
    return dust


def scatter(k, rng, w, h, count, pieces, char, mound):
    """Brokken steen, dakresten en balken, hoger naar het midden."""
    for _ in range(count):
        x, y = rng.uniform(0.1, w - 0.1), rng.uniform(0.1, h - 0.1)
        # Veel gruis en hier en daar een groot brok.
        s = 0.012 + 0.052 * rng.random() ** 2.4
        far = max(abs(x - w / 2) / (w / 2), abs(y - h / 2) / (h / 2))
        z = mound * max(0, 1 - far) + rng.uniform(0, 0.02)
        block = k.box(-s, s, -s * 0.6, s * 0.6, 0, s * rng.uniform(0.5, 1.1), rng.choice(pieces), bevel=0.005)
        block.location = (x, -y, z)
        block.rotation_euler = (rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), rng.uniform(0, 3.1))
    for _ in range(int(3 + w * h)):
        x, y, t, n = rng.uniform(0.3, w - 0.3), rng.uniform(0.3, h - 0.3), rng.uniform(0, 6.3), rng.uniform(0.15, 0.36)
        dx, dy = math.cos(t) * n, math.sin(t) * n
        k.tube((x - dx, y - dy, mound * 0.5), (x + dx, y + dy, mound * 0.5 + rng.uniform(0.02, 0.14)), 0.022, 0.017, char, 6)


def planks(k, m, rng, w, h, count, z):
    """Losse planken en latten, gebroken en deels verkoold."""
    for _ in range(count):
        n, wide = rng.uniform(0.1, 0.32), rng.uniform(0.018, 0.034)
        board = k.box(-n, n, -wide, wide, 0, 0.014, rng.choice((m["board"], m["board"], m["char"])), bevel=0.002)
        board.location = (rng.uniform(0.35, w - 0.35), -rng.uniform(0.35, h - 0.35), z * rng.uniform(0.7, 1.1))
        board.rotation_euler = (rng.uniform(-0.3, 0.3), rng.uniform(-0.35, 0.35), rng.uniform(0, 3.1))


def fallen_wall(k, m, rng, x, y, z, w, h, wall, tilt=0.25):
    """Stuk muur dat in één brok is omgevallen."""
    lift, turn = rng.uniform(-tilt, tilt), rng.uniform(0, 3.1)
    for j in range(max(1, int(h / 0.05))):
        shift = rng.uniform(0, 0.05)
        course = k.box(-w / 2 + shift, w / 2 - rng.uniform(0, 0.06), j * 0.05 - h / 2, j * 0.05 - h / 2 + 0.047, 0, 0.07, wall, bevel=0.005)
        course.location = (x, -y, z)
        course.rotation_euler = (lift, rng.uniform(-0.03, 0.03), turn)


def tiles_heap(k, rng, x, y, z, roof, count=34, spread=0.24):
    """Hoopje dakpannen of leien."""
    for _ in range(count):
        a, r = rng.uniform(0, 6.3), abs(rng.gauss(0, spread))
        tile = k.box(-0.032, 0.032, -0.024, 0.024, 0, 0.009, roof, bevel=0.002)
        tile.location = (x + r * math.cos(a), -(y + r * math.sin(a)), z + max(0.0, 0.08 - r * 0.3) + rng.uniform(0, 0.02))
        tile.rotation_euler = (rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), rng.uniform(0, 3.1))


def bed(k, m, x, y, z, turn=0.3):
    """IJzeren ledikant tussen het puin."""
    parts = [k.box(-0.24, 0.24, -0.11, 0.11, 0.07, 0.11, m["cloth"], bevel=0.02)]
    for a, top in ((-0.25, 0.24), (0.25, 0.17)):
        parts += [k.tube((a, b, 0), (a, b, top), 0.011, 0.011, m["iron"], 6) for b in (-0.11, -0.04, 0.04, 0.11)]
        parts.append(k.tube((a, -0.11, top), (a, 0.11, top), 0.012, 0.012, m["iron"], 6))
    for part in parts:
        part.location = (x, -y, z)
        part.rotation_euler = (0.08, -0.12, turn)


def stove(k, m, x, y, z):
    """Omgevallen potkachel met pijp."""
    k.tube((x, y, z), (x + 0.03, y + 0.02, z + 0.2), 0.07, 0.06, m["iron"], 14, bevel=0.01)
    k.tube((x + 0.03, y + 0.02, z + 0.2), (x + 0.04, y + 0.03, z + 0.22), 0.075, 0.07, m["iron"], 14)
    k.tube((x + 0.05, y, z + 0.18), (x + 0.3, y + 0.12, z + 0.03), 0.022, 0.022, m["iron"], 8)


def broken_wall(k, m, rng, along, a0, a1, at, heights, wall, inside=1, openings=()):
    """Muur die in lagen steen is afgebrokkeld. Heights is de hoogte op gelijke afstanden,
    inside de kant (1 of -1) waar nog stucwerk zit, openings zijn ramen (begin, eind, onder, boven)."""
    def put(b0, b1, near, far, z0, z1, mat, bevel=0.003):
        k.box(*((b0, b1, near, far) if along == "x" else (near, far, b0, b1)), z0, z1, mat, bevel=bevel)
    n = max(2, round((a1 - a0) / 0.075))
    step, wander, course = (a1 - a0) / n, 0.0, 0.052
    for i in range(n):
        f = i / (n - 1) * (len(heights) - 1)
        j = min(int(f), len(heights) - 2)
        wander = max(-0.12, min(0.12, wander + rng.uniform(-0.06, 0.06)))
        z = round((heights[j] + (heights[j + 1] - heights[j]) * (f - j) + wander) / course) * course
        a = a0 + step * i
        gap = next((o for o in openings if o[0] < a + step / 2 < o[1]), None)
        for low, high in (((0, z),) if gap is None else ((0, min(z, gap[2])), (gap[3], z))):
            if high - low < 0.04:
                continue
            put(a, a + step + 0.001, at - 0.055, at + 0.055, low, high, wall)
            plaster = min(high, z - rng.uniform(0.06, 0.24))
            if plaster - low > 0.05 and rng.random() < 0.86:
                near = at + inside * 0.055
                put(a, a + step + 0.001, min(near, near + inside * 0.012), max(near, near + inside * 0.012), low, plaster, m["inner"], 0)
        # Losse stenen op de afgebroken rand, soms geblakerd.
        if z > 0.1 and rng.random() < 0.6:
            put(a + 0.012, a + step * rng.uniform(0.6, 0.95), at - 0.04, at + rng.uniform(0.01, 0.045), z, z + course * 0.9, m["char"] if rng.random() < 0.35 else wall)
        elif z > 0.45:
            put(a, a + step, at - 0.057, at + 0.057, z - 0.05, z + 0.003, m["char"], 0.002)
    for b0, b1, low, high in openings:
        put(b0 - 0.03, b1 + 0.03, at - 0.075, at + 0.075, low - 0.035, low, m["quoin"])
        put(b0 - 0.05, b1 + 0.05, at - 0.062, at + 0.062, high, high + 0.045, m["quoin"])
        # Kapot raam: een half kozijn en een scherf.
        put(b0, b0 + 0.018, at - 0.02, at + 0.02, low, high, m["white"], 0.002)
        put(b0, b0 + (b1 - b0) * 0.6, at - 0.015, at + 0.015, (low + high) / 2 - 0.008, (low + high) / 2 + 0.008, m["white"], 0.002)


def rubble(w, h, style="stone"):
    """Laag puin waar troepen overheen kunnen."""
    rng = random.Random(w * 31 + h * 7 + len(style))
    m, pieces, roof, wall = rubble_mats(style)
    k = Kit("rubble")
    dust = ground_dust(k, w, h, rng, style)
    k.ball((w / 2, h / 2, -0.03), (w * 0.4, h * 0.4), dust, 0.11, 4)
    for _ in range(int(w * h * 1.5)):
        k.ball((rng.uniform(0.5, w - 0.5), rng.uniform(0.5, h - 0.5), -0.03), rng.uniform(0.16, 0.36), rng.choice([dust, dust, m["ash"]]), 0.34, 3)
    # Resten van de muren, nergens hoger dan een kniehoge drempel en met grote gaten.
    for along, length, at, inside in (("x", w, 0.2, 1), ("x", w, h - 0.2, -1), ("y", h, 0.2, 1), ("y", h, w - 0.2, -1)):
        heights = [rng.choice((-0.1, -0.1, 0.0, 0.06, 0.14, 0.26)) for _ in range(length * 2 + 1)]
        broken_wall(k, m, rng, along, 0.2, length - 0.2, at, heights, wall, inside)
    for _ in range(int(w * h * 0.6)):
        fallen_wall(k, m, rng, rng.uniform(0.6, w - 0.6), rng.uniform(0.6, h - 0.6), 0.05, rng.uniform(0.2, 0.42), rng.uniform(0.14, 0.26), wall)
    for _ in range(int(w * h * 0.5) + 1):
        tiles_heap(k, rng, rng.uniform(0.5, w - 0.5), rng.uniform(0.5, h - 0.5), 0.06, roof)
    scatter(k, rng, w, h, int(80 * w * h), [*pieces, *pieces, roof, m["inner"], m["ash"]], m["char"], 0.1)
    planks(k, m, rng, w, h, int(w * h * 1.6), 0.13)
    if w * h > 4:
        bed(k, m, w * 0.62, h * 0.4, 0.07, 0.5)
    else:
        stove(k, m, w * 0.6, h * 0.45, 0.06)
    return k


def burnt_house(w, h, seed, style):
    """Uitgebrand huis: de achtermuren staan nog, met resten van vloer en huisraad."""
    rng = random.Random(seed)
    m, pieces, roof, wall = rubble_mats(style)
    k = Kit("ruin")
    dust = ground_dust(k, w, h, rng, style)
    e, right, front = 0.24, w - 0.24, h - 0.24
    k.box(e, right, e, front, 0, 0.022, m["ash"])
    for i in range(int((right - e) / 0.075)):  # wat over is van de houten vloer
        x = e + 0.06 + i * 0.075
        if rng.random() < 0.6:
            y0, y1 = rng.uniform(e + 0.05, h * 0.4), rng.uniform(h * 0.5, front - 0.05)
            k.box(x, x + 0.07, y0, y1, 0.02, 0.036, m["char"] if rng.random() < 0.4 else m["board"], bevel=0.002)
    k.ball((w * 0.55, h * 0.52, -0.02), (w * 0.3, h * 0.3), dust, 0.16, 3)
    spots = [0.62 + i * 0.78 for i in range(w) if 0.62 + i * 0.78 < w - 0.55]
    broken_wall(k, m, rng, "x", e, right, e, [0.95, 1.2, 1.0, 0.62, 0.9, 0.7, 0.4][: 2 * w + 1], wall, 1, [(x, x + 0.2, 0.3, 0.6) for x in spots])
    broken_wall(k, m, rng, "y", e, front, e, [0.95, 1.4, 1.5, 0.75][: h + 2], wall, 1, [(h * 0.62, h * 0.62 + 0.18, 0.3, 0.6)])
    broken_wall(k, m, rng, "x", e, right, front, [0.62, 0.36, 0.1, 0.0, 0.26, 0.46][: 2 * w], wall, -1)
    broken_wall(k, m, rng, "y", e, front, right, [0.38, 0.52, 0.1, 0.44][: h + 2], wall, -1)
    # Aanzet van de verdieping: balken uit de achtermuur en een hoekje vloer.
    for i in range(int((right - e) / 0.2)):
        x = e + 0.12 + i * 0.2
        if rng.random() < 0.7:
            k.box(x, x + 0.04, e, e + rng.uniform(0.12, 0.5 if i < 3 else 0.24), 0.68, 0.73, m["char"], bevel=0.004)
    for i in range(5):
        k.box(e + 0.05, e + rng.uniform(0.4, 0.75), e + 0.06 + i * 0.07, e + 0.125 + i * 0.07, 0.73, 0.746, m["board"], bevel=0.002)
    chimney(k, 0.42, h / 2, 0, 1.75, m, 0.12)
    k.box(0.53, 0.56, h / 2 - 0.09, h / 2 + 0.09, 0.03, 0.22, m["char"], bevel=0.01)
    for _ in range(3 + w):
        a = (rng.uniform(0.35, w - 0.6), 0.32, rng.uniform(0.55, 0.9))
        b = (a[0] + rng.uniform(-0.3, 0.6), rng.uniform(h * 0.55, h - 0.35), rng.uniform(0.05, 0.2))
        k.tube(a, b, 0.026, 0.02, m["char"], 7)
    fallen_wall(k, m, rng, w * 0.66, h * 0.62, 0.08, 0.5, 0.3, wall)
    tiles_heap(k, rng, w * 0.5, h * 0.72, 0.03, roof, 60, 0.3)
    tiles_heap(k, rng, w * 0.8, h * 0.4, 0.05, roof, 40)
    scatter(k, rng, w, h, int(60 * w * h), [*pieces, *pieces, roof, m["inner"]], m["char"], 0.12)
    planks(k, m, rng, w, h, 4 + w * 2, 0.12)
    bed(k, m, w * 0.62, h * 0.32, 0.05, -0.25)
    stove(k, m, 0.72, h * 0.72, 0.04)
    # Onkruid neemt de plek al over.
    ivy(k, right - 0.3, front + 0.06, 0.34, 0.4, seed)
    weeds = [(rng.uniform(0.2, w - 0.2), h - 0.14 + rng.uniform(-0.04, 0.05), 0.03, 0.05) for _ in range(5 + w)]
    weeds += [(w - 0.14 + rng.uniform(-0.04, 0.05), rng.uniform(0.2, h - 0.2), 0.03, 0.05) for _ in range(3 + h)]
    k.leaves(weeds, 40 * len(weeds), 0.02, leaf_mats("hedge"), seed)
    return k


def stone_ruin(w=3, h=2, seed=3):
    return burnt_house(w, h, seed, "stone")


def shell(k, m, x, y, z, r=0.035, length=0.22):
    """Granaat rechtop."""
    brass = material("brass", (188, 146, 70), (150, 112, 52), scale=9, metallic=0.5, roughness=0.4, dirt=0.4)
    k.tube((x, y, z), (x, y, z + length * 0.62), r, r, brass, 12)
    k.tube((x, y, z + length * 0.62), (x, y, z + length), r * 0.92, r * 0.2, m["olive"], 12)


def ammunition_depot():
    """Twee met aarde bedekte bunkers en open stapels munitie (3x2)."""
    m, k, rng = buildings.mats(), Kit("ammo"), random.Random(9)
    buildings.pad(k, m, 3, 2, "earth")
    grass = leaf_mats("hedge")
    turf = material("turf", (92, 102, 50), (70, 86, 38), scale=6, contrast=0.8, dirt=0.3, bump=1.0, bump_scale=18)
    for y in (0.5, 1.42):
        # Aarden wal met een betonnen front.
        rings = []
        for x, r, z in ((0.14, 0.3, 0.2), (0.3, 0.41, 0.42), (0.8, 0.44, 0.52), (1.4, 0.43, 0.52), (1.62, 0.4, 0.5)):
            rings.append([(x, y - r * math.cos(math.pi * j / 14), 0.02 + z * math.sin(math.pi * j / 14)) for j in range(15)])
        k.loft(rings, turf, smooth=True)
        blobs = [(rng.uniform(0.35, 1.5), y + rng.uniform(-0.26, 0.26), rng.uniform(0.3, 0.46), 0.1) for _ in range(9)]
        k.leaves(blobs, 520, 0.018, grass, int(y * 10))
        k.box(1.58, 1.68, y - 0.42, y + 0.42, 0.03, 0.46, m["pad"], bevel=0.02)
        k.box(1.6, 1.67, y - 0.24, y + 0.24, 0.44, 0.62, m["pad"], bevel=0.02)
        for s in (-1, 1):
            k.box(1.68, 1.705, y + s * 0.095 - 0.09, y + s * 0.095 + 0.09, 0.05, 0.4, m["olive2"], bevel=0.006)
            k.box(1.705, 1.72, y + s * 0.03 - 0.008, y + s * 0.03 + 0.008, 0.2, 0.26, m["steel"], bevel=0.002)
        k.box(1.705, 1.715, y - 0.16, y - 0.02, 0.3, 0.37, m["yellow"], bevel=0.001)
        k.tube((0.7, y, 0.5), (0.7, y, 0.68), 0.035, 0.035, m["steel"], 10)
        k.tube((0.7, y, 0.67), (0.7, y, 0.71), 0.055, 0.05, m["steel"], 10)
    for x in range(3):
        for y in range(4):
            shell(k, m, 2.05 + x * 0.085, 0.3 + y * 0.085, 0.05)
    k.box(2.0, 2.27, 0.25, 0.61, 0.03, 0.055, m["wood"], bevel=0.003)
    for x, y, z, s in ((2.42, 0.24, 0.04, 0.24), (2.42, 0.5, 0.04, 0.24), (2.68, 0.3, 0.04, 0.2), (2.44, 0.36, 0.25, 0.22), (1.95, 1.0, 0.04, 0.2)):
        buildings.crate(k, m, x, y, z, s)
    for layer in range(3):
        for i in range(5 - layer):
            y = 1.32 + layer * 0.042 + i * 0.084
            k.tube((2.05, y, 0.08 + layer * 0.07), (2.4, y, 0.08 + layer * 0.07), 0.04, 0.038, m["olive"], 12)
            k.tube((2.4, y, 0.08 + layer * 0.07), (2.52, y, 0.08 + layer * 0.07), 0.038, 0.008, m["steel"], 12)
    buildings.sandbags(k, m, [(2.86, 0.24 + i * 0.14, math.pi / 2) for i in range(5)], 3)
    buildings.sandbags(k, m, [(2.86, 1.2 + i * 0.14, math.pi / 2) for i in range(5)], 3)
    buildings.worn_pad(k, m, 3, 2, 13, slabs=False)
    buildings.camo_net(k, m, ((1.9, 0.12), (2.95, 0.95)), 0.74, 0.07, 9)
    for y in (0.5, 1.42):
        # Zandzakken op het front, een lamp en een brandblusser naast de deur.
        buildings.sandbags(k, m, [(1.63, y - 0.36 + i * 0.13, math.pi / 2) for i in range(2)], 1)
        for i in range(6):
            k.ball((1.63, y - 0.18 + i * 0.075, 0.64), (0.045, 0.05), m["sand"], 0.7, 2)
        buildings.wall_lamp(k, m, 1.69, y, 0.5, "x")
        k.box(1.68, 1.7, y - 0.4, y - 0.24, 0.24, 0.36, m["yellow"], bevel=0)
        for s in (-1, 1):
            for z in (0.12, 0.33):
                k.box(1.704, 1.712, y + s * 0.15 - 0.03, y + s * 0.15 + 0.03, z, z + 0.012, m["steel"], bevel=0)
        k.tube((1.75, y + 0.3, 0.05), (1.75, y + 0.3, 0.18), 0.022, 0.018, material("extinguisher", (160, 40, 30), dirt=0.3), 10)
    for i in range(7):  # plankenpad naar de deuren
        k.box(1.74 + i * 0.04, 1.77 + i * 0.04, 0.32, 0.68, 0.045, 0.054, m["wood"], bevel=0.002)
        k.box(1.74 + i * 0.04, 1.77 + i * 0.04, 1.24, 1.6, 0.045, 0.054, m["wood"], bevel=0.002)
    buildings.tarp_over(k, m, 2.42, 2.76, 1.62, 1.9, 0.045, 0.14, "tarp", 7)
    return k


def crane():
    """Draaiend deel van de torenkraan; de mast staat op de oorsprong."""
    m, k, top = buildings.mats(), Kit("crane"), 1.9
    k.tube((0, 0, top - 0.24), (0, 0, top - 0.2), 0.13, 0.13, m["steel"], 18)
    k.box(-0.11, 0.11, 0.08, 0.28, top - 0.22, top, m["yellow"])
    k.box(-0.09, 0.09, 0.275, 0.285, top - 0.15, top - 0.03, m["pane"], bevel=0.002)
    for sx in (-0.045, 0.045):
        k.tube((sx, -0.5, top + 0.02), (sx, 1.75, top + 0.02), 0.012, 0.012, m["yellow"], 6)
    k.tube((0, -0.3, top + 0.12), (0, 1.7, top + 0.1), 0.012, 0.012, m["yellow"], 6)
    for i in range(16):
        y = -0.4 + i * 0.133
        for s in (-1, 1):
            k.tube((s * 0.045, y + (0.133 if s > 0 else 0), top + 0.02), (0, y + 0.066, top + 0.11), 0.007, 0.007, m["yellow"], 5)
    k.tube((0, 0, top), (0, 0, top + 0.4), 0.02, 0.01, m["yellow"], 8)
    k.tube((0, 0, top + 0.38), (0, 1.4, top + 0.11), 0.006, 0.006, m["dark"], 5)
    k.tube((0, 0, top + 0.38), (0, -0.45, top + 0.04), 0.006, 0.006, m["dark"], 5)
    k.box(-0.12, 0.12, -0.55, -0.32, top - 0.18, top + 0.02, m["pad"])
    k.box(-0.07, 0.07, 1.22, 1.38, top - 0.03, top + 0.01, m["steel"])
    k.tube((0, 1.3, top), (0, 1.3, 1.02), 0.006, 0.006, m["dark"], 5)
    buildings.crate(k, m, -0.13, 1.17, 0.78, 0.26)
    return k


def flag(phase, owner="us"):
    """Wapperende vlag; phase loopt van 0 tot 1. De top van de stok is de oorsprong."""
    k, nx, ny, length, height = Kit("flag"), 26, 13, 0.62, 0.33
    names = ("red", "white", "blue", "cloth", "black")
    colors = dict(zip(names, ((166, 42, 44), (228, 224, 212), (42, 56, 108), (122, 128, 134), (30, 30, 32))))
    mats = [material(f"flag_{n}", c, roughness=0.95, dirt=0, bump=0) for n, c in colors.items()]

    def at(i, j):
        u, v = i / nx, j / ny
        wave = math.sin(2 * math.pi * (1.35 * u - phase) + v * 0.5) * 0.055 * u ** 0.7
        return (wave + 0.02 * u, 0.012 + u * length * 0.97, -v * height - 0.05 * u * u + 0.012 * u * math.sin(2 * math.pi * (u * 1.35 - phase) + 1.6))

    def pick(u, v):
        if owner == "us":
            if u < 0.42 and v < 7 / 13:
                star = (int(u / 0.42 * 11) % 2 == 1) and (int(v * 13) % 2 == 1)
                return 1 if star else 2
            return int(v * 13) % 2
        x, y = abs(u - 0.5) * length / height, abs(v - 0.5)
        if min(x, y) < 0.075 and max(x, y) < 0.36:
            return 4
        return 1 if min(x, y) < 0.12 and max(x, y) < 0.36 else 3
    parts = {}
    for i in range(nx):
        for j in range(ny):
            parts.setdefault(pick((i + 0.5) / nx, (j + 0.5) / ny), []).append([at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)])
    for index, quads in parts.items():
        k.poly([p for q in quads for p in q], [tuple(range(4 * n, 4 * n + 4)) for n in range(len(quads))], mats[index])
    return k


# --- Aankleding ---------------------------------------------------------------


def props():
    return norman_mats() | {"wood": material("cart_wood", (138, 106, 70), (104, 78, 50), scale=8, bump=0.5, dirt=0.6)}


def bush(seed=1, kind="hedge"):
    """Stuk heg van één cel, zodat heggen een bocht kunnen volgen."""
    rng, k, mats = random.Random(seed), Kit("bush"), leaf_mats(kind)
    blobs = [(0.5 + rng.uniform(-0.36, 0.36), 0.5 + rng.uniform(-0.36, 0.36), rng.uniform(0.1, 0.34), rng.uniform(0.2, 0.3)) for _ in range(13)]
    for x, y, z, r in blobs:
        k.ball((x, y, z), r * 0.85, mats[3], detail=2)
    k.leaves(blobs, 3000, 0.028, mats, seed)
    return k


def garden(seed=1):
    """Moestuin met rijen groente en een laag hekje (2x2)."""
    rng, k, m = random.Random(seed), Kit("garden"), props()
    soil = material("garden_soil", (100, 76, 50), (78, 58, 38), scale=7, dirt=0, bump=0.9, bump_scale=16)
    greens = leaf_mats("birch")
    for i in range(6):
        y = 0.32 + i * 0.27
        k.ball((1.0, y, -0.01), (0.78, 0.09), soil, 0.55, 3)
        blobs = [(0.32 + j * 0.15 + rng.uniform(-0.02, 0.02), y, 0.05, rng.uniform(0.035, 0.065)) for j in range(10) if rng.random() < 0.88]
        k.leaves(blobs, 300, 0.02, greens[: 2 + i % 2] + greens[2:], seed + i)
    for i in range(12):
        a = 0.12 + i * 0.16
        for x, y in ((a, 0.1), (a, 1.9), (0.1, a), (1.9, a)):
            if rng.random() < 0.9:
                k.tube((x, y, 0), (x, y, rng.uniform(0.16, 0.2)), 0.012, 0.01, m["wood"], 5)
    for x0, y0, x1, y1 in ((0.1, 0.1, 1.9, 0.1), (0.1, 1.9, 1.9, 1.9), (0.1, 0.1, 0.1, 1.9), (1.9, 0.1, 1.9, 1.3)):
        k.tube((x0, y0, 0.13), (x1, y1, 0.13), 0.009, 0.009, m["wood"], 5)
    return k


def monument():
    """Gedenkzuil op een trap, voor het dorpsplein (2x2)."""
    k, m = Kit("monument"), norman_mats()
    for i, r in enumerate((0.78, 0.62, 0.46)):
        k.box(1 - r, 1 + r, 1 - r, 1 + r, i * 0.07, i * 0.07 + 0.07, m["quoin"], bevel=0.012)
    k.box(0.76, 1.24, 0.76, 1.24, 0.21, 0.52, m["lime"], bevel=0.015)
    k.box(0.72, 1.28, 0.72, 1.28, 0.5, 0.56, m["quoin"], bevel=0.012)
    k.loft([[(1 - r, 1 - r, z), (1 + r, 1 - r, z), (1 + r, 1 + r, z), (1 - r, 1 + r, z)] for z, r in ((0.56, 0.16), (1.35, 0.1), (1.47, 0.005))], m["quoin"], bevel=0.006)
    bronze = material("bronze", (86, 98, 78), (66, 76, 62), scale=9, metallic=0.5, roughness=0.5, dirt=0.5)
    k.box(0.86, 1.14, 1.235, 1.25, 0.28, 0.46, bronze, bevel=0.003)
    k.box(1.235, 1.25, 0.86, 1.14, 0.28, 0.46, bronze, bevel=0.003)
    greens, flower = leaf_mats("hedge"), material("poppy", (178, 52, 44), dirt=0, bump=0)
    for x, y in ((0.5, 0.5), (1.5, 0.5), (0.5, 1.5), (1.5, 1.5)):
        k.tube((x, y, 0), (x, y, 0.1), 0.12, 0.13, m["lime"], 16)
        k.leaves([(x, y, 0.15, 0.1)], 160, 0.02, greens, int(x * 9 + y))
        for i in range(8):
            t = i * 0.8
            k.ball((x + 0.07 * math.cos(t), y + 0.07 * math.sin(t), 0.23), 0.016, flower, 0.7, 1)
    return k


def cart():
    """Boerenkar met hooi (2x1)."""
    k, m, rng = Kit("cart"), props(), random.Random(2)
    k.box(0.35, 1.45, 0.26, 0.74, 0.24, 0.28, m["wood"], bevel=0.006)
    for y in (0.25, 0.75):
        for z in (0.33, 0.42):
            k.box(0.35, 1.45, y - 0.012, y + 0.012, z, z + 0.05, m["wood"], bevel=0.004)
        for x in (0.38, 0.9, 1.42):
            k.box(x - 0.015, x + 0.015, y - 0.02, y + 0.02, 0.24, 0.48, m["wood"], bevel=0.003)
    for side in (0.17, 0.83):
        k.tube((0.8, side - 0.02, 0.24), (0.8, side + 0.02, 0.24), 0.24, 0.24, m["wood"], 22)
        k.tube((0.8, side - 0.026, 0.24), (0.8, side + 0.026, 0.24), 0.185, 0.185, m["char"], 22)
        for i in range(6):
            t = math.pi * i / 3
            k.tube((0.8, side + 0.028, 0.24), (0.8 + 0.2 * math.cos(t), side + 0.028, 0.24 + 0.2 * math.sin(t)), 0.014, 0.012, m["wood"], 5)
    for y in (0.36, 0.64):
        k.tube((1.45, y, 0.26), (1.95, y + (0.5 - y) * 0.3, 0.06), 0.02, 0.016, m["wood"], 6)
    hay = material("hay_loose", (196, 164, 92), (164, 132, 66), scale=9, dirt=0.2, bump=1.0, bump_scale=30)
    colors = straws()["hay"]
    k.ball((0.9, 0.5, 0.34), (0.5, 0.2), hay, 1.0, 4)
    heap(k, hay, straws(), rng, 0.9, 0.5, 0.54, 0.23, 0.27, 4200, 0.36)
    # Halmen die over de rand hangen en onderweg zijn gevallen.
    spots = [((rng.uniform(0.38, 1.42), 0.75, rng.uniform(0.42, 0.5)), (rng.gauss(0, 0.5), 0.3, -0.9), (0, 1, 0)) for _ in range(420)]
    spots += [((1.44, rng.uniform(0.28, 0.72), rng.uniform(0.34, 0.5)), (0.3, rng.gauss(0, 0.5), -0.9), (1, 0, 0)) for _ in range(260)]
    spots += [((rng.uniform(0.2, 1.7), rng.uniform(0.1, 1.0), 0.004), (rng.gauss(0, 1), rng.gauss(0, 1), 0), (0, 0, 1)) for _ in range(160)]
    halms(k, spots, colors, rng, 0.055)
    k.tube((1.22, 0.62, 0.52), (1.02, 0.84, 1.0), 0.009, 0.009, m["wood"], 6)
    return k


def signpost():
    """Wegwijzer (1x1)."""
    k, m = Kit("sign"), props()
    white = material("sign_white", (222, 216, 198), (196, 188, 166), scale=8, dirt=0.4)
    k.tube((0.5, 0.5, 0), (0.5, 0.5, 0.82), 0.026, 0.022, m["wood"], 9)
    for z, dx, dy in ((0.7, 0.36, 0.0), (0.6, 0.0, 0.36), (0.5, -0.32, 0.0)):
        a, b = (0.5, 0.5), (0.5 + dx, 0.5 + dy)
        k.box(min(a[0], b[0]) - (0.012 if dx == 0 else 0), max(a[0], b[0]) + (0.012 if dx == 0 else 0),
              min(a[1], b[1]) - (0.012 if dy == 0 else 0), max(a[1], b[1]) + (0.012 if dy == 0 else 0), z, z + 0.075, white, bevel=0.004)
    return k


def base_growth(seed=1):
    """Gras, onkruid en kiezels langs de voet van een muur, ongeveer een cel breed."""
    k, rng = Kit("growth"), random.Random(seed)
    grass = [material(f"wall_grass{i}", c, dirt=0, bump=0) for i, c in enumerate(((98, 112, 46), (80, 98, 38), (120, 118, 58)))]
    stone = material("wall_stone", (150, 138, 112), (112, 100, 80), scale=6, dirt=0.4)
    for _ in range(5 + seed % 3):
        x = rng.uniform(-0.46, 0.46)
        for _ in range(rng.randrange(14, 34)):
            t, r = rng.uniform(0, 6.3), abs(rng.gauss(0, 0.035))
            px, py, h = x + r * math.cos(t) * 1.5, r * math.sin(t), rng.uniform(0.04, 0.13)
            a = rng.uniform(0, 6.3)
            dx, dy = 0.007 * math.cos(a), 0.007 * math.sin(a)
            k.poly([(px - dx, py - dy, 0), (px + dx, py + dy, 0), (px + rng.uniform(-0.03, 0.03), py + rng.uniform(-0.02, 0.03), h)], [(0, 1, 2)], grass[rng.randrange(3)])
    for _ in range(5):
        k.ball((rng.uniform(-0.48, 0.48), rng.uniform(0, 0.08), 0.005), rng.uniform(0.012, 0.03), stone, 0.7, 1)
    return k
