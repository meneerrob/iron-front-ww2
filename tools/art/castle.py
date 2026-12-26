"""Kasteel van missie 8: een Frans landhuis dat de Duitsers als hoofdkwartier gebruiken.
Maten in cellen."""
import math
import random

from countryside import chimney, door
from homestead import ivy
from normandy import dormer, mats, stone_walls
from studio import Kit, material
from village import hipped, row_of_windows

FOOTPRINT = (9, 6)


def castle_mats():
    m = mats()
    # Lichte zandsteen en hoge leien daken.
    m["lime"] = material("castle_stone", (212, 196, 160), (186, 168, 130), scale=9, contrast=0.4, dirt=0.75, bump=0.7, bump_scale=24, streaks=0.4, streak_scale=8)
    m["gravel"] = material("castle_gravel", (170, 158, 134), (142, 130, 108), scale=9, bump=0.8, bump_scale=44)
    m["lit"] = material("lit", (232, 170, 92), emission=0.85, dirt=0, bump=0)
    m["cloth"] = material("castle_cloth", (92, 96, 88), (72, 76, 70), scale=5, dirt=0.4)
    m["bronze"] = material("castle_lead", (108, 124, 118), (84, 98, 94), scale=6, dirt=0.5)
    return m


def tower(k, m, x, y, radius, wall, top):
    """Ronde hoektoren met banden, smalle ramen en een spits dak."""
    def ring(r, z, n=28):
        return [(x + r * math.cos(math.tau * i / n), y + r * math.sin(math.tau * i / n), z) for i in range(n)]
    k.loft([ring(radius * 1.1, 0), ring(radius * 1.03, 0.16)], m["stone"])
    k.loft([ring(radius, 0.14), ring(radius * 0.98, wall)], m["lime"])
    for z in (0.92, 1.72, wall - 0.06):
        k.loft([ring(radius * 1.05, z), ring(radius * 1.05, z + 0.06)], m["quoin"])
    for i in range(18):
        t = math.tau * i / 18
        k.ball((x + radius * 1.05 * math.cos(t), y + radius * 1.05 * math.sin(t), wall - 0.1), 0.04, m["quoin"], 1, 1)
    rows = 14
    for r in range(rows):
        f, g = 1 - r / rows, 1 - (r + 1) / rows
        low, high = wall + (top - wall) * r / rows, wall + (top - wall) * (r + 1) / rows
        k.loft([ring(radius * 1.17 * f + 0.02, low), ring(radius * 1.17 * f + 0.012, low + 0.03), ring(radius * 1.17 * g + 0.015, high + 0.01)], m["slate"])
    k.tube((x, y, top - 0.03), (x, y, top + 0.26), 0.022, 0.008, m["bronze"], 8)
    k.ball((x, y, top + 0.06), 0.045, m["bronze"], 1, 2)
    # Ramen op de drie kanten die in beeld zijn.
    for t in (0.12, 0.785, 1.45):
        for i, z in enumerate((0.42, 1.2, 1.98)):
            if z + 0.34 > wall:
                continue
            c, s = math.cos(t), math.sin(t)
            across = (-s, c)
            for mat, wide, tall, out in ((m["quoin"], 0.1, 0.36, 1.0), (m["lit"] if (i + int(t * 3)) % 2 else m["glass"], 0.065, 0.29, 1.025)):
                r = radius * out
                corners = [(x + r * c + across[0] * a, y + r * s + across[1] * a) for a in (-wide, wide)]
                inner = [(x + r * 0.9 * c + across[0] * a, y + r * 0.9 * s + across[1] * a) for a in (wide, -wide)]
                base = z + (0.36 - tall) / 2
                k.loft([[(*p, h) for p in corners + inner] for h in (base, base + tall)], mat)


def tall_windows(k, m, xs, at, z, w, h, face, seed):
    """Hoge ramen met een stenen lijst; achter een deel brandt licht."""
    rng = random.Random(seed)
    for x in xs:
        glass = m["lit"] if rng.random() < 0.55 else m["glass"]
        a, b = (x - 0.035, x + w + 0.035), (at - 0.02, at + 0.02)
        box = (*a, *b) if face == "y" else (*b, *a)
        k.box(*box, z - 0.04, z + h + 0.05, m["quoin"], bevel=0.006)
        a, b = (x, x + w), (at, at + 0.028)
        box = (*a, *b) if face == "y" else (*b, *a)
        k.box(*box, z, z + h, glass, bevel=0)
        for part in (0.5,):
            a, b = (x + w * part - 0.008, x + w * part + 0.008), (at, at + 0.036)
            k.box(*((*a, *b) if face == "y" else (*b, *a)), z, z + h, m["white"], bevel=0)
        for part in (0.34, 0.67):
            a, b = (x, x + w), (at, at + 0.036)
            k.box(*((*a, *b) if face == "y" else (*b, *a)), z + h * part - 0.007, z + h * part + 0.007, m["white"], bevel=0)


def footing(k):
    """Opgewaaide grond en losse struiken tegen de voet, zodat de muren uit de grond komen.
    Een vlakke plaat eronder zou een harde rand geven."""
    rng = random.Random(8)
    earth = material("castle_earth", (128, 112, 82), (98, 84, 58), scale=6, contrast=0.8, bump=0.9, bump_scale=20)
    line = [(x, 3.98) for x in [1.7 + 0.13 * i for i in range(13)] + [5.45 + 0.13 * i for i in range(13)]]
    line += [(7.88, 1.7 + 0.13 * i) for i in range(13)]
    for x, y in ((1.0, 3.9), (7.8, 3.9), (7.8, 1.0)):
        line += [(x + 0.68 * math.cos(t), y + 0.68 * math.sin(t)) for t in [-0.7 + 0.2 * i for i in range(16)]]
    for x, y in line:
        size = rng.uniform(0.1, 0.21)
        k.ball((x + rng.uniform(-0.03, 0.07), y + rng.uniform(-0.03, 0.07), 0.0), (size * 1.3, size), earth, rng.uniform(0.2, 0.42), 2)
    from scenery import leaf_mats
    shrubs = []
    for x, y in ((1.95, 4.2), (2.6, 4.15), (3.05, 4.3), (5.75, 4.2), (6.45, 4.15), (6.9, 4.25), (8.05, 2.1), (8.1, 2.9)):
        for _ in range(4):
            shrubs.append((x + rng.uniform(-0.12, 0.12), y + rng.uniform(-0.07, 0.07), rng.uniform(0.07, 0.16), rng.uniform(0.09, 0.15)))
    k.leaves(shrubs, 4200, 0.022, leaf_mats("hedge")[:3], 4)


def merlons(k, m, x0, x1, y0, y1, z, step=0.34, wide=0.2):
    """Kantelen langs de rand van een rechthoek; bij een muur zijn dat de twee lange kanten."""
    count = round((x1 - x0) / step)
    for i in range(count):
        x = x0 + (i + 0.5) * (x1 - x0) / count
        for y in (y0, y1 - 0.1):
            k.box(x - wide / 2, x + wide / 2, y, y + 0.1, z, z + 0.17, m["lime"], bevel=0.008)
            k.box(x - wide / 2 - 0.012, x + wide / 2 + 0.012, y - 0.012, y + 0.112, z + 0.16, z + 0.2, m["quoin"], bevel=0.006)


def boulders(k, m, places, seed):
    rng = random.Random(seed)
    for x, y in places:
        size = rng.uniform(0.05, 0.12)
        k.ball((x, y, size * 0.3), (size * 1.2, size), m["stone"], 0.7, 1)


WALL_TOP = 1.02


def castle_wall():
    """Stuk kasteelmuur van vier cellen: dikke zandsteen, een weergang met kantelen en steunberen.
    Loopt zonder naad door in het volgende stuk."""
    k, m, rng = Kit("castle_wall"), castle_mats(), random.Random(5)
    y0, y1 = 0.24, 0.8
    # De einden steken iets uit, zodat er bij een toren geen kier blijft.
    e = 0.14
    k.box(-e, 4 + e, y0 - 0.05, y1 + 0.05, 0, 0.14, m["stone"], bevel=0)
    k.box(-e, 4 + e, y0, y1, 0.1, WALL_TOP, m["lime"], bevel=0)
    k.box(-e, 4 + e, y0 - 0.035, y1 + 0.035, WALL_TOP - 0.13, WALL_TOP - 0.06, m["quoin"], bevel=0)
    merlons(k, m, 0, 4, y0 - 0.02, y1 + 0.02, WALL_TOP)
    for x in (0.7, 2.0, 3.3):
        k.loft([[(a, y1 - 0.02, z) for a in (x - 0.13, x + 0.13)] + [(a, y1 + d, z) for a in (x + 0.13, x - 0.13)] for z, d in ((0, 0.17), (0.5, 0.13), (0.74, 0.01))], m["quoin"])
    for x in (1.35, 2.65):
        k.box(x - 0.022, x + 0.022, y1 - 0.02, y1 + 0.006, 0.42, 0.7, m["char"], bevel=0)
    # Hier en daar een lichtere of donkerder steen, en puin aan de voet.
    for _ in range(46):
        x, z = rng.uniform(0.08, 3.8), 0.16 + 0.085 * rng.randrange(8)
        k.box(x, x + rng.uniform(0.08, 0.17), y1 - 0.01, y1 + 0.007, z, z + 0.07, m[rng.choice(("quoin", "stone"))], bevel=0.004)
    boulders(k, m, [(rng.uniform(0.05, 3.95), y1 + rng.uniform(0.02, 0.17)) for _ in range(20)], 6)
    return k


def wall_tower():
    """Ronde hoektoren van de kasteelmuur, twee bij twee cellen."""
    k, m, rng = Kit("wall_tower"), castle_mats(), random.Random(9)
    tower(k, m, 1.0, 1.0, 0.98, 1.78, 3.1)
    boulders(k, m, [(1 + 1.08 * math.cos(t), 1 + 1.08 * math.sin(t)) for t in [rng.uniform(-0.8, 2.4) for _ in range(16)]], 3)
    return k


def gate_tower():
    """Vierkante poorttoren met kantelen. Steekt iets buiten zijn cellen, tot aan de muur."""
    k, m, rng = Kit("gate_tower"), castle_mats(), random.Random(4)
    a, b, wall = 0.02, 1.98, 1.62
    stone_walls(k, a, b, a, b, wall, 0, m)
    for z in (0.86, wall - 0.1):
        k.box(a - 0.04, b + 0.04, a - 0.04, b + 0.04, z, z + 0.07, m["quoin"], bevel=0.008)
    merlons(k, m, a - 0.05, b + 0.05, a - 0.05, b + 0.05, wall, 0.36, 0.2)
    for i in range(1, 5):
        y = a + (b - a) * i / 5
        for x in (a - 0.05, b - 0.05):
            k.box(x, x + 0.1, y - 0.1, y + 0.1, wall, wall + 0.17, m["lime"], bevel=0.008)
            k.box(x - 0.012, x + 0.112, y - 0.112, y + 0.112, wall + 0.16, wall + 0.2, m["quoin"], bevel=0.006)
    tall_windows(k, m, (0.5, 1.26), b, 1.02, 0.22, 0.34, "y", 3)
    tall_windows(k, m, (0.5, 1.26), b, 1.02, 0.22, 0.34, "x", 5)
    door(k, 0.8, 1.2, 0.6, "y", b, m["timber"], m, True)
    for i in range(3):
        k.ball((0.4 + i * 0.6, 0.6 + 0.4 * (i % 2), wall + 0.02), 0.1, m["stone"], 0.6, 1)
    boulders(k, m, [(rng.uniform(0, 2), b + rng.uniform(0.03, 0.14)) for _ in range(9)] + [(b + rng.uniform(0.03, 0.14), rng.uniform(0, 2)) for _ in range(9)], 7)
    return k


def wall_rubble():
    """Een kapotgeschoten stuk kasteelmuur; hier kan iedereen overheen."""
    k, m, rng = Kit("castle_wall_rubble"), castle_mats(), random.Random(12)
    for _ in range(150):
        x, y, s = rng.uniform(0.05, 3.95), rng.gauss(0.52, 0.2), rng.uniform(0.05, 0.14)
        low = rng.uniform(0, 0.1)
        k.box(x - s, x + s, y - s * 0.7, y + s * 0.7, low, low + s * 0.8, m[rng.choice(("lime", "lime", "quoin", "stone"))], bevel=0.012)
    return k


def castle():
    """Hoofdgebouw met middenstuk, vier hoektorens, bordes en voorplein."""
    k, m = Kit("castle"), castle_mats()
    x0, x1, y0, y1, wall = 1.0, 7.8, 1.0, 3.9, 2.2
    stone_walls(k, x0, x1, y0, y1, wall, 0, m)
    for z in (1.0, 1.82):
        k.box(x0 - 0.04, x1 + 0.04, y0 - 0.04, y1 + 0.04, z, z + 0.06, m["quoin"], bevel=0.008)
    k.box(x0 - 0.1, x1 + 0.1, y0 - 0.1, y1 + 0.1, wall - 0.06, wall + 0.05, m["quoin"], bevel=0.012)
    hipped(k, x0, x1, y0, y1, wall + 0.05, 3.5, 1.1, m["slate"], 0.06, 16)
    left, right = (1.62, 2.16, 2.7), (5.54, 6.08, 6.62)
    for row, (z, h) in enumerate(((0.34, 0.52), (1.16, 0.5))):
        tall_windows(k, m, left + right, y1, z, 0.24, h, "y", 11 + row)
        tall_windows(k, m, (1.62, 2.26, 2.9), x1, z, 0.24, h, "x", 21 + row)
    for x in (2.0, 2.76, 5.84, 6.6):
        dormer(k, m, x, y1 + 0.02, wall + 0.12, m["slate"])
    # Middenstuk: hoger, met een fronton en de hoofdingang.
    a, b, front = 3.44, 5.36, 4.3
    stone_walls(k, a, b, y1 - 0.4, front, 2.5, 0, m)
    for z in (1.0, 1.82, 2.44):
        k.box(a - 0.04, b + 0.04, y1 - 0.4, front + 0.04, z, z + 0.07, m["quoin"], bevel=0.008)
    hipped(k, a, b, 2.3, front, 2.52, 3.95, 0.62, m["slate"], 0.07, 18)
    k.loft([[(a + 0.3, y, 2.5), (b - 0.3, y, 2.5), ((a + b) / 2, y, 3.0)] for y in (front - 0.3, front + 0.05)], m["quoin"])
    k.tube(((a + b) / 2, front + 0.04, 2.68), ((a + b) / 2, front + 0.08, 2.68), 0.13, 0.13, m["bronze"], 24)
    tall_windows(k, m, (3.66, 4.88), front, 0.38, 0.26, 0.5, "y", 32)
    tall_windows(k, m, (3.66, 4.27, 4.88), front, 1.16, 0.26, 0.52, "y", 34)
    tall_windows(k, m, (3.66, 4.27, 4.88), front, 1.96, 0.26, 0.36, "y", 35)
    door(k, 4.2, 4.6, 0.72, "y", front, m["green"], m, True)
    for i in range(5):
        k.box(3.95 - i * 0.09, 4.85 + i * 0.09, front, front + 0.25 + i * 0.12, 0, 0.2 - i * 0.04, m["quoin"], bevel=0.008)
    for x in (1.7, 3.1, 5.7, 7.1):
        chimney(k, x, 2.45, 3.0, 3.86, m, 0.13)
    for x, y in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
        tower(k, m, x, y, 0.62, 2.62, 4.15)
    # Lange doeken in grijs met het Balkenkreuz naast de ingang.
    for x in (3.3, 5.5):
        k.box(x - 0.1, x + 0.1, y1 + 0.03, y1 + 0.045, 0.75, 1.95, m["cloth"], bevel=0)
        for w, h in ((0.075, 0.022), (0.022, 0.075)):
            k.box(x - w, x + w, y1 + 0.045, y1 + 0.052, 1.45 - h, 1.45 + h, m["white"], bevel=0)
        for w, h in ((0.075, 0.01), (0.01, 0.075)):
            k.box(x - w, x + w, y1 + 0.05, y1 + 0.056, 1.45 - h, 1.45 + h, m["char"], bevel=0)
    # Radiomast van de staf, zandzakken en een geparkeerde motor met kisten.
    k.tube((6.9, 1.7, 2.9), (6.9, 1.7, 4.9), 0.022, 0.01, m["iron"], 6)
    for z in (3.9, 4.3, 4.7):
        k.tube((6.65, 1.7, z), (7.15, 1.7, z), 0.008, 0.008, m["iron"], 4)
    sack = material("sandbag", (170, 150, 108), (140, 122, 86), scale=8, bump=0.6, bump_scale=30, dirt=0.8)
    for x in (3.0, 5.6):
        for layer in range(3):
            for i in range(6 - layer):
                k.ball((x + i * 0.14 + layer * 0.07, 5.2, 0.06 + layer * 0.09), (0.085, 0.055), sack, 0.75, 2)
    for x, y, s in ((7.2, 5.1, 0.24), (7.5, 5.2, 0.2), (7.3, 5.4, 0.2), (1.4, 5.1, 0.22)):
        k.box(x, x + s, y, y + s, 0, s * 0.8, m["timber"], bevel=0.008)
    footing(k)
    ivy(k, 2.98, y1, 1.6, 0.3, 9)
    ivy(k, x1, 3.1, 1.4, 0.3, 8, "x")
    return k
