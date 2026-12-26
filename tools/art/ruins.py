"""Verschillende ruïnes voor afwisseling: ze komen als variant in het spel, zie
ObstacleType.variants. Maten in cellen, oorsprong op de achterste hoek."""
import math
import random

from battle import bed, broken_wall, fallen_wall, ground_dust, planks, rubble_mats, scatter, stove, tiles_heap
from countryside import chimney
from homestead import ivy
from scenery import leaf_mats
from studio import Kit, material

EDGE = 0.24  # afstand van de muren tot de rand van de voetafdruk


def start(w, h, seed, style):
    rng, k = random.Random(seed), Kit("ruin")
    m, pieces, roof, wall = rubble_mats(style)
    dust = ground_dust(k, w, h, rng, style)
    k.box(EDGE, w - EDGE, EDGE, h - EDGE, 0, 0.022, m["ash"])
    k.ball((w * 0.6, h * 0.58, -0.02), (w * 0.28, h * 0.28), dust, 0.18, 3)
    return k, rng, m, pieces, roof, wall


def finish(k, rng, m, w, h, seed, pieces, roof, amount=60):
    """Brokken, planken en onkruid, zoals bij elke ruïne."""
    scatter(k, rng, w, h, int(amount * w * h), [*pieces, *pieces, roof, m["inner"]], m["char"], 0.12)
    planks(k, m, rng, w, h, 3 + w * 2, 0.12)
    weeds = [(rng.uniform(0.2, w - 0.2), h - 0.14 + rng.uniform(-0.04, 0.05), 0.03, 0.05) for _ in range(5 + w)]
    weeds += [(w - 0.14 + rng.uniform(-0.04, 0.05), rng.uniform(0.2, h - 0.2), 0.03, 0.05) for _ in range(3 + h)]
    k.leaves(weeds, 40 * len(weeds), 0.02, leaf_mats("hedge"), seed)
    return k


def low_front(k, m, rng, w, h, wall):
    """Wat er nog staat van de twee muren aan de kant van de kijker."""
    broken_wall(k, m, rng, "x", EDGE, w - EDGE, h - EDGE, [0.42, 0.24, 0.0, 0.05, 0.2, 0.34][: 2 * w], wall, -1)
    broken_wall(k, m, rng, "y", EDGE, h - EDGE, w - EDGE, [0.3, 0.12, 0.0, 0.3][: h + 2], wall, -1)


def staircase(w, h, seed, style):
    """Opengereten woonhuis: trap, behang en meubels op de verdieping."""
    k, rng, m, pieces, roof, wall = start(w, h, seed, style)
    broken_wall(k, m, rng, "x", EDGE, w - EDGE, EDGE, [1.5, 1.56, 1.3, 0.9, 0.62, 0.3, 0.16][: 2 * w + 1], wall, 1, [(0.95, 1.13, 0.92, 1.22)])
    broken_wall(k, m, rng, "y", EDGE, h - EDGE, EDGE, [1.52, 1.4, 0.95, 0.4][: h + 2], wall, 1, [(0.62, 0.8, 0.92, 1.2)])
    low_front(k, m, rng, w, h, wall)
    paper = material("wallpaper", (176, 92, 78) if style == "brick" else (112, 142, 146), (150, 74, 64) if style == "brick" else (92, 122, 128), scale=22, contrast=0.7, dirt=0.6, streaks=0.5)
    stripe = material("wallpaper_stripe", (206, 190, 150), dirt=0.6)
    near = EDGE + 0.068
    for i in range(16):  # banen behang, onderaan heel en bovenaan afgescheurd
        a, top = EDGE + 0.07 + i * 0.056, 1.42 - rng.uniform(0, 0.16) - max(0, i - 9) * 0.05
        if 0.91 < a < 1.13:
            top = 0.9
        k.box(a, a + 0.055, near, near + 0.004, 0.76, top, paper, bevel=0)
        k.box(a + 0.02, a + 0.028, near + 0.004, near + 0.006, 0.76, top - 0.02, stripe, bevel=0)
    for i in range(int((h - 1.05) / 0.056)):
        a, top = EDGE + 0.07 + i * 0.056, 1.38 - rng.uniform(0, 0.14) - i * 0.022
        if 0.58 < a < 0.8:
            top = 0.9
        k.box(near, near + 0.004, a, a + 0.055, 0.76, top, paper, bevel=0)
        k.box(near + 0.004, near + 0.006, a + 0.02, a + 0.028, 0.76, top - 0.02, stripe, bevel=0)
    # Verdiepingsvloer met afgebroken planken op balken.
    for i in range(9):
        k.box(EDGE + 0.05, EDGE + rng.uniform(0.66, 1.0) - i * 0.03, EDGE + 0.06 + i * 0.068, EDGE + 0.124 + i * 0.068, 0.72, 0.745, m["board"], bevel=0.003)
    for i in range(5):
        x = EDGE + 0.1 + i * 0.19
        k.box(x, x + 0.045, EDGE, EDGE + rng.uniform(0.5, 0.74), 0.66, 0.72, m["char"], bevel=0.004)
    # Trap langs de achtermuur.
    steps, run = 9, min(0.095, (w - 1.45) / 9)
    for i in range(steps):
        x, z = w - EDGE - 0.12 - i * run, 0.07 + i * 0.078
        k.box(x - run * 1.15, x, EDGE + 0.07, EDGE + 0.33, z, z + 0.02, m["board"], bevel=0.003)
        k.box(x - run * 1.1, x - run, EDGE + 0.07, EDGE + 0.33, z, z + 0.078, m["char"] if i % 4 == 1 else m["board"], bevel=0.002)
        if i % 2 == 0 and i > 1:
            k.tube((x - 0.03, EDGE + 0.33, z), (x - 0.03, EDGE + 0.33, z + 0.2), 0.009, 0.009, m["white"], 6)
    top = w - EDGE - 0.12 - run * 8
    k.tube((w - EDGE - 0.12 - run * 2, EDGE + 0.33, 0.41), (top, EDGE + 0.33, 0.89), 0.012, 0.012, m["board"], 6)
    # Kast en schilderij zijn blijven staan.
    k.box(0.36, 0.56, near + 0.01, near + 0.13, 0.745, 1.1, m["board"], bevel=0.008)
    for x in (0.375, 0.465):
        k.box(x, x + 0.08, near + 0.13, near + 0.137, 0.78, 1.07, m["char"], bevel=0.004)
    k.box(0.68, 0.84, near + 0.006, near + 0.018, 1.06, 1.2, m["char"], bevel=0.003)
    k.box(0.695, 0.825, near + 0.018, near + 0.021, 1.075, 1.185, m["cloth"], bevel=0)
    bed(k, m, w * 0.55, h * 0.6, 0.06, 0.6)
    tiles_heap(k, rng, w * 0.72, h * 0.62, 0.05, roof, 60, 0.26)
    fallen_wall(k, m, rng, w * 0.4, h * 0.74, 0.06, 0.4, 0.26, wall)
    return finish(k, rng, m, w, h, seed, pieces, roof)


def open_roof(w, h, seed, style):
    """Huis met een half ingestort dak: kale spanten, panlatten en een rest pannen."""
    k, rng, m, pieces, roof, wall = start(w, h, seed, style)
    eaves, ridge, middle, right = 0.7, 1.32, h / 2, w - EDGE
    broken_wall(k, m, rng, "x", EDGE, right, EDGE, [0.72, 0.7, 0.7, 0.6, 0.66, 0.5, 0.3][: 2 * w + 1], wall, 1, [(0.7, 0.9, 0.3, 0.56)])
    broken_wall(k, m, rng, "y", EDGE, h - EDGE, EDGE, [0.72, 1.0, 1.36, 1.0, 0.72], wall, 1, [(middle - 0.1, middle + 0.1, 0.74, 1.0)])
    broken_wall(k, m, rng, "x", EDGE, right, h - EDGE, [0.72, 0.72, 0.66, 0.42, 0.12, 0.3][: 2 * w], wall, -1, [(0.62, 0.82, 0.28, 0.56)])
    broken_wall(k, m, rng, "y", EDGE, h - EDGE, right, [0.4, 0.2, 0.05, 0.3][: h + 2], wall, -1)
    whole = w * 0.52
    k.tube((EDGE, middle, ridge), (whole + 0.42, middle, ridge - 0.03), 0.028, 0.024, m["char"], 7)
    count = int((right - EDGE) / 0.155)
    for i in range(count):
        x = EDGE + 0.1 + i * 0.155
        for side in (-1, 1):
            foot = (x, middle + side * (middle - EDGE + 0.05), eaves)
            if x < whole:
                reach = 1.0
            elif rng.random() < 0.45:
                continue
            else:
                reach = rng.uniform(0.3, 0.75)
            tip = (x + rng.uniform(-0.01, 0.01), foot[1] + (middle - foot[1]) * reach, eaves + (ridge - eaves) * reach)
            if side == 1 and x >= whole:  # de voormuur is hier weg, dus de spant ligt schuin naar beneden
                foot = (x + rng.uniform(-0.1, 0.1), h - 0.4, 0.06)
                tip = (x - rng.uniform(0.1, 0.4), middle - 0.1, rng.uniform(0.4, 0.75))
            k.tube(foot, tip, 0.02, 0.016, m["char"] if rng.random() < 0.5 else m["board"], 6)
    def on_roof(x, f, side, lift=0.02):
        return (x, middle + side * (middle - EDGE + 0.07) * (1 - f), eaves + (ridge - eaves) * f + lift)
    for side in (-1, 1):
        for j in range(8):  # panlatten met breuken
            f, x = 0.04 + j * 0.13, EDGE - 0.02
            while x < whole + rng.uniform(-0.1, 0.16):
                end = x + rng.uniform(0.2, 0.6)
                if rng.random() < 0.85:
                    k.tube(on_roof(x, f, side), on_roof(min(end, whole + 0.15), f, side), 0.007, 0.007, m["board"], 4)
                x = end + 0.01
    slope = math.atan2(ridge - eaves, middle - EDGE + 0.07)
    for side, limit in ((1, 0.62), (-1, 0.9)):
        for j in range(15):
            for i in range(int((whole - EDGE) / 0.066)):
                x, f = EDGE - 0.02 + i * 0.066, 0.02 + j * 0.066
                # De pannen houden op langs een grillige lijn.
                if x > EDGE + (whole - EDGE) * limit * (1.0 - 0.6 * abs(f - 0.35)) + rng.uniform(-0.09, 0.09) or rng.random() < 0.06:
                    continue
                tile = k.box(-0.031, 0.031, -0.038, 0.038, 0, 0.012, roof, bevel=0.003)
                at = on_roof(x, f, side, 0.03)
                tile.location = (at[0], -at[1], at[2])
                tile.rotation_euler = (side * slope + rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05), 0)
    if w > 2:
        chimney(k, whole + 0.2, EDGE + 0.12, 0, 1.45, m, 0.1)
    tiles_heap(k, rng, w * 0.74, h * 0.55, 0.05, roof, 110, 0.3)
    tiles_heap(k, rng, w * 0.5, h - 0.12, 0.0, roof, 30, 0.2)
    ivy(k, 0.42, h - EDGE + 0.06, 0.6, 0.4, seed)
    return finish(k, rng, m, w, h, seed, pieces, roof, 45)


def burnt_barn(w, h, seed, style):
    """Verbrande schuur: verkoolde gebinten op een stenen voet, met wagenwiel en hooi."""
    k, rng, m, pieces, roof, wall = start(w, h, seed, style)
    right, front, top = w - EDGE, h - EDGE, 0.86
    for along, a1, at, inside in (("x", right, EDGE, 1), ("x", right, front, -1), ("y", front, EDGE, 1), ("y", front, right, -1)):
        broken_wall(k, m, rng, along, EDGE, a1, at, [rng.uniform(0.08, 0.34) for _ in range(6)], wall, inside)
    columns = [EDGE + 0.04 + i * (right - EDGE - 0.08) / w for i in range(w + 1)]
    for i, x in enumerate(columns):
        is_down = i == w  # het laatste gebint is omgevallen
        if is_down:
            k.tube((x - 0.1, EDGE + 0.1, 0.5), (x - 0.62, front - 0.05, 0.08), 0.036, 0.03, m["char"], 7)
            k.tube((x, EDGE, 0), (x + 0.02, EDGE + 0.01, 0.46), 0.036, 0.024, m["char"], 7)
            k.tube((x, front, 0), (x - 0.02, front, 0.28), 0.036, 0.02, m["char"], 7)
            continue
        for y in (EDGE, front):
            height = top if y == EDGE or i < 2 else 0.5
            k.box(x - 0.032, x + 0.032, y - 0.032, y + 0.032, 0, height, m["char"], bevel=0.008)
            if height == top:  # schoor
                side = 1 if y == EDGE else -1
                k.tube((x, y, top - 0.24), (x, y + side * 0.22, top), 0.018, 0.018, m["char"], 5)
        k.tube((x, EDGE - 0.05, top), (x, front + (0.05 if i < 2 else -0.3), top if i < 2 else top - 0.12), 0.034, 0.03, m["char"], 7)
        if i < 2:
            k.tube((x, EDGE - 0.03, top), (x, h / 2, 1.42), 0.028, 0.024, m["char"], 6)
            k.tube((x, front + 0.03, top), (x, h / 2 + 0.02, 1.42), 0.028, 0.022, m["char"], 6)
            k.tube((x, h / 2, top), (x, h / 2, 1.4), 0.024, 0.02, m["char"], 6)
        else:
            k.tube((x, EDGE - 0.03, top), (x + 0.03, h * 0.38, 1.2), 0.028, 0.014, m["char"], 6)
    a, b = columns[0], columns[1]
    k.tube((a - 0.08, h / 2, 1.43), (b + 0.3, h / 2 + 0.02, 1.4), 0.026, 0.016, m["char"], 6)
    k.tube((a - 0.08, EDGE, top + 0.02), (columns[-2] + 0.2, EDGE, top), 0.028, 0.02, m["char"], 6)
    k.tube((a - 0.08, front, top + 0.02), (b + 0.16, front, top + 0.02), 0.028, 0.016, m["char"], 6)
    for i in range(int((right - EDGE) / 0.07)):  # geblakerde planken tegen de achterwand
        x, low = EDGE + 0.05 + i * 0.07, 0.24
        if rng.random() < 0.72:
            k.box(x, x + 0.062, EDGE - 0.045, EDGE - 0.03, low, max(0.3, rng.uniform(0.45, 0.95) - i * 0.012), rng.choice((m["char"], m["board"], m["char"])), bevel=0.002)
    for i in range(int((front - EDGE) / 0.07)):
        y = EDGE + 0.05 + i * 0.07
        if rng.random() < 0.7:
            k.box(EDGE - 0.045, EDGE - 0.03, y, y + 0.062, 0.24, rng.uniform(0.4, 1.05), rng.choice((m["char"], m["board"])), bevel=0.002)
    wheel(k, m, w * 0.62, front + 0.12, 0.2)
    heap = [(w * 0.42, h * 0.55, 0.0, 0.36), (w * 0.52, h * 0.45, 0.0, 0.28)]
    for x, y, z, r in heap:
        k.ball((x, y, z), r, m["ash"], 0.6, 3)
    k.leaves([(x, y, z, r * 0.8) for x, y, z, r in heap], 1500, 0.03, [m["char"], m["ash"], material("singed_hay", (150, 118, 66), dirt=0.3)], seed)
    tiles_heap(k, rng, w * 0.76, h * 0.42, 0.04, roof, 70, 0.3)
    return finish(k, rng, m, w, h, seed, pieces, roof, 32)


def wheel(k, m, x, y, r):
    """Wagenwiel dat tegen de muur staat."""
    n, lean = 16, 0.22
    def at(t, d):
        z = r + d * math.sin(t)
        return (x + d * math.cos(t), y - z * lean, z + 0.01)
    for i in range(n):
        k.tube(at(i * 6.283 / n, r), at((i + 1) * 6.283 / n, r), 0.017, 0.017, m["board"], 6)
    for i in range(8):
        k.tube(at(0, 0), at(i * 0.785, r), 0.01, 0.01, m["board"], 5)
    k.ball(at(0, 0), 0.034, m["iron"], 1, 2)


def chapel(w, h, seed, style):
    """Kapel: de hoge gevel met het spitse raam en het klokje staat nog."""
    k, rng, m, pieces, roof, wall = start(w, h, seed, style)
    middle, right, front = h / 2, w - EDGE, h - EDGE
    broken_wall(k, m, rng, "y", EDGE, front, EDGE, [0.86, 1.06, 1.24, 1.3, 1.24, 0.98, 0.6], wall, 1, [(middle - 0.17, middle + 0.17, 0.42, 1.02)])
    broken_wall(k, m, rng, "x", EDGE, right, EDGE, [0.88, 0.7, 0.8, 0.44, 0.3], wall, 1, [(0.62, 0.76, 0.3, 0.62), (1.1, 1.24, 0.3, 0.6)])
    low_front(k, m, rng, w, h, wall)
    # Spitsboog met glas-in-lood in het raam.
    for s in (-1, 1):
        points = [(middle + s * 0.17 * math.cos(f * 1.5708), 0.72 + 0.3 * f) for f in (0, 0.33, 0.66, 1)]
        for (y0, z0), (y1, z1) in zip(points, points[1:]):
            k.tube((EDGE + 0.05, y0, z0), (EDGE + 0.05, y1, z1), 0.02, 0.02, m["quoin"], 6)
            k.poly([(EDGE, y0, z0), (EDGE, y1, z1), (EDGE, middle + s * 0.18, z1), (EDGE, middle + s * 0.18, z0)], [(0, 1, 2, 3)], wall)
    k.tube((EDGE, middle, 0.42), (EDGE, middle, 0.98), 0.014, 0.014, m["quoin"], 6)
    k.tube((EDGE, middle - 0.16, 0.72), (EDGE, middle + 0.16, 0.72), 0.011, 0.011, m["quoin"], 6)
    glass = [material(f"glass{c}", c, roughness=0.25, dirt=0.3) for c in ((58, 92, 142), (156, 52, 44), (206, 160, 62))]
    for i in range(4):
        for j in range(7):
            if rng.random() < 0.5:
                y, z = middle - 0.155 + i * 0.08, 0.44 + j * 0.076
                if abs(y + 0.035 - middle) < 0.17 - max(0, z - 0.7) * 0.5:
                    k.box(EDGE - 0.004, EDGE + 0.004, y, y + 0.07, z, z + 0.068, glass[rng.randrange(3)], bevel=0)
    # Klokkenstoel op de gevel.
    for y in (middle - 0.1, middle + 0.1):
        k.box(EDGE - 0.05, EDGE + 0.05, y - 0.03, y + 0.03, 1.2, 1.66, wall, bevel=0.006)
    k.box(EDGE - 0.065, EDGE + 0.065, middle - 0.16, middle + 0.16, 1.64, 1.69, m["quoin"], bevel=0.006)
    bronze = material("bell", (150, 122, 66), (96, 96, 70), scale=9, metallic=0.5, roughness=0.45, dirt=0.4)
    k.tube((EDGE, middle, 1.6), (EDGE, middle, 1.45), 0.028, 0.058, bronze, 12)
    for y in (EDGE - 0.02, front + 0.02):  # steunberen
        k.box(EDGE - 0.12, EDGE, y - 0.06, y + 0.06, 0, 0.62, m["quoin"], bevel=0.01)
    k.box(0.44, 0.62, middle - 0.24, middle + 0.24, 0.02, 0.24, m["quoin"], bevel=0.01)
    k.box(0.42, 0.64, middle - 0.27, middle + 0.27, 0.24, 0.275, m["stone"], bevel=0.008)
    for x, turn in ((0.98, 0.1), (1.26, -0.35)):  # kerkbanken
        for z, y0, y1 in ((0.14, -0.07, 0.03), (0.27, 0.03, 0.045)):
            part = k.box(-0.24, 0.24, y0, y1, z, z + (0.016 if y1 < 0.04 else 0.09), m["board"], bevel=0.003)
            part.location, part.rotation_euler = (x, -middle - 0.04, 0), (0, 0, math.pi / 2 + turn)
        for a in (-0.22, 0.22):
            part = k.box(a - 0.01, a + 0.01, -0.07, 0.045, 0.02, 0.3, m["board"], bevel=0.003)
            part.location, part.rotation_euler = (x, -middle - 0.04, 0), (0, 0, math.pi / 2 + turn)
    for i in range(4):
        x = 0.6 + i * 0.27
        k.tube((x, EDGE + 0.04, 0.64), (x + rng.uniform(-0.1, 0.3), rng.uniform(1.1, front), rng.uniform(0.05, 0.2)), 0.024, 0.018, m["char"], 6)
    ivy(k, 0.5, EDGE + 0.09, 0.6, 0.36, seed)
    tiles_heap(k, rng, w * 0.7, h * 0.68, 0.04, roof, 60, 0.24)
    return finish(k, rng, m, w, h, seed, pieces, roof, 50)


def hearth(w, h, seed, style):
    """Alleen de schoorsteen met twee haarden staat nog, tussen lage muren."""
    k, rng, m, pieces, roof, wall = start(w, h, seed, style)
    broken_wall(k, m, rng, "x", EDGE, w - EDGE, EDGE, [0.55, 0.4, 0.66, 0.2, 0.12], wall, 1)
    broken_wall(k, m, rng, "y", EDGE, h - EDGE, EDGE, [0.55, 0.74, 0.4, 0.2], wall, 1, [(h * 0.42, h * 0.42 + 0.2, 0.28, 0.54)])
    low_front(k, m, rng, w, h, wall)
    x, y = w * 0.5, h * 0.36
    broken_wall(k, m, rng, "x", x - 0.34, x + 0.34, y, [0.52, 1.0, 1.1, 1.0, 0.6], wall, 1)
    k.box(x - 0.2, x + 0.2, y - 0.14, y + 0.1, 0, 0.62, wall, bevel=0.008)
    k.box(x - 0.15, x + 0.15, y - 0.1, y + 0.07, 0.62, 1.12, wall, bevel=0.008)
    chimney(k, x, y - 0.01, 1.1, 1.62, m, 0.12)
    # Haard beneden met schouw, en een kleine op de verdieping.
    k.box(x - 0.12, x + 0.12, y + 0.095, y + 0.106, 0.03, 0.3, m["char"], bevel=0)
    for s in (-1, 1):
        k.box(x + s * 0.15 - 0.03, x + s * 0.15 + 0.03, y + 0.08, y + 0.16, 0, 0.32, m["quoin"], bevel=0.006)
    k.box(x - 0.22, x + 0.22, y + 0.08, y + 0.19, 0.32, 0.36, m["quoin"], bevel=0.008)
    k.box(x - 0.07, x + 0.07, y + 0.062, y + 0.076, 0.74, 0.92, m["char"], bevel=0)
    k.box(x - 0.11, x + 0.11, y + 0.06, y + 0.11, 0.92, 0.95, m["quoin"], bevel=0.004)
    for i in range(4):
        k.tube((x - 0.3 + i * 0.19, y + 0.04, 0.68), (x - 0.3 + i * 0.19, y + rng.uniform(0.14, 0.3), 0.66), 0.018, 0.014, m["char"], 5)
    # Eén deurkozijn met deur staat nog overeind.
    d = w * 0.62
    for a in (d, d + 0.24):
        k.box(a - 0.016, a + 0.016, h - EDGE - 0.03, h - EDGE + 0.03, 0, 0.56, m["white"], bevel=0.004)
    k.box(d - 0.03, d + 0.27, h - EDGE - 0.035, h - EDGE + 0.035, 0.56, 0.6, m["white"], bevel=0.004)
    for i in range(4):
        k.box(d + 0.02, d + 0.034, h - EDGE + 0.02 + i * 0.05, h - EDGE + 0.066 + i * 0.05, 0.02, 0.53, m["green"], bevel=0.003)
    stove(k, m, w * 0.74, h * 0.42, 0.03)
    bed(k, m, w * 0.36, h * 0.66, 0.06, 0.2)
    fallen_wall(k, m, rng, w * 0.68, h * 0.6, 0.06, 0.4, 0.28, wall)
    tiles_heap(k, rng, w * 0.45, h * 0.6, 0.05, roof, 70, 0.28)
    return finish(k, rng, m, w, h, seed, pieces, roof, 70)
